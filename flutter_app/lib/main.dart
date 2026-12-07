import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/ai_screen.dart';
import 'screens/chats_screen.dart';
import 'screens/feed_screen.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/rank_screen.dart';
import 'screens/scene3d_screen.dart';
import 'screens/shop_screen.dart';
import 'screens/territories_screen.dart';
import 'screens/volunteers_screen.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/common_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const UrbanHeatApp());
}

class UrbanHeatApp extends StatefulWidget {
  const UrbanHeatApp({super.key});

  @override
  State<UrbanHeatApp> createState() => _UrbanHeatAppState();
}

class _UrbanHeatAppState extends State<UrbanHeatApp> {
  final AppState _state = AppState();
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  String? _toastMsg;
  Timer? _toastTimer;
  bool _onboardingShown = false;

  @override
  void initState() {
    super.initState();
    _state.onToast = (msg) {
      _toastTimer?.cancel();
      if (mounted) setState(() => _toastMsg = msg);
      _toastTimer = Timer(const Duration(milliseconds: 2600), () {
        if (mounted) setState(() => _toastMsg = null);
      });
    };
    _state.init().then((_) {
      if (mounted && _state.needsOnboarding && !_onboardingShown) {
        _onboardingShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = _navKey.currentContext;
          if (ctx != null) showOnboardingDialog(ctx, _state);
        });
      }
    });
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'UrbanHeatAI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          return PopScope(
            canPop: _state.navIndex == 0 && _state.openChatId == null,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (_state.navIndex == 6 && _state.openChatId != null) {
                _state.openChatId = null;
                _state.navigate(6);
                return;
              }
              if (_state.navIndex != 0) {
                _state.navigate(0);
              }
            },
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
                systemNavigationBarColor: Colors.white,
                systemNavigationBarIconBrightness: Brightness.dark,
              ),
              child: Scaffold(
              body: Stack(
                children: [
                  Column(
                    children: [
                      AppTopBar(state: _state),
                      _buildSubNav(),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          switchInCurve: Curves.easeOutCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.03),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(_state.navIndex),
                            child: _buildBody(),
                          ),
                        ),
                      ),
                      AppBottomNav(state: _state),
                    ],
                  ),
                  if (_toastMsg != null)
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: MediaQuery.of(context).padding.bottom + 82,
                      child: Center(
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                            decoration: BoxDecoration(
                              color: AppColors.deep,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 20, offset: Offset(0, 6))],
                            ),
                            child: Text(
                              _toastMsg!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubNav() {
    final idx = _state.navIndex;
    List<({String id, String label})>? tabs;
    if (idx == 1 || idx == 2 || idx == 3) {
      tabs = [
        (id: '1', label: _state.t('nav_map')),
        (id: '2', label: _state.t('nav_3d')),
        (id: '3', label: _state.t('nav_ai_short')),
      ];
    } else if (idx == 4 || idx == 5 || idx == 6 || idx == 8) {
      tabs = [
        (id: '4', label: _state.t('nav_terr')),
        (id: '5', label: _state.t('nav_vol')),
        (id: '6', label: _state.t('nav_chat')),
        (id: '8', label: _state.t('nav_rank')),
      ];
    } else if (idx == 10 || idx == 7 || idx == 9) {
      tabs = [
        (id: '10', label: _state.t('nav_prof')),
        (id: '7', label: _state.t('nav_game')),
        (id: '9', label: _state.t('nav_shop')),
      ];
    }
    if (tabs == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: AppColors.bg,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: SegmentedTabs(
        items: tabs,
        selected: '$idx',
        expand: true,
        onSelect: (v) => _state.navigate(int.parse(v)),
      ),
    );
  }

  Widget _buildBody() {
    switch (_state.navIndex) {
      case 0:
        return HomeScreen(state: _state);
      case 1:
        return MapScreen(state: _state);
      case 2:
        return Scene3DScreen(state: _state);
      case 3:
        return AiScreen(state: _state);
      case 4:
        return TerritoriesScreen(state: _state);
      case 5:
        return VolunteersScreen(state: _state);
      case 6:
        return ChatsScreen(state: _state);
      case 7:
        return GameScreen(state: _state);
      case 8:
        return RankScreen(state: _state);
      case 9:
        return ShopScreen(state: _state);
      case 10:
        return ProfileScreen(state: _state);
      case 11:
        return FeedScreen(state: _state);
      default:
        return HomeScreen(state: _state);
    }
  }
}
