import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class VolunteersScreen extends StatefulWidget {
  final AppState state;
  const VolunteersScreen({super.key, required this.state});

  @override
  State<VolunteersScreen> createState() => _VolunteersScreenState();
}

class _VolunteersScreenState extends State<VolunteersScreen> {
  final _nameCtrl = TextEditingController();
  final _slotsCtrl = TextEditingController(text: '15');
  final _rewCtrl = TextEditingController(text: '30');
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  int _dist = 0;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _slotsCtrl.dispose();
    _rewCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkInPhoto(String eventId) async {
    final xf = await ImagePicker().pickImage(source: ImageSource.camera);
    final picked = xf ?? await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    widget.state.checkInEvent(eventId, bytes);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    const skills = ['sk_plant', 'sk_water', 'sk_car', 'sk_media', 'sk_kids'];
    final volDrops = s.hist
        .where((h) => h['k'] == 'h_vol')
        .fold<int>(0, (a, h) => a + ((h['n'] as num?)?.toInt() ?? 0));
    final events = s.allEvents();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('v_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(s.t('v_desc'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              ...List.generate(events.length, (i) {
                final e = events[i];
                final joined = s.evJoined.containsKey(e.id);
                final done = s.evDone.containsKey(e.id);
                final taken = e.taken + (joined ? 1 : 0);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(s.tTri(e.name), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          ),
                          const SizedBox(width: 8),
                          Pill('+${e.reward} 💧', variant: 'blue'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${s.tTri(districts[e.district])} • 📅 ${e.date} • ${s.t('v_spots', [taken, e.slots])}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (taken / e.slots).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE5EEE8),
                          valueColor: const AlwaysStoppedAnimation(AppColors.leaf),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (done)
                        Pill('✓ ${s.t('v_done')}')
                      else if (joined)
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.drop, minimumSize: const Size(0, 38)),
                                onPressed: () => _checkInPhoto(e.id),
                                child: Text(s.t('v_check')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.soft,
                                  foregroundColor: AppColors.deep2,
                                  minimumSize: const Size(0, 38),
                                ),
                                onPressed: () => s.toggleEventJoin(e.id),
                                child: Text(s.t('v_leave')),
                              ),
                            ),
                          ],
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38)),
                            onPressed: taken >= e.slots ? null : () => s.toggleEventJoin(e.id),
                            child: Text(s.t('v_join')),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
              Text(s.t('demo_data'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),

        // Volunteer profile
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('v_prof'), style: Theme.of(context).textTheme.titleLarge),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: s.volOn,
                onChanged: (v) {
                  s.volOn = v ?? false;
                  s.save();
                  setState(() {});
                },
                title: Text(s.t('v_iam'), style: const TextStyle(fontWeight: FontWeight.w700)),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              ...skills.map((k) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: s.volSkills.contains(k),
                    onChanged: (v) {
                      if (v == true) {
                        if (!s.volSkills.contains(k)) s.volSkills.add(k);
                      } else {
                        s.volSkills.remove(k);
                      }
                      s.save();
                      setState(() {});
                    },
                    title: Text(s.t(k)),
                    controlAffinity: ListTileControlAffinity.leading,
                  )),
              const SizedBox(height: 6),
              Text(s.t('v_avail'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: s.volAvail,
                items: ['we', 'ev', 'any'].map((k) => DropdownMenuItem(value: k, child: Text(s.t('v_$k')))).toList(),
                onChanged: (v) {
                  s.volAvail = v ?? 'we';
                  s.save();
                  setState(() {});
                },
              ),
              const SizedBox(height: 8),
              Text(s.t('v_stats', [s.evDone.length, volDrops]), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),

        // Create event
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('v_new'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(s.t('v_ename'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _nameCtrl),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('v_edate'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        OutlinedButton(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime(2025),
                              lastDate: DateTime(2030),
                            );
                            if (d != null) setState(() => _date = d);
                          },
                          child: Text(AppState.dateStr(_date)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('district'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<int>(
                          initialValue: _dist,
                          isExpanded: true,
                          items: List.generate(
                            districts.length,
                            (i) => DropdownMenuItem(value: i, child: Text(s.tTri(districts[i]), overflow: TextOverflow.ellipsis)),
                          ),
                          onChanged: (v) => setState(() => _dist = v ?? 0),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('v_eslots'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(controller: _slotsCtrl, keyboardType: TextInputType.number),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('v_erew'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(controller: _rewCtrl, keyboardType: TextInputType.number),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  if (_nameCtrl.text.trim().isEmpty) {
                    s.toast(s.t('tr_need'));
                    return;
                  }
                  s.createEvent(
                    _nameCtrl.text,
                    AppState.dateStr(_date),
                    _dist,
                    int.tryParse(_slotsCtrl.text) ?? 15,
                    int.tryParse(_rewCtrl.text) ?? 30,
                  );
                  _nameCtrl.clear();
                },
                child: Text(s.t('v_ecreate')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
