import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';
import '../widgets/tree_painters.dart';

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _pulseTick = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final se = AppState.seasonOf();
    final activeTasks = state.tasks.where((x) => x['done'] != true).take(3).toList();
    final seasMerch = seasonMerch[se] ?? const [];
    const th = [0, 20, 60, 150, 300, 600];
    final stg = AppState.stageOf(state.gameXp);
    final nextXp = stg >= 5 ? 600 : th[stg + 1];
    final prevXp = th[stg];
    final xpFrac = stg >= 5 ? 1.0 : ((state.gameXp - prevXp) / (nextXp - prevXp)).clamp(0.04, 1.0);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Hero card
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const RadialGradient(
              center: Alignment(0.7, -0.5),
              radius: 1.35,
              colors: [Color(0xFF269E58), Color(0xFF0F6B4A), Color(0xFF0B3D2E)],
              stops: [0.0, 0.48, 1.0],
            ),
            boxShadow: const [BoxShadow(color: Color(0x280B3D2E), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.t('tribe_hello'), style: const TextStyle(fontSize: 13, color: Color(0xFFD7EFE0))),
              const SizedBox(height: 4),
              Text(
                state.t('hello', [state.userName ?? '']),
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                '${state.t('rank${rankOf(state.trees)}')} · ${state.tTri(districts[state.userDistrict])}',
                style: const TextStyle(fontSize: 13, color: Color(0xFFD7EFE0)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _HeroStatCount(value: state.drops, label: state.t('drops'), fmt: state.fmtNum),
                  const SizedBox(width: 14),
                  _HeroStatCount(value: state.trees, label: state.t('trees_planted'), fmt: (n) => '$n'),
                  const SizedBox(width: 14),
                  _HeroStatCount(value: state.streakN, label: state.t('streak_days'), fmt: (n) => '$n'),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.heat),
                    onPressed: () {
                      setState(() => _pulseTick++);
                      showReportPlantingDialog(context, state);
                    },
                    child: Text(state.t('btn_report')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      setState(() => _pulseTick++);
                      state.navigate(7);
                    },
                    child: Text(state.t('btn_care')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => setState(() => _pulseTick++),
                child: Container(
                  height: 185,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: RadialGradient(
                      colors: [
                        AppColors.lime.withValues(alpha: 0.32),
                        const Color(0x22FFFBE6),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.45, 0.78],
                    ),
                  ),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_pulseTick),
                    tween: Tween(begin: _pulseTick > 0 ? 1.07 : 1.0, end: 1.0),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                    child: TreeIllustration(
                      stage: stg,
                      health: state.gameHealth,
                      height: 175,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0x6B08241B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.lime.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            state.t('st$stg'),
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFD9FF9E)),
                          ),
                        ),
                        Text(
                          stg >= 5 ? state.t('xp_max') : '${state.gameXp} / $nextXp XP',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFE7F8EC)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: xpFrac),
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutCubic,
                        builder: (_, val, _) => LinearProgressIndicator(
                          value: val,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          valueColor: const AlwaysStoppedAnimation(AppColors.lime),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Streak card with 7-day interactive tracker
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.t('streak_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 102,
                    height: 102,
                    child: StreakSproutIllustration(streak: state.streakN, wilted: state.streakWilted, height: 102),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.streakWilted
                          ? state.t('streak_wilt', [state.streakN])
                          : (state.streakLast == AppState.todayStr() ? state.t('streak_today') : state.t('streak_need')),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _StreakWeekBar(state: state),
            ],
          ),
        ),

        // Today tasks card
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.t('tasks_today'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (activeTasks.isEmpty)
                Text(state.t('ai_tasks_desc'), style: Theme.of(context).textTheme.bodySmall)
              else
                ...activeTasks.map((tk) {
                  final k = tk['k'] as String;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(state.t(k), style: const TextStyle(fontWeight: FontWeight.w600))),
                        const SizedBox(width: 8),
                        Pill('+${taskDefs[k]!.reward} 💧', variant: 'blue'),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 4),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                onPressed: () => state.navigate(3),
                child: Text(state.t('open_ai')),
              ),
            ],
          ),
        ),

        // Seasonal merch preview
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.t('season_merch'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Pill(state.t('sh_season', [state.t('se_$se')]), variant: 'gold'),
                  Text(state.t('sh_left', [AppState.seasonDaysLeft()]), style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 8),
              ...seasMerch.map((p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE6F4FF)),
                          alignment: Alignment.center,
                          child: Text(p.emoji, style: const TextStyle(fontSize: 22)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(state.tTri(p.name), style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(state.tTri(p.mat), style: const TextStyle(fontSize: 12.5, color: AppColors.mut)),
                            ],
                          ),
                        ),
                        Pill('${p.price} 💧', variant: 'blue'),
                      ],
                    ),
                  )),
              const SizedBox(height: 6),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                onPressed: () => state.navigate(9),
                child: Text(state.t('open_shop')),
              ),
            ],
          ),
        ),

        // How it works
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.t('how_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              _HowItem('🗺', state.t('how1'), state.t('how1t')),
              const SizedBox(height: 10),
              _HowItem('🌳', state.t('how2'), state.t('how2t')),
              const SizedBox(height: 10),
              _HowItem('💧', state.t('how3'), state.t('how3t')),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroStatCount extends StatelessWidget {
  final int value;
  final String label;
  final String Function(int) fmt;
  const _HeroStatCount({required this.value, required this.label, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Text(
              fmt(v),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFFCDEBD9))),
        ],
      ),
    );
  }
}

class _StreakWeekBar extends StatelessWidget {
  final AppState state;
  const _StreakWeekBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dow = (now.weekday - 1).clamp(0, 6); // 0=Mon..6=Sun
    final doneToday = state.streakLast == AppState.todayStr();
    final activeDays = state.streakWilted ? 0 : (doneToday ? (dow + 1).clamp(0, state.streakN) : state.streakN);

    return Row(
      children: List.generate(7, (i) {
        final isToday = i == dow;
        final isDone = !state.streakWilted &&
            (doneToday ? (i <= dow && i > dow - activeDays) : (i < dow && i >= dow - state.streakN));
        final ic = state.streakWilted && isToday ? '🍂' : (isDone ? '💧' : (isToday ? '🔥' : '·'));
        final bg = isToday && !isDone
            ? const Color(0xFFFFF6EF)
            : (isDone ? const Color(0xFFE4F6EB) : const Color(0xFFF7FBF7));
        final border = isToday
            ? (isDone ? AppColors.leaf : AppColors.heat)
            : (isDone ? AppColors.lime : AppColors.line);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 6 ? 5 : 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: isToday ? () => state.navigate(7) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: border, width: isToday ? 1.8 : 1.0),
                ),
                child: Column(
                  children: [
                    Text(
                      state.t('wd_$i'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isToday && !isDone ? const Color(0xFFA34510) : AppColors.mut,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(ic, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _HowItem extends StatelessWidget {
  final String emoji;
  final String title;
  final String desc;
  const _HowItem(this.emoji, this.title, this.desc);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 2),
              Text(desc, style: const TextStyle(fontSize: 13, color: AppColors.mut)),
            ],
          ),
        ),
      ],
    );
  }
}
