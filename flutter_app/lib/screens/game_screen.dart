import 'dart:async';
import 'package:flutter/material.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';
import '../widgets/tree_painters.dart';

class GameScreen extends StatefulWidget {
  final AppState state;
  const GameScreen({super.key, required this.state});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  String _msg = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.state.tickGame();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        widget.state.tickGame();
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _hm(int ms) {
    final m = (ms / 60000).ceil();
    final en = widget.state.lang == 'en';
    if (m >= 60) return '${m ~/ 60}${en ? 'h' : 'ч'} ${m % 60}${en ? 'm' : 'м'}';
    return '$m${en ? 'm' : 'м'}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final stg = AppState.stageOf(s.gameXp);
    const th = [0, 20, 60, 150, 300, 600, 600];
    final growthFrac = stg >= 5 ? 1.0 : ((s.gameXp - th[stg]) / (th[stg + 1] - th[stg])).clamp(0.0, 1.0);
    final now = DateTime.now().millisecondsSinceEpoch;
    final healthColor = s.gameHealth > 60
        ? AppColors.leaf
        : (s.gameHealth > 30 ? const Color(0xFFC9A13B) : const Color(0xFFD9534F));
    final restoreCost = 10 + s.streakN * 2;
    final displayMsg = _msg.isNotEmpty ? _msg : (s.gameWater < 25 ? s.t('g_thirsty') : '');

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(s.t('g_title'), style: Theme.of(context).textTheme.titleLarge),
                  Pill(s.t('st$stg')),
                ],
              ),
              const SizedBox(height: 8),
              TreeIllustration(stage: stg, health: s.gameHealth, height: 220),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _GameBar(label: s.t('g_water'), value: s.gameWater / 100, color: AppColors.drop)),
                  const SizedBox(width: 8),
                  Expanded(child: _GameBar(label: s.t('g_health'), value: s.gameHealth / 100, color: healthColor)),
                  const SizedBox(width: 8),
                  Expanded(child: _GameBar(label: s.t('g_growth'), value: growthFrac, color: AppColors.lime)),
                ],
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 3.1,
                children: ['water', 'feed', 'loosen', 'pest'].map((k) {
                  final left = (s.gameCd[k] ?? 0) - now;
                  final bg = k == 'water' ? AppColors.drop : (k == 'feed' ? AppColors.leaf : AppColors.soft);
                  final fg = (k == 'water' || k == 'feed') ? Colors.white : AppColors.deep2;
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: bg, foregroundColor: fg, padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: left > 0
                        ? null
                        : () {
                            final res = s.doGameAct(k);
                            if (res != null) setState(() => _msg = res);
                          },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${s.t('ga_$k')}${left > 0 ? ' · ${_hm(left)}' : ''}'),
                    ),
                  );
                }).toList(),
              ),
              if (displayMsg.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(displayMsg, style: const TextStyle(color: AppColors.mut, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('streak_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              StreakSproutIllustration(streak: s.streakN, wilted: s.streakWilted, height: 170),
              const SizedBox(height: 6),
              if (s.streakWilted) ...[
                Text(s.t('streak_wilt', [s.streakN]),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB5702A))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.drop),
                      onPressed: s.restoreStreak,
                      child: Text(s.t('streak_restore', [restoreCost])),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: s.resetStreak,
                      child: Text(s.t('streak_reset')),
                    ),
                  ],
                ),
              ] else ...[
                Text(s.t('streak_ok', [s.streakN, s.streakBest])),
                const SizedBox(height: 2),
                Text(
                  s.streakLast == AppState.todayStr() ? s.t('streak_today') : s.t('streak_need'),
                  style: const TextStyle(color: AppColors.mut, fontSize: 13),
                ),
              ],
              const SizedBox(height: 8),
              Text(s.t('streak_rules'), style: const TextStyle(color: AppColors.mut, fontSize: 12.5)),
            ],
          ),
        ),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('g_demo'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(s.t('g_demo_txt'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () => s.shiftTime(1),
                    child: Text(s.t('g_next')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerBg, foregroundColor: AppColors.dangerInk),
                    onPressed: () => s.shiftTime(2),
                    child: Text(s.t('g_skip')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GameBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _GameBar({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.mut)),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: const Color(0xFFE5EEE8),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
