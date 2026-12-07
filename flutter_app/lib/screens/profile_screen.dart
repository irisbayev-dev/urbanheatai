import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/common_ui.dart';

class ProfileScreen extends StatefulWidget {
  final AppState state;
  const ProfileScreen({super.key, required this.state});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  late int _dist;
  bool _editingProfile = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.state.userName ?? '');
    _dist = widget.state.userDistrict;
  }

  void _syncFieldsFromState() {
    _nameCtrl.text = widget.state.userName ?? '';
    _dist = widget.state.userDistrict;
  }

  Future<void> _openAuth(int tab) async {
    final ok = await showAuthModal(context, widget.state, initialTab: tab);
    if (ok == true && mounted) {
      setState(_syncFieldsFromState);
    }
  }

  Future<void> _confirmLogout() async {
    final s = widget.state;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('auth_logout')),
        content: Text(s.t('auth_logout_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('close')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerBg,
              foregroundColor: AppColors.dangerInk,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('auth_logout')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await s.logoutAccount();
      if (mounted) {
        setState(() {
          _editingProfile = false;
          _syncFieldsFromState();
        });
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final se = AppState.seasonOf();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Account Status Card
        CardBox(
          child: s.isAuthenticated
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AvatarBadge(avatarId: s.userAvatar, size: 54),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.userName ?? 'User',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${s.userEmail ?? ''} · ${s.tTri(districts[s.userDistrict.clamp(0, districts.length - 1)])}',
                                style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.soft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.cloud_done_outlined, size: 14, color: AppColors.leaf),
                                    const SizedBox(width: 5),
                                    Text(
                                      s.t('auth_synced'),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.leaf,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.deep2,
                              side: const BorderSide(color: AppColors.line),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => setState(() {
                              _editingProfile = !_editingProfile;
                              _syncFieldsFromState();
                            }),
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: Text(s.t('auth_edit_profile')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.dangerBg,
                              foregroundColor: AppColors.dangerInk,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _confirmLogout,
                            icon: const Icon(Icons.logout, size: 17),
                            label: Text(s.t('auth_logout')),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AvatarBadge(avatarId: s.userAvatar, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.t('auth_guest_title'),
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.t('auth_guest_sub'),
                                style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.leaf,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _openAuth(0),
                            child: Text(s.t('auth_signin')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.leaf,
                              side: const BorderSide(color: AppColors.leaf, width: 1.4),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _openAuth(1),
                            child: Text(s.t('auth_signup')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),

        // Avatars
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('pr_avatars'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(s.t('pr_av_desc'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: avatarsList.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (_, i) {
                  final a = avatarsList[i];
                  final own = s.ownedAvatars.contains(a.id);
                  final sel = s.userAvatar == a.id;
                  final off = a.rarity == 'season' && a.season != se;
                  return AnimatedOpacity(
                    opacity: off && !own ? 0.55 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: sel ? AppColors.leaf : AppColors.line, width: sel ? 2.2 : 1.2),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AvatarBadge(avatarId: a.id, size: 46),
                          const SizedBox(height: 4),
                          Text(s.t('ra_${a.rarity}'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mut)),
                          const SizedBox(height: 4),
                          if (sel)
                            Text('✓ ${s.t('av_sel')}', style: const TextStyle(fontSize: 11, color: AppColors.leaf, fontWeight: FontWeight.w700))
                          else if (own)
                            SizedBox(
                              height: 28,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.soft,
                                  foregroundColor: AppColors.deep2,
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                                onPressed: () => s.selectAvatar(a.id),
                                child: Text(s.t('av_use')),
                              ),
                            )
                          else if (off)
                            Text(s.t('av_off', [s.t('se_${a.season}')]),
                                textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AppColors.mut))
                          else ...[
                            SizedBox(
                              height: 28,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                                onPressed: s.drops < a.price ? null : () => s.buyAvatar(a),
                                child: Text(s.t('av_buy', [a.price])),
                              ),
                            ),
                            if (a.questKey != null && s.isQuestDone(a))
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: SizedBox(
                                  height: 24,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.drop,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                                    ),
                                    onPressed: () => s.claimQuestAvatar(a),
                                    child: Text(s.t('av_claim')),
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        // Edit profile & stats
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('pr_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(s.t('pr_name'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _nameCtrl),
              const SizedBox(height: 10),
              Text(s.t('district'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              DropdownButtonFormField<int>(
                initialValue: _dist,
                items: List.generate(
                  districts.length,
                  (i) => DropdownMenuItem(value: i, child: Text(s.tTri(districts[i]))),
                ),
                onChanged: (v) => setState(() => _dist = v ?? 0),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => s.saveProfile(_nameCtrl.text, _dist),
                child: Text(s.t('save')),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.1,
                children: [
                  MetricBox(label: s.t('ps_rank'), value: s.t('rank${rankOf(s.trees)}')),
                  MetricBox(label: s.t('ps_trees'), value: '${s.trees}'),
                  MetricBox(label: s.t('ps_shrubs'), value: '${s.shrubs}'),
                  MetricBox(label: s.t('ps_tasks'), value: '${s.tasksDone}'),
                ],
              ),
            ],
          ),
        ),

        // Drop history
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('pr_hist'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (s.hist.isEmpty)
                const Text('—', style: TextStyle(color: AppColors.mut))
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: s.hist.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.line),
                    itemBuilder: (_, i) {
                      final h = s.hist[i];
                      final n = (h['n'] as num).toInt();
                      final dt = DateTime.fromMillisecondsSinceEpoch((h['t'] as num).toInt());
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.t((h['k'] ?? '').toString()), style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text('${AppState.dateStr(dt)} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.mut)),
                                ],
                              ),
                            ),
                            Text(
                              '${n > 0 ? '+' : ''}$n 💧',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: n > 0 ? AppColors.leaf : AppColors.dangerInk,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),

        // App info & reset
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('in_title'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(s.t('in_txt'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('pr_data'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(s.t('pr_data_txt'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerBg, foregroundColor: AppColors.dangerInk),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(s.t('pr_reset')),
                      content: Text(s.t('pr_sure')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(s.t('close')),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerBg, foregroundColor: AppColors.dangerInk),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await s.resetAll();
                            if (context.mounted) {
                              showOnboardingDialog(context, s);
                            }
                          },
                          child: Text(s.t('yes')),
                        ),
                      ],
                    ),
                  );
                },
                child: Text(s.t('pr_reset')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
