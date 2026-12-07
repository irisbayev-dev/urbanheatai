import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/catalog.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';

class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  const CardBox({super.key, required this.child, this.padding, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color ?? AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x1212382B), blurRadius: 20, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final String variant; // green, heat, blue, purple, gold
  const Pill(this.text, {super.key, this.variant = 'green'});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (variant) {
      case 'heat':
        bg = const Color(0xFFFFE6D6);
        fg = const Color(0xFFA34510);
        break;
      case 'blue':
        bg = const Color(0xFFDCF0FB);
        fg = const Color(0xFF0D6A96);
        break;
      case 'purple':
        bg = const Color(0xFFEFE3FF);
        fg = const Color(0xFF6B33B8);
        break;
      case 'gold':
        bg = const Color(0xFFFFF1C7);
        fg = const Color(0xFF8A6200);
        break;
      default:
        bg = const Color(0xFFDFF5E9);
        fg = const Color(0xFF0B664F);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class MetricBox extends StatelessWidget {
  final String label;
  final String value;
  const MetricBox({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: AppColors.metricBg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.mut)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.metricInk),
          ),
        ],
      ),
    );
  }
}

class StatusBox extends StatelessWidget {
  final String text;
  final bool isNote;
  const StatusBox(this.text, {super.key, this.isNote = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isNote ? AppColors.soft : AppColors.statusBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 13, color: isNote ? AppColors.deep2 : AppColors.ink, height: 1.45),
      ),
    );
  }
}

class AvatarBadge extends StatelessWidget {
  final String avatarId;
  final double size;
  const AvatarBadge({super.key, required this.avatarId, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final a = avatarById(avatarId);
    final ring = a.rarity == 'rare'
        ? const Color(0xFF47A7E0)
        : a.rarity == 'epic'
            ? const Color(0xFF9C5DE0)
            : a.rarity == 'season'
                ? const Color(0xFFF2A516)
                : const Color(0xFFCFE3D6);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a.bg1, a.bg2]),
        border: Border.all(color: ring, width: 2.5),
      ),
      alignment: Alignment.center,
      child: Text(a.emoji, style: TextStyle(fontSize: size * 0.50)),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  final List<({String id, String label})> items;
  final String selected;
  final ValueChanged<String> onSelect;
  final bool expand;

  const SegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
    this.expand = false,
  });

  Widget _buildTab(dynamic it) {
    final on = it.id == selected;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onSelect(it.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: on ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: on
              ? const [BoxShadow(color: Color(0x1A0B3D2E), blurRadius: 8, offset: Offset(0, 2))]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            it.label,
            maxLines: 1,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.deep2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: expand ? double.infinity : null,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(14)),
      child: expand
          ? Row(
              children: List.generate(items.length, (i) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < items.length - 1 ? 4 : 0),
                    child: _buildTab(items[i]),
                  ),
                );
              }),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: items.map((it) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _buildTab(it),
                  );
                }).toList(),
              ),
            ),
    );
  }
}

class AppTopBar extends StatelessWidget {
  final AppState state;
  const AppTopBar({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF093326), AppColors.deep, Color(0xFF0E4A38)],
        ),
        boxShadow: [BoxShadow(color: Color(0x2E0B3D2E), blurRadius: 14, offset: Offset(0, 3))],
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 6,
        bottom: 8,
        left: 10,
        right: 10,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.heat),
                  alignment: Alignment.center,
                  child: const Text('🌿', style: TextStyle(fontSize: 14)),
                ),
                const SizedBox(width: 6),
                const Flexible(
                  child: Text(
                    'UrbanHeat',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TopBadge(icon: '💧', text: state.fmtNum(state.drops)),
              const SizedBox(width: 4),
              _TopBadge(
                icon: state.streakWilted ? '🍂' : '🔥',
                text: '${state.streakN}',
                bg: state.streakWilted
                    ? const Color(0x2EB5702A)
                    : const Color(0x2EF26B1D),
                border: state.streakWilted
                    ? const Color(0x66D9A441)
                    : const Color(0x66F26B1D),
              ),
              const SizedBox(width: 4),
              Container(
                height: 30,
                padding: const EdgeInsets.only(left: 7, right: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: state.lang,
                    isDense: true,
                    dropdownColor: AppColors.deep,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.white),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                    selectedItemBuilder: (context) => ['ru', 'uz', 'en']
                        .map((c) => Center(child: Text('🌐 ${c.toUpperCase()}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5))))
                        .toList(),
                    items: const [
                      DropdownMenuItem(value: 'ru', child: Text('RU')),
                      DropdownMenuItem(value: 'uz', child: Text('UZ')),
                      DropdownMenuItem(value: 'en', child: Text('EN')),
                    ],
                    onChanged: (v) {
                      if (v != null) state.setLang(v);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: () => state.navigate(10),
                child: AvatarBadge(avatarId: state.userAvatar, size: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopBadge extends StatelessWidget {
  final String icon;
  final String text;
  final Color? bg;
  final Color? border;
  const _TopBadge({required this.icon, required this.text, this.bg, this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bg ?? Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border ?? Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 3),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
        ],
      ),
    );
  }
}

class AppBottomNav extends StatelessWidget {
  final AppState state;
  const AppBottomNav({super.key, required this.state});

  static const mainTabs = [
    (target: 0, ic: '🏠', key: 'nav_home', group: [0]),
    (target: 1, ic: '🗺️', key: 'nav_map3d', group: [1, 2, 3]),
    (target: 11, ic: '📸', key: 'nav_feed', group: [11]),
    (target: 4, ic: '🤝', key: 'nav_comm', group: [4, 5, 6, 8]),
    (target: 10, ic: '👤', key: 'nav_prof', group: [10, 7, 9]),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [BoxShadow(color: Color(0x140B3D2E), blurRadius: 18, offset: Offset(0, -4))],
      ),
      padding: EdgeInsets.only(top: 5, bottom: bottomPad + 5, left: 4, right: 4),
      child: Row(
        children: mainTabs.map((item) {
          final on = item.group.contains(state.navIndex);
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => state.navigate(item.target),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                decoration: BoxDecoration(
                  color: on ? AppColors.soft : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: on ? 1.08 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      child: Text(item.ic, style: const TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        state.t(item.key),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: on ? AppColors.deep2 : AppColors.mut,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = ((_ctrl.value - i * 0.16) % 1.0 + 1.0) % 1.0;
            final dy = t < 0.4 ? -4.0 * (1 - (t - 0.2).abs() / 0.2) : 0.0;
            return Transform.translate(
              offset: Offset(0, dy),
              child: Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.leaf.withValues(alpha: t < 0.4 ? 1.0 : 0.4),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

Future<void> showOnboardingDialog(BuildContext context, AppState state) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      var nameCtrl = TextEditingController();
      var dist = 0;
      var av = 'sprout';
      final freeAvs = avatarsList.where((a) => a.rarity == 'common').toList();
      return StatefulBuilder(
        builder: (ctx, setLocal) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          insetPadding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('UrbanHeatAI', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(state.t('onb_txt'), style: const TextStyle(fontSize: 13.5, color: AppColors.mut)),
                const SizedBox(height: 12),
                Text(state.t('pr_name'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                TextField(controller: nameCtrl),
                const SizedBox(height: 10),
                Text(state.t('district'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                DropdownButtonFormField<int>(
                  initialValue: dist,
                  items: List.generate(
                    districts.length,
                    (i) => DropdownMenuItem(value: i, child: Text(state.tTri(districts[i]))),
                  ),
                  onChanged: (v) => setLocal(() => dist = v ?? 0),
                ),
                const SizedBox(height: 12),
                Text(state.t('onb_av'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.95,
                  children: freeAvs.map((a) {
                    final sel = av == a.id;
                    return GestureDetector(
                      onTap: () => setLocal(() => av = a.id),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? AppColors.leaf : AppColors.line, width: 2),
                          color: sel ? AppColors.soft : Colors.white,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AvatarBadge(avatarId: a.id, size: 44),
                            const SizedBox(height: 4),
                            Text(state.t('ra_${a.rarity}'), style: const TextStyle(fontSize: 11, color: AppColors.mut)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      state.completeOnboarding(nameCtrl.text, dist, av);
                      Navigator.of(ctx).pop();
                    },
                    child: Text(state.t('onb_go')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showReportPlantingDialog(BuildContext context, AppState state) {
  return showDialog(
    context: context,
    builder: (ctx) {
      var kind = 'tree';
      var countCtrl = TextEditingController(text: '1');
      var orgId = state.myOrgId ?? '';
      Uint8List? photoBytes;
      String? statusText;
      final orgs = state.allOrgs();
      return StatefulBuilder(
        builder: (ctx, setLocal) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          insetPadding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.t('rp_title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(state.t('rp_desc'), style: const TextStyle(fontSize: 13, color: AppColors.mut)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(state.t('rp_kind'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          DropdownButtonFormField<String>(
                            initialValue: kind,
                            items: [
                              DropdownMenuItem(value: 'tree', child: Text(state.t('rp_tree'))),
                              DropdownMenuItem(value: 'shrub', child: Text(state.t('rp_shrub'))),
                            ],
                            onChanged: (v) => setLocal(() => kind = v ?? 'tree'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 100,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(state.t('rp_count'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          TextField(controller: countCtrl, keyboardType: TextInputType.number),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(state.t('rp_org'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: orgs.any((o) => o.id == orgId) ? orgId : '',
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: '', child: Text(state.t('rp_none'))),
                    ...orgs.map((o) => DropdownMenuItem(value: o.id, child: Text(state.tTri(o.name), overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) => setLocal(() => orgId = v ?? ''),
                ),
                const SizedBox(height: 10),
                Text(state.t('rp_photo'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () async {
                        final xf = await ImagePicker().pickImage(source: ImageSource.camera);
                        if (xf != null) {
                          final b = await xf.readAsBytes();
                          setLocal(() => photoBytes = b);
                        }
                      },
                      icon: const Icon(Icons.photo_camera, size: 18),
                      label: Text(state.t('cam_btn')),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () async {
                        final xf = await ImagePicker().pickImage(source: ImageSource.gallery);
                        if (xf != null) {
                          final b = await xf.readAsBytes();
                          setLocal(() => photoBytes = b);
                        }
                      },
                      icon: const Icon(Icons.photo_library, size: 18),
                      label: Text(state.t('gal_btn')),
                    ),
                  ],
                ),
                if (photoBytes != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(photoBytes!, height: 90, width: double.infinity, fit: BoxFit.cover),
                  ),
                ],
                if (statusText != null) StatusBox(statusText!),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (photoBytes == null) {
                            setLocal(() => statusText = state.t('rp_nofile'));
                            return;
                          }
                          final res = state.submitPlantingReport(
                            bytes: photoBytes!,
                            isTree: kind == 'tree',
                            count: int.tryParse(countCtrl.text) ?? 1,
                            orgId: orgId,
                          );
                          setLocal(() => statusText = res?.startsWith('OK:') == true ? res!.substring(3) : res);
                        },
                        child: Text(state.t('rp_send')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(state.t('close')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void showTopMembersDialog(BuildContext context, AppState state, {String? orgId, int? districtIdx}) {
  String title = '';
  final List<({String name, int trees, String av, bool me})> list = [];

  if (orgId != null) {
    final o = state.allOrgs().where((z) => z.id == orgId).firstOrNull;
    if (o == null) return;
    title = state.t('top_org', [state.tTri(o.name)]);
    if (!o.id.startsWith('u')) {
      final n = (o.members / 8).round().clamp(3, 12);
      final seed = o.id.codeUnits.fold<int>(0, (a, c) => a + c) * 7.0;
      final ws = List<double>.generate(n, (i) {
        final r = AppState.rnd(seed + i * 13);
        return r * r + 0.05;
      });
      final sum = ws.reduce((a, b) => a + b);
      final base = o.trees - (state.joinedOrgs[o.id]?['t'] ?? 0);
      for (var i = 0; i < n; i++) {
        list.add((
          name: AppState.genName(seed + i * 31),
          trees: (base * 0.85 * ws[i] / sum).round(),
          av: avatarsList[(AppState.rnd(seed + i * 3) * 14).floor()].id,
          me: false,
        ));
      }
    }
    if (state.myOrgId == o.id && state.userName != null) {
      list.add((
        name: state.userName!,
        trees: state.joinedOrgs[o.id]?['t'] ?? 0,
        av: state.userAvatar,
        me: true,
      ));
    }
  } else if (districtIdx != null) {
    title = state.t('top_dist', [state.tTri(districts[districtIdx])]);
    for (final p in demoPeople.where((x) => x.district == districtIdx)) {
      list.add((name: p.name, trees: p.trees, av: p.avatar, me: false));
    }
    for (var i = 0; i < 5; i++) {
      list.add((
        name: AppState.genName(districtIdx * 97.0 + i * 17),
        trees: (AppState.rnd(districtIdx * 5.0 + i) * 60).round(),
        av: avatarsList[(AppState.rnd(districtIdx + i * 7.0) * 14).floor()].id,
        me: false,
      ));
    }
    if (state.userDistrict == districtIdx && state.userName != null) {
      list.add((name: state.userName!, trees: state.trees, av: state.userAvatar, me: true));
    }
  }
  list.sort((a, b) => b.trees.compareTo(a.trees));

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.all(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Flexible(
                child: list.isEmpty
                    ? Text(state.t('top_none'), style: const TextStyle(color: AppColors.mut))
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.line),
                        itemBuilder: (_, i) {
                          final p = list[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  child: Text('${i + 1}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
                                ),
                                AvatarBadge(avatarId: p.av, size: 38),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${p.name}${p.me ? ' (${state.t('you')})' : ''}',
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                      Text(state.t('rank${rankOf(p.trees)}'),
                                          style: const TextStyle(fontSize: 12, color: AppColors.mut)),
                                    ],
                                  ),
                                ),
                                Pill('🌳 ${state.fmtNum(p.trees)}'),
                                if (!p.me) ...[
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: () {
                                      Navigator.of(ctx).pop();
                                      state.openDM(p.name, p.av);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(10)),
                                      child: const Text('💬'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              Text(state.t('top_note'), style: const TextStyle(fontSize: 12, color: AppColors.mut)),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(state.t('close'))),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
