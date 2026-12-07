import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class RankScreen extends StatefulWidget {
  final AppState state;
  const RankScreen({super.key, required this.state});

  @override
  State<RankScreen> createState() => _RankScreenState();
}

class _RankScreenState extends State<RankScreen> {
  String _mode = 'people';
  int _starsPick = 0;
  final _rvCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.state.myReview != null) {
      _starsPick = (widget.state.myReview!['s'] as num?)?.toInt() ?? 0;
      _rvCtrl.text = (widget.state.myReview!['x'] ?? '').toString();
    }
  }

  @override
  void dispose() {
    _rvCtrl.dispose();
    super.dispose();
  }

  String _starsStr(int n) => '★' * n + '☆' * (5 - n);

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final r = rankOf(s.trees);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarBadge(avatarId: s.userAvatar, size: 64),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.t('ps_rank')} ${r + 1}/10', style: const TextStyle(fontSize: 12.5, color: AppColors.mut)),
                        Text(s.t('rank$r'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('🌳 ${s.trees} · 💧 ${s.fmtNum(s.drops)}', style: const TextStyle(color: AppColors.mut)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (r < 9) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ((s.trees - rankThresholds[r]) / (rankThresholds[r + 1] - rankThresholds[r])).clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: const Color(0xFFE5EEE8),
                    valueColor: const AlwaysStoppedAnimation(AppColors.leaf),
                  ),
                ),
                const SizedBox(height: 6),
                Text(s.t('rk_next', [s.t('rank${r + 1}'), rankThresholds[r + 1] - s.trees]),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.mut)),
              ] else
                Text(s.t('rk_max'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),

        // 10 ranks ladder
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('rk_ladder'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.9,
                children: List.generate(rankThresholds.length, (i) {
                  final on = i == r;
                  final done = i < r;
                  return Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: on ? const Color(0xFFE2F4E6) : const Color(0xFFF3F8F3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: on ? AppColors.leaf : Colors.transparent, width: 2),
                    ),
                    child: AnimatedOpacity(
                      opacity: done ? 0.78 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(rankIcons[i], style: const TextStyle(fontSize: 18)),
                          Text(s.t('rank$i'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          Text(s.t('rk_from', [rankThresholds[i]]),
                              style: const TextStyle(fontSize: 11.5, color: AppColors.mut)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),

        // Leaderboard tabs
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedTabs(
                items: [
                  (id: 'people', label: s.t('rk_people')),
                  (id: 'dist', label: s.t('rk_dist')),
                  (id: 'orgs', label: s.t('rk_orgs')),
                  (id: 'reviews', label: s.t('rk_rev')),
                ],
                selected: _mode,
                onSelect: (m) => setState(() => _mode = m),
              ),
              if (_mode == 'people') ..._buildPeople(s),
              if (_mode == 'dist') ..._buildDistricts(s),
              if (_mode == 'orgs') ..._buildOrgs(s),
              if (_mode == 'reviews') ..._buildReviews(s),
              const SizedBox(height: 8),
              Text(s.t('demo_data'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildPeople(AppState s) {
    final people = [
      ...s.leaderboardPeople.map((p) => (name: p.name, d: p.district, tr: p.trees, av: p.avatar, me: false)),
      if (s.userName != null)
        (name: s.userName!, d: s.userDistrict, tr: s.trees, av: s.userAvatar, me: true),
    ]..sort((a, b) {
        final cmp = b.tr.compareTo(a.tr);
        if (cmp != 0) return cmp;
        return a.me ? -1 : 1;
      });

    return List.generate(people.length, (i) {
      final p = people[i];
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: p.me ? const Color(0xFFEEF8EE) : null,
          borderRadius: p.me ? BorderRadius.circular(12) : null,
          border: !p.me && i < people.length - 1 ? const Border(bottom: BorderSide(color: AppColors.line)) : null,
        ),
        child: Row(
          children: [
            SizedBox(width: 24, child: Text('${i + 1}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
            AvatarBadge(avatarId: p.av, size: 40),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${p.name}${p.me ? ' (${s.t('you')})' : ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${s.t('rank${rankOf(p.tr)}')} · ${s.tTri(districts[p.d])}',
                      style: const TextStyle(fontSize: 12, color: AppColors.mut)),
                ],
              ),
            ),
            Pill('🌳 ${s.fmtNum(p.tr)}'),
            if (!p.me) ...[
              const SizedBox(width: 6),
              InkWell(
                onTap: () => s.openDM(p.name, p.av),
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
    });
  }

  List<Widget> _buildDistricts(AppState s) {
    final sc = List.generate(districts.length, (i) => {'i': i, 's': 0, 'tr': 0});
    for (final o in s.allOrgs()) {
      sc[o.district]['s'] = sc[o.district]['s']! + o.score;
      sc[o.district]['tr'] = sc[o.district]['tr']! + o.trees;
    }
    for (final p in demoPeople) {
      sc[p.district]['s'] = sc[p.district]['s']! + p.trees * 5;
      sc[p.district]['tr'] = sc[p.district]['tr']! + p.trees;
    }
    sc[s.userDistrict]['s'] = sc[s.userDistrict]['s']! + s.trees * 5;
    sc[s.userDistrict]['tr'] = sc[s.userDistrict]['tr']! + s.trees;
    sc.sort((a, b) => b['s']!.compareTo(a['s']!));
    final mx = sc.first['s']! > 0 ? sc.first['s']! : 1;

    return [
      Text(s.t('top_tap'), style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 6),
      ...List.generate(sc.length, (n) {
        final d = sc[n];
        return InkWell(
          onTap: () => showTopMembersDialog(context, s, districtIdx: d['i']),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: n < sc.length - 1 ? const Border(bottom: BorderSide(color: AppColors.line)) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(width: 24, child: Text('${n + 1}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s.tTri(districts[d['i']!])} ›', style: const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: d['s']! / mx,
                              minHeight: 8,
                              backgroundColor: const Color(0xFFE5EEE8),
                              valueColor: const AlwaysStoppedAnimation(AppColors.leaf),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Wrap(
                    spacing: 6,
                    children: [
                      Pill('🌳 ${s.fmtNum(d['tr']!)}'),
                      Pill('${s.fmtNum(d['s']!)} ${s.t('tr_pts')}', variant: 'blue'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildOrgs(AppState s) {
    final list = s.orgRank();
    return [
      Text(s.t('top_tap'), style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 6),
      ...List.generate(list.length, (i) {
        final o = list[i];
        return InkWell(
          onTap: () => showTopMembersDialog(context, s, orgId: o.id),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i < list.length - 1 ? const Border(bottom: BorderSide(color: AppColors.line)) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(width: 24, child: Text('${i + 1}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s.tTri(o.name)} ›', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${s.t('ty_${o.type}')} · ${s.tTri(districts[o.district])}',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.mut)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Wrap(
                    spacing: 6,
                    children: [
                      Pill('🌳 ${s.fmtNum(o.trees)}'),
                      Pill('${s.fmtNum(o.score)} ${s.t('tr_pts')}', variant: 'blue'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildReviews(AppState s) {
    final all = [
      if (s.myReview != null)
        (
          name: s.userName ?? '',
          stars: (s.myReview!['s'] as num).toInt(),
          text: (s.myReview!['x'] ?? '').toString(),
          date: AppState.dateStr(DateTime.fromMillisecondsSinceEpoch((s.myReview!['t'] as num).toInt())),
          demo: false,
        ),
      ...demoReviews.map((r) => (name: r.name, stars: r.stars, text: s.tTri(r.text), date: r.date, demo: true)),
    ];
    final avg = all.fold<int>(0, (a, r) => a + r.stars) / all.length;

    return [
      Row(
        children: [
          Text(avg.toStringAsFixed(1), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_starsStr(avg.round()), style: const TextStyle(color: Color(0xFFF2A516), fontSize: 20)),
              Text(s.t('rv_avg', [avg.toStringAsFixed(1), all.length]),
                  style: const TextStyle(fontSize: 13, color: AppColors.mut)),
            ],
          ),
        ],
      ),
      const SizedBox(height: 8),
      ...[5, 4, 3, 2, 1].map((v) {
        final cnt = all.where((r) => r.stars == v).length;
        return Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            children: [
              SizedBox(width: 16, child: Text('$v')),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: cnt / all.length,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE5EEE8),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFF2A516)),
                  ),
                ),
              ),
              SizedBox(width: 22, child: Text('$cnt', textAlign: TextAlign.right, style: const TextStyle(color: AppColors.mut))),
            ],
          ),
        );
      }),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFF6FAF5), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.t('rv_your'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 4),
            Row(
              children: List.generate(5, (i) {
                final val = i + 1;
                return GestureDetector(
                  onTap: () => setState(() => _starsPick = val),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      val <= _starsPick ? '★' : '☆',
                      style: const TextStyle(fontSize: 32, color: Color(0xFFF2A516)),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _rvCtrl,
              maxLines: 3,
              decoration: InputDecoration(hintText: s.t('rv_ph')),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                if (_starsPick == 0) {
                  s.toast(s.t('rv_need'));
                  return;
                }
                s.saveReview(_starsPick, _rvCtrl.text);
              },
              child: Text(s.myReview != null ? s.t('rv_upd') : s.t('rv_send')),
            ),
            const SizedBox(height: 6),
            Text(s.t('rv_demo'), style: const TextStyle(fontSize: 12, color: AppColors.mut)),
          ],
        ),
      ),
      const SizedBox(height: 10),
      ...all.map((r) => Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(_starsStr(r.stars), style: const TextStyle(color: Color(0xFFF2A516))),
                    Pill(r.demo ? s.t('rv_sample') : s.t('rv_you'), variant: r.demo ? 'gold' : 'green'),
                  ],
                ),
                const SizedBox(height: 4),
                Text(r.text),
                Text(r.date, style: const TextStyle(fontSize: 12, color: AppColors.mut)),
              ],
            ),
          )),
    ];
  }
}
