import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class TerritoriesScreen extends StatefulWidget {
  final AppState state;
  const TerritoriesScreen({super.key, required this.state});

  @override
  State<TerritoriesScreen> createState() => _TerritoriesScreenState();
}

class _TerritoriesScreenState extends State<TerritoriesScreen> {
  final _nameCtrl = TextEditingController();
  String _type = 'school';
  int _dist = 0;
  bool _bindPoly = true;
  String? _status;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final list = s.orgRank();
    final myOrg = list.where((o) => o.id == s.myOrgId).firstOrNull;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // My organisation card
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('tr_my'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              if (myOrg != null) ...[
                Text(s.tTri(myOrg.name), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('${s.t('ty_${myOrg.type}')} · ${s.tTri(districts[myOrg.district])}',
                    style: const TextStyle(fontSize: 13, color: AppColors.mut)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: MetricBox(label: s.t('trees_planted'), value: s.fmtNum(myOrg.trees))),
                    const SizedBox(width: 8),
                    Expanded(child: MetricBox(label: s.t('tr_pts'), value: s.fmtNum(myOrg.score))),
                  ],
                ),
                const SizedBox(height: 8),
                Text(s.t('tr_rank', [list.indexOf(myOrg) + 1]), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.heat),
                  onPressed: () => showReportPlantingDialog(context, s),
                  child: Text(s.t('tr_rep')),
                ),
              ] else
                Text(s.t('tr_none'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),

        // Register org card
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('tr_reg'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(s.t('tr_name'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _nameCtrl, decoration: InputDecoration(hintText: s.t('tr_name_ph'))),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('tr_type'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          initialValue: _type,
                          isExpanded: true,
                          items: ['school', 'company', 'mahalla', 'ngo']
                              .map((k) => DropdownMenuItem(value: k, child: Text(s.t('ty_$k'), overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => setState(() => _type = v ?? 'school'),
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
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _bindPoly,
                onChanged: (v) => setState(() => _bindPoly = v ?? true),
                title: Text(s.t('tr_bind'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      final ok = s.registerOrg(_nameCtrl.text, _type, _dist, _bindPoly);
                      setState(() => _status = ok ? s.t('tr_saved') : s.t('tr_need'));
                      if (ok) _nameCtrl.clear();
                    },
                    child: Text(s.t('tr_save')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () => s.navigate(1),
                    child: Text(s.t('tr_draw')),
                  ),
                ],
              ),
              if (_status != null) StatusBox(_status!),
            ],
          ),
        ),

        // Organisations list
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('tr_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(s.t('tr_desc'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              ...List.generate(list.length, (i) {
                final o = list[i];
                final joined = s.myOrgId == o.id;
                final maxScore = list.isNotEmpty && list.first.score > 0 ? list.first.score : 1;
                final areaBit = (o.polygon != null && o.area != null)
                    ? ' • ${s.t('tr_area')} ${s.fmtArea(o.area!.toDouble())}'
                    : '';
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
                      InkWell(
                        onTap: () => showTopMembersDialog(context, s, orgId: o.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${i + 1}. ${s.tTri(o.name)} ›',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Pill('${s.fmtNum(o.score)} ${s.t('tr_pts')}'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${s.tTri(districts[o.district])} • ${s.t('ty_${o.type}')} • ${s.fmtNum(o.members)} ${s.t('tr_members')} • 🌳 ${s.fmtNum(o.trees)}$areaBit',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (o.score / maxScore).clamp(0.06, 1.0),
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE5EEE8),
                          valueColor: const AlwaysStoppedAnimation(AppColors.leaf),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (o.polygon != null) ...[
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.soft,
                                  foregroundColor: AppColors.deep2,
                                  minimumSize: const Size(0, 38),
                                ),
                                onPressed: () {
                                  s.mapPolygon = o.polygon!.map((p) => LatLng(p[0], p[1])).toList();
                                  s.navigate(1);
                                },
                                child: Text(s.t('tr_show')),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: joined ? AppColors.dangerBg : AppColors.leaf,
                                foregroundColor: joined ? AppColors.dangerInk : Colors.white,
                                minimumSize: const Size(0, 38),
                              ),
                              onPressed: () => s.toggleJoinOrg(o.id),
                              child: Text(joined ? s.t('tr_leave') : s.t('tr_join')),
                            ),
                          ),
                        ],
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
      ],
    );
  }
}
