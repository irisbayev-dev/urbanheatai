import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/catalog.dart';
import 'i18n.dart';
import 'services/api_client.dart';
import 'services/geo_api.dart';
import 'services/image_analyzer.dart';

class AiChatMessage {
  final String who; // 'me' or 'bot'
  final String text;
  final String mode;
  final Uint8List? imageBytes;
  AiChatMessage({required this.who, required this.text, required this.mode, this.imageBytes});
}

class AppState extends ChangeNotifier {
  static const _storageKey = 'urbanheatai_v1';
  SharedPreferences? _prefs;
  Timer? _syncDebounce;
  bool apiOnline = false;
  List<OrgModel>? _serverOrgs;
  List<EventModel>? _serverEvents;
  List<DemoPerson>? _serverLeaderboard;
  List<Map<String, dynamic>> feedPosts = [];
  bool feedLoading = false;

  List<DemoPerson> get leaderboardPeople => _serverLeaderboard ?? demoPeople;

  // Persistent state
  String deviceId = '';
  String? userId;
  String? userEmail;
  String? authToken;
  String lang = 'ru';
  String? userName;
  int userDistrict = 0;
  String userAvatar = 'sprout';
  int drops = 0;
  int trees = 0;
  int shrubs = 0;
  List<Map<String, dynamic>> hist = [];
  List<String> ownedAvatars = ['sprout', 'leaf', 'drop', 'sun', 'bug', 'tree'];
  List<Map<String, dynamic>> orders = [];
  List<Map<String, dynamic>> recRequests = [];
  List<OrgModel> userOrgs = [];
  String? myOrgId;
  Map<String, Map<String, int>> joinedOrgs = {};
  List<EventModel> userEvents = [];
  Map<String, int> evJoined = {};
  Map<String, int> evDone = {};
  bool volOn = false;
  List<String> volSkills = [];
  String volAvail = 'we';
  List<Map<String, dynamic>> tasks = [];
  int tasksDone = 0;
  List<String> imageHashes = [];
  String photoDayDate = '';
  int photoDayCount = 0;
  String lastLogin = '';
  Map<String, Map<String, num>> seasonStats = {};
  Map<String, Map<String, dynamic>> chats = {};
  Map<String, dynamic>? myReview;

  // Game & Streak
  int gameXp = 0;
  double gameWater = 70;
  double gameHealth = 90;
  int gameTickMs = DateTime.now().millisecondsSinceEpoch;
  Map<String, int> gameCd = {};
  int streakN = 0;
  int streakBest = 0;
  String streakLast = '';
  bool streakWilted = false;

  // UI / Session state
  int navIndex = 0;
  String? openChatId;
  String aiMode = 'insp';
  final Map<String, List<AiChatMessage>> aiLogs = {'insp': [], 'bio': [], 'adv': []};
  List<AiChatMessage> get aiChatLog => aiLogs[aiMode] ??= [];
  bool aiTyping = false;
  final Map<String, bool> chatTyping = {};

  // Map & Plan state
  List<LatLng> mapPolygon = [];
  List<({LatLng point, bool isTree})> mapPlantingPoints = [];
  double? greenPct;
  double? currentTempC;
  String? weatherTime;
  String scenario = 'standard';
  int planTrees = 45;
  int planShrubs = 70;
  int treePrice = 120000;
  int shrubPrice = 45000;
  bool includeIrrigation = true;
  bool includeCare = true;
  List<Uint8List> residentPhotos = [];

  // 3D state
  String mode3d = 'photo';
  Uint8List? photo3dBytes;
  img.Image? photo3dImage;
  SiteInfo? site3d;
  bool site3dLoading = false;
  String? site3dStatus;
  Map<int, bool> photo3dOverrides = {};
  int windDir = 315;
  double windSpeed = 3.0;
  bool windShowTrees = true;
  double baValue = 0.0;

  // Toast callback
  void Function(String msg)? onToast;

  bool get needsOnboarding => userName == null;
  bool get isAuthenticated => userId != null && userId!.isNotEmpty && userEmail != null && userEmail!.isNotEmpty;
  String t(String key, [List<Object> args = const []]) => tr(lang, key, args);
  String tTri(dynamic val) => tri(lang, val);

  String fmtNum(num n) {
    final s = n.round().toString();
    final sep = lang == 'en' ? ',' : ' ';
    final buf = StringBuffer();
    var count = 0;
    for (var i = s.length - 1; i >= 0; i--) {
      if (s[i] == '-') {
        buf.write('-');
        continue;
      }
      if (count > 0 && count % 3 == 0) buf.write(sep);
      buf.write(s[i]);
      count++;
    }
    return buf.toString().split('').reversed.join();
  }

  String fmtArea(double a) {
    if (a >= 1e4) {
      final unit = lang == 'en' ? ' ha' : (lang == 'uz' ? ' ga' : ' га');
      return (a / 1e4).toStringAsFixed(2) + unit;
    }
    return fmtNum(a) + (lang == 'ru' ? ' м²' : ' m²');
  }

  static String dateStr(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String todayStr() => dateStr(DateTime.now());
  static String daysAgoStr(int n) => dateStr(DateTime.now().subtract(Duration(days: n)));

  static String seasonOf([int? month0]) {
    final m = month0 ?? (DateTime.now().month - 1);
    if (m == 11 || m < 2) return 'winter';
    if (m < 5) return 'spring';
    if (m < 8) return 'summer';
    return 'autumn';
  }

  static int seasonDaysLeft() {
    final n = DateTime.now();
    final y = n.year;
    final m = n.month - 1;
    final end = m == 11
        ? DateTime(y + 1, 3, 1)
        : m < 2
            ? DateTime(y, 3, 1)
            : m < 5
                ? DateTime(y, 6, 1)
                : m < 8
                    ? DateTime(y, 9, 1)
                    : DateTime(y, 12, 1);
    return end.difference(n).inDays + 1;
  }

  static String seasonKey() {
    final now = DateTime.now();
    return '${seasonOf()}${now.year}${now.month == 12 ? 1 : 0}';
  }

  num seasonStat(String k) {
    final sk = seasonKey();
    return seasonStats[sk]?[k] ?? 0;
  }

  void seasonAdd(String k, num v) {
    final sk = seasonKey();
    seasonStats[sk] ??= {};
    seasonStats[sk]![k] = (seasonStats[sk]![k] ?? 0) + v;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _loadFromJson(j);
      } catch (_) {}
    }
    if (deviceId.isEmpty) {
      deviceId = 'dev_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(99999)}';
    }
    if (!needsOnboarding) {
      dailyCheck();
      ensureTasks();
    }
    ensureChats();
    if (aiChatLog.isEmpty) {
      aiChatLog.add(AiChatMessage(who: 'bot', text: t('ai_hello', [botName()]), mode: aiMode));
    }
    notifyListeners();
    unawaited(bootstrapFromApi());
    unawaited(loadFeedPosts());
  }

  bool _isMyServerMessage(Map<String, dynamic> m) {
    final sid = m['senderId']?.toString();
    final sdev = m['senderDeviceId']?.toString();
    if (userId != null && userId!.isNotEmpty && sid != null && sid.isNotEmpty) {
      return sid == userId;
    }
    if (deviceId.isNotEmpty && sdev != null && sdev.isNotEmpty) {
      return sdev == deviceId;
    }
    return userName != null && userName!.isNotEmpty && m['senderName'] == userName;
  }

  Map<String, dynamic> _mapServerChatMessage(Map<String, dynamic> m) {
    final created = DateTime.tryParse((m['createdAt'] ?? '').toString())?.millisecondsSinceEpoch ??
        DateTime.now().millisecondsSinceEpoch;
    final isMe = _isMyServerMessage(m);
    return <String, dynamic>{
      if (m['id'] != null) 'id': m['id'].toString(),
      if (isMe) 'me': 1 else 'f': (m['senderName'] ?? 'User').toString(),
      'av': (m['senderAvatar'] ?? 'sprout').toString(),
      'txt': (m['text'] ?? '').toString(),
      't': created,
      'pending': false,
    };
  }

  Future<void> bootstrapFromApi() async {
    final data = await ApiClient.bootstrap(deviceId, userId: userId);
    if (data == null || data['ok'] != true) return;
    apiOnline = true;

    if (isAuthenticated && data['user'] is Map) {
      _applyServerUser(Map<String, dynamic>.from(data['user'] as Map));
    }

    final tList = data['territories'] as List?;
    if (tList != null && tList.isNotEmpty) {
      _serverOrgs = tList.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        if (m['joined'] == true) myOrgId = m['id']?.toString();
        return OrgModel(
          id: m['id'].toString(),
          name: m['name'],
          type: (m['type'] ?? 'school').toString(),
          district: (m['district'] as num?)?.toInt() ?? 0,
          score: (m['points'] as num?)?.toInt() ?? 0,
          members: (m['membersCount'] as num?)?.toInt() ?? 0,
          trees: (m['treesCount'] as num?)?.toInt() ?? 0,
          area: (m['areaSqm'] as num?)?.toInt(),
        );
      }).toList();
    }

    final eList = data['events'] as List?;
    if (eList != null && eList.isNotEmpty) {
      _serverEvents = eList.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        final id = m['id'].toString();
        if (m['joined'] == true) evJoined[id] = 1;
        if (m['checkedIn'] == true) evDone[id] = DateTime.now().millisecondsSinceEpoch;
        return EventModel(
          id: id,
          date: (m['date'] ?? '').toString(),
          district: (m['district'] as num?)?.toInt() ?? 0,
          name: m['title'],
          slots: (m['maxSpots'] as num?)?.toInt() ?? 20,
          taken: (m['currentSpots'] as num?)?.toInt() ?? 0,
          reward: (m['rewardDrops'] as num?)?.toInt() ?? 30,
        );
      }).toList();
    }

    final lb = data['leaderboard'] as List?;
    if (lb != null && lb.isNotEmpty) {
      _serverLeaderboard = lb
          .map((e) => Map<String, dynamic>.from(e as Map))
          .where((m) => m['deviceId'] != deviceId)
          .map((m) => DemoPerson(
                (m['name'] ?? 'Guest').toString(),
                (m['district'] as num?)?.toInt() ?? 0,
                (m['treesCount'] as num?)?.toInt() ?? 0,
                (m['avatarId'] ?? 'sprout').toString(),
              ))
          .toList();
    }

    final chatRooms = data['chats'] as List?;
    if (chatRooms != null) {
      for (final rawRoom in chatRooms) {
        final r = Map<String, dynamic>.from(rawRoom as Map);
        final rid = r['id'].toString();
        final msgsRaw = (r['messages'] as List?) ?? [];
        final mapped = msgsRaw
            .map((rawM) => _mapServerChatMessage(Map<String, dynamic>.from(rawM as Map)))
            .toList();
        if (chats.containsKey(rid)) {
          if (mapped.isNotEmpty) chats[rid]!['msgs'] = mapped;
        } else {
          chats[rid] = {
            'id': rid,
            'type': (r['type'] ?? 'group').toString(),
            if (rid == 'c_all') 'tk': 'ch_all' else 'title': r['title'] is List ? tTri(r['title']) : (r['title'] ?? rid).toString(),
            'av': (r['avatarId'] ?? 'tree').toString(),
            'members': 1240,
            'unread': 0,
            'msgs': mapped,
          };
        }
      }
    }

    save(syncRemote: false);
    notifyListeners();
  }

  void _applyServerUser(Map<String, dynamic> u) {
    if (u['id'] != null) userId = u['id'].toString();
    if (u['email'] != null && u['email'].toString().isNotEmpty) {
      userEmail = u['email'].toString();
    }
    if (u['name'] != null && u['name'].toString().isNotEmpty) {
      userName = u['name'].toString();
    }
    userDistrict = (u['district'] as num?)?.toInt() ?? userDistrict;
    if (u['avatarId'] != null) userAvatar = u['avatarId'].toString();
    drops = (u['drops'] as num?)?.toInt() ?? drops;
    trees = (u['treesCount'] as num?)?.toInt() ?? trees;
    shrubs = (u['shrubsCount'] as num?)?.toInt() ?? shrubs;
    streakN = (u['streakDays'] as num?)?.toInt() ?? streakN;
    streakBest = (u['streakBest'] as num?)?.toInt() ?? streakBest;
    if (u['streakWilted'] is bool) streakWilted = u['streakWilted'] as bool;
    if (u['lastWateredAt'] != null) {
      final dt = DateTime.tryParse(u['lastWateredAt'].toString());
      if (dt != null) streakLast = dateStr(dt);
    }
    gameXp = (u['xp'] as num?)?.toInt() ?? gameXp;
    gameWater = (u['waterLevel'] as num?)?.toDouble() ?? gameWater;
    gameHealth = (u['healthLevel'] as num?)?.toDouble() ?? gameHealth;
    if (u['unlockedAvatars'] is List && (u['unlockedAvatars'] as List).isNotEmpty) {
      ownedAvatars = (u['unlockedAvatars'] as List).map((e) => e.toString()).toList();
    }
    if (u['ownedMerch'] is List) {
      orders = (u['ownedMerch'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
  }

  void _loadFromJson(Map<String, dynamic> j) {
    deviceId = (j['deviceId'] as String?) ?? '';
    userId = j['userId'] as String?;
    userEmail = j['userEmail'] as String?;
    authToken = j['authToken'] as String?;
    lang = (j['lang'] as String?) ?? 'ru';
    final u = j['user'] as Map<String, dynamic>?;
    if (u != null) {
      userName = u['name'] as String?;
      userDistrict = (u['d'] as num?)?.toInt() ?? 0;
      userAvatar = (u['av'] as String?) ?? 'sprout';
    }
    drops = (j['drops'] as num?)?.toInt() ?? 0;
    trees = (j['trees'] as num?)?.toInt() ?? 0;
    shrubs = (j['shrubs'] as num?)?.toInt() ?? 0;
    hist = ((j['hist'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    ownedAvatars = ((j['owned'] as List?) ?? ['sprout', 'leaf', 'drop', 'sun', 'bug', 'tree'])
        .map((e) => e.toString())
        .toList();
    orders = ((j['orders'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    recRequests = ((j['rec'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    userOrgs = ((j['orgs'] as List?) ?? [])
        .map((e) => OrgModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    myOrgId = j['myOrg'] as String?;
    final jo = (j['joined'] as Map?) ?? {};
    joinedOrgs = jo.map((k, v) => MapEntry(
        k.toString(),
        Map<String, int>.from((v as Map).map((a, b) => MapEntry(a.toString(), (b as num).toInt())))));
    userEvents = ((j['events'] as List?) ?? [])
        .map((e) => EventModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    evJoined = ((j['evJoined'] as Map?) ?? {})
        .map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    evDone = ((j['evDone'] as Map?) ?? {})
        .map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    final v = (j['vol'] as Map?) ?? {};
    volOn = (v['on'] as bool?) ?? false;
    volSkills = ((v['sk'] as List?) ?? []).map((e) => e.toString()).toList();
    volAvail = (v['av'] as String?) ?? 'we';
    tasks = ((j['tasks'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    tasksDone = (j['tasksDone'] as num?)?.toInt() ?? 0;
    imageHashes = ((j['hashes'] as List?) ?? []).map((e) => e.toString()).toList();
    final pd = (j['photoDay'] as Map?) ?? {};
    photoDayDate = (pd['d'] as String?) ?? '';
    photoDayCount = (pd['n'] as num?)?.toInt() ?? 0;
    lastLogin = (j['lastLogin'] as String?) ?? '';
    final ss = (j['season'] as Map?) ?? {};
    seasonStats = ss.map((k, v) => MapEntry(
        k.toString(),
        Map<String, num>.from((v as Map).map((a, b) => MapEntry(a.toString(), b as num)))));
    final ch = (j['chats'] as Map?) ?? {};
    chats = ch.map((k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)));
    if (j['myReview'] is Map) {
      myReview = Map<String, dynamic>.from(j['myReview'] as Map);
    }
    final g = (j['game'] as Map?) ?? {};
    gameXp = (g['xp'] as num?)?.toInt() ?? 0;
    gameWater = (g['water'] as num?)?.toDouble() ?? 70;
    gameHealth = (g['health'] as num?)?.toDouble() ?? 90;
    gameTickMs = (g['tick'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch;
    gameCd = ((g['cd'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    final st = (j['streak'] as Map?) ?? {};
    streakN = (st['n'] as num?)?.toInt() ?? 0;
    streakBest = (st['best'] as num?)?.toInt() ?? 0;
    streakLast = (st['last'] as String?) ?? '';
    streakWilted = (st['wilted'] as bool?) ?? false;
  }

  Future<void> save({bool syncRemote = true}) async {
    final data = {
      'deviceId': deviceId,
      'userId': userId,
      'userEmail': userEmail,
      'authToken': authToken,
      'lang': lang,
      'user': userName == null ? null : {'name': userName, 'd': userDistrict, 'av': userAvatar},
      'drops': drops,
      'trees': trees,
      'shrubs': shrubs,
      'hist': hist,
      'owned': ownedAvatars,
      'orders': orders,
      'rec': recRequests,
      'orgs': userOrgs.map((o) => o.toJson()).toList(),
      'myOrg': myOrgId,
      'joined': joinedOrgs,
      'events': userEvents.map((e) => e.toJson()).toList(),
      'evJoined': evJoined,
      'evDone': evDone,
      'vol': {'on': volOn, 'sk': volSkills, 'av': volAvail},
      'tasks': tasks,
      'tasksDone': tasksDone,
      'hashes': imageHashes,
      'photoDay': {'d': photoDayDate, 'n': photoDayCount},
      'lastLogin': lastLogin,
      'season': seasonStats,
      'chats': chats,
      'myReview': myReview,
      'game': {
        'xp': gameXp,
        'water': gameWater,
        'health': gameHealth,
        'tick': gameTickMs,
        'cd': gameCd,
      },
      'streak': {
        'n': streakN,
        'best': streakBest,
        'last': streakLast,
        'wilted': streakWilted,
      },
    };
    await _prefs?.setString(_storageKey, jsonEncode(data));
    if (syncRemote && (isAuthenticated || (userName != null && deviceId.isNotEmpty))) {
      _syncDebounce?.cancel();
      _syncDebounce = Timer(const Duration(milliseconds: 700), () {
        ApiClient.syncUser({
          if (userId != null && userId!.isNotEmpty) 'userId': userId,
          'deviceId': deviceId,
          'name': userName,
          'district': userDistrict,
          'avatarId': userAvatar,
          'drops': drops,
          'treesCount': trees,
          'shrubsCount': shrubs,
          'streakDays': streakN,
          'streakBest': streakBest,
          'streakWilted': streakWilted,
          if (streakLast.isNotEmpty) 'lastWateredAt': '${streakLast}T12:00:00.000Z',
          'xp': gameXp,
          'waterLevel': gameWater,
          'healthLevel': gameHealth,
          'unlockedAvatars': ownedAvatars,
          'ownedMerch': orders,
          'lang': lang,
        });
      });
    }
  }

  void toast(String msg) {
    onToast?.call(msg);
  }

  void setLang(String l) {
    lang = l;
    save();
    notifyListeners();
  }

  void navigate(int index) {
    navIndex = index;
    notifyListeners();
  }

  void completeOnboarding(String name, int district, String av) {
    userName = name.trim().isEmpty ? 'Guest' : name.trim();
    userDistrict = district;
    userAvatar = av;
    lastLogin = '';
    dailyCheck();
    ensureTasks();
    ensureChats();
    save();
    notifyListeners();
  }

  void addDrops(int n, String histKey) {
    drops += n;
    hist.insert(0, {'t': DateTime.now().millisecondsSinceEpoch, 'n': n, 'k': histKey});
    if (hist.length > 200) hist = hist.sublist(0, 200);
    save();
    if (n > 0) toast('+$n 💧 ${t(histKey)}');
    notifyListeners();
  }

  bool spendDrops(int n, String histKey) {
    if (drops < n) {
      toast(t('g_nodrops'));
      return false;
    }
    drops -= n;
    hist.insert(0, {'t': DateTime.now().millisecondsSinceEpoch, 'n': -n, 'k': histKey});
    save();
    notifyListeners();
    return true;
  }

  void dailyCheck() {
    final td = todayStr();
    if (streakN > 0 && !streakWilted && streakLast.isNotEmpty && streakLast.compareTo(daysAgoStr(1)) < 0) {
      streakWilted = true;
    }
    if (lastLogin != td) {
      lastLogin = td;
      if (userName != null) addDrops(2, 'h_daily');
    }
    save();
  }

  void careDone() {
    if (streakWilted) return;
    final td = todayStr();
    if (streakLast == td) return;
    streakN += 1;
    streakBest = math.max(streakBest, streakN);
    streakLast = td;
    save();
    notifyListeners();
  }

  void tickGame() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final h = (now - gameTickMs) / 3600000.0;
    if (h > 0) {
      gameWater = (gameWater - h * 1.2).clamp(0.0, 100.0);
      if (gameWater < 20) {
        gameHealth = (gameHealth - h * 0.8).clamp(5.0, 100.0);
      } else if (gameWater > 40) {
        gameHealth = (gameHealth + h * 0.4).clamp(5.0, 100.0);
      }
      gameTickMs = now;
    }
  }

  static int stageOf(int xp) {
    const th = [0, 20, 60, 150, 300, 600];
    var s = 0;
    for (var i = 0; i < th.length; i++) {
      if (xp >= th[i]) s = i;
    }
    return s;
  }

  String? doGameAct(String act) {
    tickGame();
    final now = DateTime.now().millisecondsSinceEpoch;
    final left = (gameCd[act] ?? 0) - now;
    if (left > 0) return null;

    int cdHours = 3;
    int xpGain = 5;
    if (act == 'water') {
      gameWater = (gameWater + 35).clamp(0.0, 100.0);
      cdHours = 3;
      xpGain = 5;
    } else if (act == 'feed') {
      if (!spendDrops(5, 'h_feed')) return null;
      gameHealth = (gameHealth + 10).clamp(0.0, 100.0);
      cdHours = 24;
      xpGain = 15;
    } else if (act == 'loosen') {
      gameHealth = (gameHealth + 3).clamp(0.0, 100.0);
      cdHours = 12;
      xpGain = 8;
    } else if (act == 'pest') {
      gameHealth = (gameHealth + 5).clamp(0.0, 100.0);
      cdHours = 24;
      xpGain = 6;
    }
    gameXp += xpGain;
    gameCd[act] = now + cdHours * 3600000;
    careDone();
    save();
    notifyListeners();
    return t('g_did', [xpGain]);
  }

  void restoreStreak() {
    final cost = 10 + streakN * 2;
    if (!spendDrops(cost, 'h_streak')) return;
    streakWilted = false;
    streakLast = daysAgoStr(1);
    save();
    toast(t('streak_restored'));
    notifyListeners();
  }

  void resetStreak() {
    streakN = 0;
    streakLast = '';
    streakWilted = false;
    save();
    notifyListeners();
  }

  void shiftTime(int days) {
    if (streakLast.isNotEmpty) {
      final dt = DateTime.parse('${streakLast}T12:00:00').subtract(Duration(days: days));
      streakLast = dateStr(dt);
    }
    gameTickMs -= days * 86400000;
    gameCd = {};
    lastLogin = '';
    dailyCheck();
    save();
    notifyListeners();
  }

  // Image dedup
  bool isDupHash(String h) {
    if (imageHashes.contains(h)) return true;
    imageHashes.add(h);
    if (imageHashes.length > 300) {
      imageHashes = imageHashes.sublist(imageHashes.length - 300);
    }
    save();
    return false;
  }

  // Tasks & AI Assistant
  String botName() {
    final k = aiMode == 'insp' ? 'ai_insp' : (aiMode == 'bio' ? 'ai_bio' : 'ai_adv');
    final s = t(k);
    final idx = s.indexOf(' ');
    return idx > 0 ? s.substring(idx + 1) : s;
  }

  void setAiMode(String m) {
    aiMode = m;
    final log = aiLogs[m] ??= [];
    if (log.isEmpty) {
      log.add(AiChatMessage(who: 'bot', text: t('ai_hello', [botName()]), mode: aiMode));
    }
    notifyListeners();
  }

  void ensureTasks() {
    var guard = 0;
    while (tasks.where((x) => x['done'] != true).length < 3 && guard++ < 4) {
      if (!generateTask(notify: false)) break;
    }
  }

  bool generateTask({bool notify = true}) {
    final se = seasonOf();
    final pool = taskDefs.keys.where((k) {
      final active = tasks.any((x) => x['k'] == k && x['done'] != true);
      if (active) return false;
      if (k == 't_white' && se != 'winter' && se != 'autumn') return false;
      return true;
    }).toList();
    final pref = pool.where((k) => taskDefs[k]!.mode == aiMode).toList();
    final arr = pref.isNotEmpty ? pref : pool;
    if (arr.isEmpty) return false;
    final k = arr[math.Random().nextInt(arr.length)];
    tasks.add({
      'id': '${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(999)}',
      'k': k,
      'done': false,
    });
    final undone = tasks.where((x) => x['done'] != true).toList();
    final doneList = tasks.where((x) => x['done'] == true).toList();
    if (doneList.length > 6) doneList.removeRange(0, doneList.length - 6);
    tasks = [...undone, ...doneList];
    save();
    if (notify) notifyListeners();
    return true;
  }

  String _analyzeReply(ImageAnalysis a) {
    int p(double x) => (x * 100).round();
    final lines = [t('a_metrics', [p(a.veg), p(a.soil), p(a.hard), p(a.yellow)])];
    if (aiMode == 'insp') {
      final sc = (40 * math.min(1.0, a.veg / 0.25) +
              20 * (a.soil > 0.03 ? 1 : 0) +
              20 * (a.dark ? 0 : 1) +
              20 * (a.sharp ? 1 : 0))
          .round();
      if (a.dark) lines.add(t('a_dark'));
      if (!a.sharp) lines.add(t('a_blur'));
      if (a.veg < 0.05) lines.add(t('a_noveg'));
      lines.add(t('a_score', [sc]));
      lines.add(sc >= 70 ? t('a_insp_ok') : t('a_insp_bad'));
    } else if (aiMode == 'bio') {
      final tot = a.veg + a.yellow;
      if (tot < 0.05) {
        lines.add(t('a_bio_none'));
      } else {
        final yr = a.yellow / tot;
        lines.add(yr > 0.35 ? t('a_bio_yel', [p(yr)]) : t('a_bio_ok'));
      }
      final se = seasonOf();
      lines.add(t('a_bio_season', [t('se_$se'), t('bio_$se')]));
    } else {
      if (a.hard > 0.35) lines.add(t('a_adv_hard', [p(a.hard)]));
      if (a.soil > 0.12) lines.add(t('a_adv_soil', [p(a.soil)]));
      if (a.veg > 0.40) lines.add(t('a_adv_green'));
      lines.add(t('a_adv_next'));
    }
    return lines.join('\n');
  }

  Future<void> sendAiPhoto(Uint8List bytes) async {
    final modeAt = aiMode;
    final log = aiLogs[modeAt] ??= [];
    log.add(AiChatMessage(who: 'me', text: t('ai_q_photo'), mode: modeAt, imageBytes: bytes));
    aiTyping = true;
    notifyListeners();

    final res = await ImageAnalyzerService.analyzeBytesAsync(bytes, maxW: 512);
    if (res == null) {
      aiTyping = false;
      notifyListeners();
      return;
    }
    final a = res.analysis;
    var txt = _analyzeReply(a);
    if (isDupHash(res.ahash)) {
      txt += '\n${t('a_dup')}';
    } else {
      final td = todayStr();
      if (photoDayDate != td) {
        photoDayDate = td;
        photoDayCount = 0;
      }
      if (photoDayCount < 5) {
        photoDayCount++;
        addDrops(2, 'h_photo');
        txt += '\n${t('a_bonus', [2])}';
      }
    }
    await Future.delayed(const Duration(milliseconds: 350));
    aiTyping = false;
    log.add(AiChatMessage(who: 'bot', text: txt, mode: modeAt));
    save();
    notifyListeners();
  }

  void sendAiText(String q) {
    final trimmed = q.trim();
    if (trimmed.isEmpty) return;
    final modeAt = aiMode;
    final log = aiLogs[modeAt] ??= [];
    log.add(AiChatMessage(who: 'me', text: trimmed, mode: modeAt));
    aiTyping = true;
    notifyListeners();

    final s = trimmed.toLowerCase();
    final kb = [
      ('kb_water', RegExp(r'пол[иь]|вод|sug|suv|water|засух|qurg')),
      ('kb_pest', RegExp(r'вредит|тля|клещ|zararkun|shira|pest|aphid|mite')),
      ('kb_species', RegExp(r'дерев|пород|вид|daraxt|tur|species|tree|plant|посад|жар|42|issiq')),
      ('kb_winter', RegExp(r'зим|мороз|qish|winter|frost')),
      ('kb_points', RegExp(r'балл|капл|очк|tomchi|ball|point|drop')),
      ('kb_heat', RegExp(r'тепл|темпер|harorat|heat|temper')),
    ];
    String? hitKey;
    for (final item in kb) {
      if (item.$2.hasMatch(s)) {
        hitKey = item.$1;
        break;
      }
    }
    Timer(const Duration(milliseconds: 380), () {
      aiTyping = false;
      log.add(AiChatMessage(
        who: 'bot',
        text: hitKey != null ? '${t('pre_$modeAt')}${t(hitKey)}' : t('a_default'),
        mode: modeAt,
      ));
      notifyListeners();
    });
  }

  Future<void> completeTask(String taskId, Uint8List bytes) async {
    final idx = tasks.indexWhere((x) => x['id'] == taskId);
    if (idx < 0) return;
    final tk = tasks[idx];
    final taskKey = tk['k'] as String;

    final prevMode = aiMode;
    aiMode = 'insp';
    final inspLog = aiLogs['insp'] ??= [];
    inspLog.add(AiChatMessage(who: 'me', text: t(taskKey), mode: 'insp', imageBytes: bytes));
    aiTyping = true;
    notifyListeners();

    final res = await ImageAnalyzerService.analyzeBytesAsync(bytes, maxW: 512);
    if (res == null) {
      aiTyping = false;
      aiMode = prevMode;
      notifyListeners();
      return;
    }
    final a = res.analysis;
    int p(double x) => (x * 100).round();
    var msg = '${t('a_metrics', [p(a.veg), p(a.soil), p(a.hard), p(a.yellow)])}\n';

    if (isDupHash(res.ahash)) {
      msg += t('a_dup');
    } else if (a.checkTask(taskKey)) {
      tk['done'] = true;
      tasksDone++;
      final def = taskDefs[taskKey]!;
      if (def.countsAsTree) {
        trees++;
        seasonAdd('trees', 1);
        creditOrg(1);
      }
      addDrops(def.reward, 'h_task');
      msg += t('tk_ok', [def.reward]);
    } else {
      msg += t('tk_fail');
    }
    ensureTasks();
    save();
    await Future.delayed(const Duration(milliseconds: 350));
    aiTyping = false;
    inspLog.add(AiChatMessage(who: 'bot', text: msg, mode: 'insp'));
    aiMode = prevMode;
    notifyListeners();
  }

  // Planting report
  String? submitPlantingReport({
    required Uint8List bytes,
    required bool isTree,
    required int count,
    required String orgId,
  }) {
    final small = ImageAnalyzerService.decodeAndResize(bytes, 160);
    if (small == null) return t('rp_nofile');
    if (isDupHash(ImageAnalyzerService.ahash(small))) return t('a_dup');
    final a = ImageAnalyzerService.analyzeImage(small);
    if (a.veg + a.yellow < 0.05 || a.dark) {
      return t('rp_fail', [(a.veg * 100).round()]);
    }
    final n = count.clamp(1, 20);
    final pts = n * (isTree ? 50 : 20);
    if (isTree) {
      trees += n;
      seasonAdd('trees', n);
    } else {
      shrubs += n;
    }
    if (orgId.isNotEmpty) {
      joinedOrgs[orgId] ??= {'t': 0, 's': 0};
      joinedOrgs[orgId]!['t'] = (joinedOrgs[orgId]!['t'] ?? 0) + (isTree ? n : 0);
      joinedOrgs[orgId]!['s'] = (joinedOrgs[orgId]!['s'] ?? 0) + n * (isTree ? 10 : 4);
    }
    addDrops(pts, 'h_tree');
    save();
    notifyListeners();
    return 'OK:${t('rp_ok', [pts])}';
  }

  // Orgs & Territories
  List<OrgModel> allOrgs() {
    final base = _serverOrgs ?? demoOrgs;
    return [...base, ...userOrgs].map((o) {
      final j = joinedOrgs[o.id];
      return OrgModel(
        id: o.id,
        name: o.name,
        type: o.type,
        district: o.district,
        score: o.score + (j?['s'] ?? 0),
        members: o.members + (_serverOrgs == null && myOrgId == o.id ? 1 : 0),
        trees: o.trees + (j?['t'] ?? 0),
        polygon: o.polygon,
        area: o.area,
      );
    }).toList();
  }

  List<OrgModel> orgRank() {
    final list = allOrgs();
    list.sort((a, b) => b.score.compareTo(a.score));
    return list;
  }

  void creditOrg(int n, [String? orgId]) {
    final id = orgId ?? myOrgId;
    if (id == null || id.isEmpty) return;
    joinedOrgs[id] ??= {'t': 0, 's': 0};
    joinedOrgs[id]!['t'] = (joinedOrgs[id]!['t'] ?? 0) + n;
    joinedOrgs[id]!['s'] = (joinedOrgs[id]!['s'] ?? 0) + n * 10;
  }

  void toggleJoinOrg(String id) {
    myOrgId = (myOrgId == id) ? null : id;
    ensureChats();
    save();
    notifyListeners();
    ApiClient.joinTerritory(id, deviceId).then((res) {
      if (res != null && res['ok'] == true) {
        apiOnline = true;
        unawaited(bootstrapFromApi());
      }
    });
  }

  bool registerOrg(String name, String type, int district, bool bindMapArea) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    List<List<double>>? polyCoords;
    int? areaInt;
    if (bindMapArea && mapPolygon.length >= 3) {
      polyCoords = mapPolygon.map((p) => [p.latitude, p.longitude]).toList();
      areaInt = GeoApiService.polygonAreaMeters(mapPolygon).round();
    }
    final o = OrgModel(
      id: 'u${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      type: type,
      district: district,
      score: 0,
      members: 0,
      trees: 0,
      polygon: polyCoords,
      area: areaInt,
    );
    userOrgs.add(o);
    myOrgId = o.id;
    ensureChats();
    save();
    notifyListeners();
    return true;
  }

  // Volunteers
  List<EventModel> allEvents() {
    final base = _serverEvents ?? demoEvents;
    final list = [...base, ...userEvents];
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  void toggleEventJoin(String id) {
    if (evJoined.containsKey(id)) {
      evJoined.remove(id);
    } else {
      evJoined[id] = 1;
    }
    ensureChats();
    save();
    notifyListeners();
    ApiClient.joinEvent(id, deviceId).then((res) {
      if (res != null && res['ok'] == true) {
        apiOnline = true;
        unawaited(bootstrapFromApi());
      }
    });
  }

  void checkInEvent(String id, Uint8List bytes) {
    final e = allEvents().where((x) => x.id == id).firstOrNull;
    if (e == null) return;
    final small = ImageAnalyzerService.decodeAndResize(bytes, 160);
    if (small == null) return;
    final a = ImageAnalyzerService.analyzeImage(small);
    if (isDupHash(ImageAnalyzerService.ahash(small))) {
      toast(t('a_dup'));
      return;
    }
    if (a.dark || !a.sharp) {
      toast(a.dark ? t('a_dark') : t('a_blur'));
      return;
    }
    evDone[e.id] = DateTime.now().millisecondsSinceEpoch;
    seasonAdd('events', 1);
    addDrops(e.reward, 'h_vol');
    save();
    notifyListeners();
    ApiClient.joinEvent(id, deviceId, checkIn: true);
  }

  void createEvent(String name, String date, int district, int slots, int reward) {
    userEvents.add(EventModel(
      id: 'ue${DateTime.now().millisecondsSinceEpoch}',
      date: date,
      district: district,
      name: name.trim(),
      slots: slots.clamp(2, 500),
      taken: 0,
      reward: reward.clamp(5, 100),
    ));
    save();
    toast(t('v_created'));
    notifyListeners();
  }

  // Chats
  static const _fn = [
    ('Malika', true),
    ('Sardor', false),
    ('Gulnora', true),
    ('Rustam', false),
    ('Zarina', true),
    ('Ulug‘bek', false),
    ('Feruza', true),
    ('Bobur', false),
    ('Nodira', true),
    ('Javlon', false),
    ('Shoira', true),
    ('Islom', false),
    ('Munisa', true),
    ('Doniyor', false),
    ('Sitora', true),
    ('Akmal', false),
  ];
  static const _ln = [
    'Karimov',
    'Rahimov',
    'Yusupov',
    'Aliyev',
    'Nazarov',
    'Tursunov',
    'Sobirov',
    'Ergashev',
    'Hasanov',
    'Mirzayev',
    'Qodirov',
    'Usmonov',
  ];

  static double rnd(double seed) {
    final x = math.sin(seed * 999) * 10000;
    return x - x.floor();
  }

  static String genName(double seed) {
    final f = _fn[(rnd(seed + 0.3) * _fn.length).floor()];
    final l = _ln[(rnd(seed + 7.7) * _ln.length).floor()];
    return '${f.$1} $l${f.$2 ? 'a' : ''}';
  }

  void ensureChats() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!chats.containsKey('c_all')) {
      chats['c_all'] = {
        'id': 'c_all',
        'type': 'group',
        'tk': 'ch_all',
        'av': 'tree',
        'members': 1240,
        'unread': 3,
        'msgs': [
          {'f': 'Madina Yusupova', 'x': 'cs1', 't': now - 18000000},
          {'f': 'Aziz Karimov', 'x': 'cs2', 't': now - 16000000},
          {'f': 'Dilnoza Rahimova', 'x': 'cs3', 't': now - 11000000},
        ],
      };
    }
    if (myOrgId != null) {
      final o = allOrgs().where((z) => z.id == myOrgId).firstOrNull;
      final id = 'org_$myOrgId';
      if (o != null && !chats.containsKey(id)) {
        chats[id] = {
          'id': id,
          'type': 'group',
          'org': myOrgId,
          'av': 'sun',
          'members': o.members,
          'unread': 1,
          'msgs': [
            {'f': genName(o.id.length * 11.0), 'x': 'cs4', 't': now - 3600000},
          ],
        };
      }
    }
    for (final e in allEvents()) {
      final id = 'ev_${e.id}';
      if (evJoined.containsKey(e.id) && !chats.containsKey(id)) {
        chats[id] = {
          'id': id,
          'type': 'group',
          'ev': e.id,
          'av': 'drop',
          'members': e.taken + 1,
          'unread': 1,
          'msgs': [
            {'f': genName(e.id.length * 5.0 + 3), 'x': 'cs5', 't': now - 1800000},
          ],
        };
      }
    }
  }

  String chatTitle(Map<String, dynamic> c) {
    if (c['tk'] != null) return t(c['tk'].toString());
    if (c['org'] != null) {
      final o = allOrgs().where((z) => z.id == c['org']).firstOrNull;
      return t('ch_org', [o != null ? tTri(o.name) : '']);
    }
    if (c['ev'] != null) {
      final e = allEvents().where((z) => z.id == c['ev']).firstOrNull;
      return t('ch_ev', [e != null ? tTri(e.name) : '']);
    }
    return (c['title'] ?? '').toString();
  }

  void openChat(String id) {
    openChatId = id;
    if (chats[id] != null) chats[id]!['unread'] = 0;
    save();
    notifyListeners();
    unawaited(refreshChatMessages(id));
  }

  Future<void> refreshChatMessages(String roomId) async {
    final list = await ApiClient.fetchMessages(roomId);
    if (list == null || list.isEmpty || !chats.containsKey(roomId)) return;
    apiOnline = true;
    final existing = (chats[roomId]!['msgs'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final pendingMsgs = existing.where((m) => m['pending'] == true).toList();
    final mapped = list.map((m) => _mapServerChatMessage(m)).toList();
    final serverTexts = mapped.where((m) => m['me'] == 1).map((m) => m['txt']).toSet();
    for (final p in pendingMsgs) {
      if (!serverTexts.contains(p['txt'])) {
        mapped.add(p);
      }
    }
    chats[roomId]!['msgs'] = mapped;
    save(syncRemote: false);
    notifyListeners();
  }

  void openDM(String name, String av) {
    final clean = name.replaceAll(RegExp(r'[^\wА-яЁё‘]+'), '_');
    final id = 'dm_$clean';
    if (!chats.containsKey(id)) {
      chats[id] = {
        'id': id,
        'type': 'dm',
        'title': name,
        'av': av,
        'msgs': <Map<String, dynamic>>[],
        'unread': 0,
      };
    }
    openChatId = id;
    navIndex = 6; // Chat tab
    save();
    notifyListeners();
  }

  void sendChatMessage(String id, String text) {
    final v = text.trim();
    if (v.isEmpty || !chats.containsKey(id)) return;
    final c = chats[id]!;
    final msgs = (c['msgs'] as List).cast<Map<String, dynamic>>();
    final tempId = 'tmp_${DateTime.now().microsecondsSinceEpoch}';
    final optimistic = <String, dynamic>{
      'id': tempId,
      'me': 1,
      'av': userAvatar,
      'txt': v,
      't': DateTime.now().millisecondsSinceEpoch,
      'pending': true,
    };
    msgs.add(optimistic);
    if (msgs.length > 200) {
      c['msgs'] = msgs.sublist(msgs.length - 200);
    }
    save();
    notifyListeners();
    ApiClient.sendMessage(
      id,
      deviceId,
      userName ?? 'Guest',
      v,
      userId: userId,
      title: chatTitle(c),
    ).then((res) {
      if (res != null && res['ok'] == true) {
        apiOnline = true;
        final srv = res['message'];
        if (srv is Map) {
          final currentMsgs = (c['msgs'] as List).cast<Map<String, dynamic>>();
          final idx = currentMsgs.indexWhere((m) => m['id'] == tempId);
          final serverId = srv['id']?.toString();
          final created = DateTime.tryParse((srv['createdAt'] ?? '').toString())?.millisecondsSinceEpoch;
          if (idx >= 0) {
            currentMsgs[idx] = {
              ...currentMsgs[idx],
              if (serverId != null) 'id': serverId,
              if (created != null) 't': created,
              'pending': false,
            };
            save(syncRemote: false);
            notifyListeners();
          }
        }
      } else {
        optimistic['pending'] = false;
        _scheduleChatReply(id, v);
      }
    });
  }

  // Eco-Feed
  Future<void> loadFeedPosts() async {
    feedLoading = true;
    notifyListeners();
    final posts = await ApiClient.fetchPosts(userId: userId, deviceId: deviceId);
    feedLoading = false;
    if (posts != null) {
      apiOnline = true;
      feedPosts = posts;
    }
    notifyListeners();
  }

  Future<bool> publishFeedPost({
    Uint8List? imageBytes,
    required String caption,
    required int district,
  }) async {
    var dataUrl = '';
    if (imageBytes != null && imageBytes.isNotEmpty) {
      final decoded = img.decodeImage(imageBytes);
      if (decoded != null) {
        final resized = decoded.width > 800 ? img.copyResize(decoded, width: 800) : decoded;
        final jpgBytes = img.encodeJpg(resized, quality: 80);
        dataUrl = 'data:image/jpeg;base64,${base64Encode(jpgBytes)}';
      } else {
        dataUrl = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';
      }
    }

    final res = await ApiClient.createPost({
      if (userId != null && userId!.isNotEmpty) 'userId': userId,
      'deviceId': deviceId,
      'authorName': userName ?? 'Guest',
      'authorAvatar': userAvatar,
      'district': district,
      if (dataUrl.isNotEmpty) 'imageUrl': dataUrl,
      'caption': caption.trim(),
    });
    if (res != null && res['ok'] == true && res['post'] is Map) {
      final post = Map<String, dynamic>.from(res['post'] as Map);
      feedPosts.insert(0, post);
      toast(t('feed_published'));
      notifyListeners();
      return true;
    }
    toast(t('auth_err_net'));
    return false;
  }

  Future<void> toggleFeedLike(String postId) async {
    final idx = feedPosts.indexWhere((p) => p['id'] == postId);
    if (idx < 0) return;
    final p = feedPosts[idx];
    final wasLiked = p['likedByMe'] == true;
    final prevCount = (p['likesCount'] as num?)?.toInt() ?? 0;

    p['likedByMe'] = !wasLiked;
    p['likesCount'] = wasLiked ? math.max(0, prevCount - 1) : prevCount + 1;
    notifyListeners();

    final res = await ApiClient.togglePostLike(postId, userId: userId, deviceId: deviceId);
    if (res != null && res['ok'] == true) {
      p['likedByMe'] = res['liked'] == true;
      p['likesCount'] = (res['likesCount'] as num?)?.toInt() ?? p['likesCount'];
      notifyListeners();
    }
  }

  Future<void> repostFeedPost(String postId) async {
    final idx = feedPosts.indexWhere((p) => p['id'] == postId);
    if (idx >= 0) {
      final p = feedPosts[idx];
      p['repostsCount'] = ((p['repostsCount'] as num?)?.toInt() ?? 0) + 1;
      notifyListeners();
    }
    final res = await ApiClient.repostPost(postId);
    if (res != null && res['ok'] == true && idx >= 0) {
      feedPosts[idx]['repostsCount'] =
          (res['repostsCount'] as num?)?.toInt() ?? feedPosts[idx]['repostsCount'];
      notifyListeners();
    }
  }

  Future<bool> addFeedComment(String postId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return false;
    final idx = feedPosts.indexWhere((p) => p['id'] == postId);
    if (idx < 0) return false;

    final res = await ApiClient.addPostComment(
      postId,
      userId: userId,
      deviceId: deviceId,
      authorName: userName ?? 'Guest',
      authorAvatar: userAvatar,
      text: clean,
    );
    if (res != null && res['ok'] == true && res['comment'] is Map) {
      final list = List<Map<String, dynamic>>.from(
        ((feedPosts[idx]['comments'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      list.add(Map<String, dynamic>.from(res['comment'] as Map));
      feedPosts[idx]['comments'] = list;
      notifyListeners();
      return true;
    }
    toast(t('auth_err_net'));
    return false;
  }

  void _scheduleChatReply(String id, String q) {
    final s = q.toLowerCase();
    final k = RegExp(r'привет|здрав|salom|assalom|\bhi\b|hello|hey').hasMatch(s)
        ? 'cr_hi'
        : RegExp(r'посад|дерев|ekish|daraxt|plant|tree').hasMatch(s)
            ? 'cr_plant'
            : RegExp(r'помо|yordam|help').hasMatch(s)
                ? 'cr_help'
                : s.contains('?')
                    ? 'cr_q'
                    : ['cr_d1', 'cr_d2', 'cr_d3'][math.Random().nextInt(3)];
    chatTyping[id] = true;
    notifyListeners();
    Timer(Duration(milliseconds: 1000 + math.Random().nextInt(1200)), () {
      chatTyping[id] = false;
      final c = chats[id];
      if (c == null) return;
      final f = c['type'] == 'dm' ? c['title'].toString() : genName(math.Random().nextInt(999).toDouble());
      final msgs = (c['msgs'] as List).cast<Map<String, dynamic>>();
      msgs.add({'f': f, 'x': k, 't': DateTime.now().millisecondsSinceEpoch});
      if (!(navIndex == 6 && openChatId == id)) {
        c['unread'] = ((c['unread'] as num?)?.toInt() ?? 0) + 1;
        toast('💬 $f');
      }
      save();
      notifyListeners();
    });
  }

  // Shop & Avatars
  String _genCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final r = math.Random();
    return 'UH-${List.generate(4, (_) => chars[r.nextInt(chars.length)]).join()}';
  }

  bool isMerchVariantOwned(String itemId, String hex) =>
      orders.any((o) => o['id'] == itemId && o['v'] == hex);

  String? redeemMerch(MerchItem p, {MerchVariant? variant}) {
    if (!spendDrops(p.price, 'h_shop')) return null;
    final c = _genCode();
    final orderName = variant != null
        ? [
            '${p.name[0]} (${variant.colorName[0]})',
            '${p.name[1]} (${variant.colorName[1]})',
            '${p.name[2]} (${variant.colorName[2]})',
          ]
        : p.name;
    orders.insert(0, {
      'c': c,
      'id': p.id,
      'n': orderName,
      'e': p.emoji,
      if (variant != null) 'v': variant.hex,
      't': DateTime.now().millisecondsSinceEpoch,
    });
    save();
    notifyListeners();
    return c;
  }

  String createRecycleRequest(RecycleKind rk, double kg, int pointIdx) {
    final c = _genCode();
    recRequests.insert(0, {
      'c': c,
      'id': rk.id,
      'kg': kg,
      'p': pointIdx,
      'ok': false,
      't': DateTime.now().millisecondsSinceEpoch,
    });
    save();
    notifyListeners();
    return c;
  }

  void confirmRecycle(int idx) {
    if (idx < 0 || idx >= recRequests.length) return;
    final r = recRequests[idx];
    final rk = recycleKinds.firstWhere((x) => x.id == r['id']);
    r['ok'] = true;
    final kg = (r['kg'] as num).toDouble();
    seasonAdd('kg', kg);
    addDrops((kg * rk.rate).round(), 'h_rec');
    save();
    notifyListeners();
  }

  bool isQuestDone(AvatarDef a) {
    switch (a.season) {
      case 'winter':
        return seasonStat('kg') >= 3;
      case 'spring':
        return seasonStat('trees') >= 3;
      case 'summer':
        return streakN >= 7;
      case 'autumn':
        return seasonStat('events') >= 2;
      default:
        return false;
    }
  }

  void selectAvatar(String id) {
    userAvatar = id;
    save();
    notifyListeners();
  }

  void buyAvatar(AvatarDef a) {
    if (!spendDrops(a.price, 'h_av')) return;
    if (!ownedAvatars.contains(a.id)) ownedAvatars.add(a.id);
    userAvatar = a.id;
    save();
    toast(t('av_bought'));
    notifyListeners();
  }

  void claimQuestAvatar(AvatarDef a) {
    if (!ownedAvatars.contains(a.id)) ownedAvatars.add(a.id);
    userAvatar = a.id;
    save();
    toast(t('av_bought'));
    notifyListeners();
  }

  // Auth & Profile
  Future<String?> registerAccount({
    required String name,
    required String email,
    required String password,
    required int district,
  }) async {
    final res = await ApiClient.register({
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'district': district,
      'avatarId': userAvatar,
      'deviceId': deviceId,
      'drops': drops,
      'treesCount': trees,
      'shrubsCount': shrubs,
      'streakDays': streakN,
      'streakBest': streakBest,
      'xp': gameXp,
      'unlockedAvatars': ownedAvatars,
      'ownedMerch': orders,
      'lang': lang,
    });
    if (!res.ok || res.data == null) {
      if (res.statusCode == 409) return t('auth_err_exists');
      if (res.statusCode == 0) return t('auth_err_net');
      return res.error ?? t('auth_err_net');
    }
    authToken = res.data!['token']?.toString();
    final u = res.data!['user'];
    if (u is Map) {
      _applyServerUser(Map<String, dynamic>.from(u));
    }
    dailyCheck();
    ensureTasks();
    ensureChats();
    await save(syncRemote: false);
    toast(t('auth_created'));
    notifyListeners();
    unawaited(bootstrapFromApi());
    return null;
  }

  Future<String?> loginAccount({
    required String email,
    required String password,
  }) async {
    final res = await ApiClient.login(email.trim().toLowerCase(), password);
    if (!res.ok || res.data == null) {
      if (res.statusCode == 401) return t('auth_err_creds');
      if (res.statusCode == 0) return t('auth_err_net');
      return res.error ?? t('auth_err_creds');
    }
    authToken = res.data!['token']?.toString();
    final u = res.data!['user'];
    if (u is Map) {
      _applyServerUser(Map<String, dynamic>.from(u));
    }
    dailyCheck();
    ensureTasks();
    ensureChats();
    await save(syncRemote: false);
    toast(t('auth_welcome_back', [userName ?? '']));
    notifyListeners();
    unawaited(bootstrapFromApi());
    return null;
  }

  Future<void> logoutAccount() async {
    _syncDebounce?.cancel();
    userId = null;
    userEmail = null;
    authToken = null;
    userName = 'Guest';
    userDistrict = 0;
    userAvatar = 'sprout';
    drops = 0;
    trees = 0;
    shrubs = 0;
    hist = [];
    ownedAvatars = ['sprout', 'leaf', 'drop', 'sun', 'bug', 'tree'];
    orders = [];
    tasks = [];
    tasksDone = 0;
    gameXp = 0;
    gameWater = 70;
    gameHealth = 90;
    streakN = 0;
    streakBest = 0;
    streakLast = '';
    streakWilted = false;
    deviceId = 'dev_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(99999)}';
    ensureTasks();
    ensureChats();
    await save(syncRemote: false);
    toast(t('auth_logged_out'));
    notifyListeners();
  }

  // Profile & Reviews
  void saveProfile(String name, int district) {
    if (name.trim().isNotEmpty) userName = name.trim();
    userDistrict = district;
    save();
    toast(t('saved'));
    notifyListeners();
  }

  void saveReview(int stars, String text) {
    final clean = text.trim().substring(0, math.min(600, text.trim().length));
    myReview = {
      's': stars,
      'x': clean,
      't': DateTime.now().millisecondsSinceEpoch,
    };
    save();
    toast(t('rv_ok'));
    notifyListeners();
    ApiClient.submitReview(deviceId, userName ?? 'Guest', stars, clean);
  }

  void syncCurrentPlotToServer() {
    if (mapPolygon.length < 3) return;
    final c = GeoApiService.centroid(mapPolygon);
    final coords = mapPolygon.map((p) => [p.longitude, p.latitude]).toList();
    coords.add(coords.first);
    ApiClient.savePlot({
      'deviceId': deviceId,
      'district': userDistrict,
      'lat': c.latitude,
      'lng': c.longitude,
      'polygonGeoJson': {'type': 'Polygon', 'coordinates': [coords]},
      'areaSqm': GeoApiService.polygonAreaMeters(mapPolygon),
      'ndviValue': greenPct,
      'temperatureC': currentTempC,
      'stage': stageOf(gameXp),
      'health': gameHealth,
    });
  }

  Future<void> resetAll() async {
    await _prefs?.remove(_storageKey);
    userId = null;
    userEmail = null;
    authToken = null;
    userName = null;
    drops = 0;
    trees = 0;
    shrubs = 0;
    hist = [];
    ownedAvatars = ['sprout', 'leaf', 'drop', 'sun', 'bug', 'tree'];
    orders = [];
    recRequests = [];
    userOrgs = [];
    myOrgId = null;
    joinedOrgs = {};
    userEvents = [];
    evJoined = {};
    evDone = {};
    volOn = false;
    volSkills = [];
    volAvail = 'we';
    tasks = [];
    tasksDone = 0;
    imageHashes = [];
    photoDayDate = '';
    photoDayCount = 0;
    lastLogin = '';
    seasonStats = {};
    chats = {};
    myReview = null;
    gameXp = 0;
    gameWater = 70;
    gameHealth = 90;
    gameTickMs = DateTime.now().millisecondsSinceEpoch;
    gameCd = {};
    streakN = 0;
    streakBest = 0;
    streakLast = '';
    streakWilted = false;
    openChatId = null;
    aiLogs['insp'] = [];
    aiLogs['bio'] = [];
    aiLogs['adv'] = [];
    aiLogs[aiMode] = [AiChatMessage(who: 'bot', text: t('ai_hello', [botName()]), mode: aiMode)];
    ensureChats();
    notifyListeners();
  }

  // Budget & Map actions
  List<({String key, int cost})> computeBudget() {
    final tr = planTrees.clamp(0, 5000);
    final sh = planShrubs.clamp(0, 10000);
    final tp = math.max(0, treePrice);
    final sp = math.max(0, shrubPrice);
    final arr = [
      (key: 'c_pl', cost: tr * tp + sh * sp),
      (key: 'c_lab', cost: tr * 35000 + sh * 15000),
      (key: 'c_soil', cost: tr * 20000 + sh * 8000),
      (key: 'c_del', cost: 500000),
      (key: 'c_irr', cost: includeIrrigation ? tr * 55000 + sh * 12000 + 1000000 : 0),
      (key: 'c_care', cost: includeCare ? tr * 40000 + sh * 15000 : 0),
    ];
    final sub = arr.fold<int>(0, (a, b) => a + b.cost);
    arr.add((key: 'c_res', cost: (sub * 0.1).round()));
    return arr;
  }

  int computeBudgetTotal() {
    final rows = computeBudget();
    return rows.fold<int>(0, (a, b) => a + b.cost);
  }

  void setScenario(String sc) {
    scenario = sc;
    final k = sc == 'econom' ? 0.7 : (sc == 'max' ? 1.4 : 1.0);
    planTrees = (45 * k).round();
    planShrubs = (70 * k).round();
    notifyListeners();
  }

  int generatePlantingPlan() {
    if (mapPolygon.length < 3) return 0;
    mapPlantingPoints = [];
    final max = math.min(planTrees + planShrubs, 400);
    final bb = GeoApiService.bbox(mapPolygon);
    final grid = math.sqrt(max * 2).ceil();
    var placed = 0;
    for (var i = 0; i < grid && placed < max; i++) {
      for (var j = 0; j < grid && placed < max; j++) {
        final lon = bb.minLon + (i + 0.5) * (bb.maxLon - bb.minLon) / grid;
        final lat = bb.minLat + (j + 0.5) * (bb.maxLat - bb.minLat) / grid;
        if (GeoApiService.pointInPolygon(lat, lon, mapPolygon)) {
          mapPlantingPoints.add((point: LatLng(lat, lon), isTree: placed < planTrees));
          placed++;
        }
      }
    }
    notifyListeners();
    return placed;
  }

  Future<void> setPhoto3D(Uint8List bytes) async {
    photo3dBytes = bytes;
    photo3dImage = ImageAnalyzerService.decodeAndResize(bytes, 480);
    photo3dOverrides = {};
    mode3d = 'photo';
    notifyListeners();
    final gps = ImageAnalyzerService.exifGPS(bytes);
    if (gps != null) {
      await ensureSite3D(lat: gps.lat, lon: gps.lon, src: 'exif', force: true);
    } else {
      await ensureSite3D();
    }
  }

  Future<void> ensureSite3D({double? lat, double? lon, String? src, bool force = false}) async {
    if (site3d != null && !force && lat == null) return;
    site3dLoading = true;
    site3dStatus = t('geo_ask');
    notifyListeners();

    double useLat = lat ?? 41.3111;
    double useLon = lon ?? 69.2797;
    String useSrc = src ?? 'def';
    String? defKey;

    if (lat == null || lon == null) {
      final gps = await GeoApiService.tryDeviceGps();
      if (gps != null) {
        useLat = gps.lat;
        useLon = gps.lon;
        useSrc = 'gps';
      } else if (mapPolygon.length >= 3) {
        final c = GeoApiService.centroid(mapPolygon);
        useLat = c.latitude;
        useLon = c.longitude;
        useSrc = 'def';
        defKey = 'geo_def_area';
      } else {
        useLat = 41.3111;
        useLon = 69.2797;
        useSrc = 'def';
        defKey = 'geo_def_tk';
      }
    }

    site3dStatus = t('geo_load');
    notifyListeners();
    try {
      site3d = await GeoApiService.loadSite(useLat, useLon, useSrc, defKey, lang);
    } catch (_) {}
    site3dLoading = false;
    site3dStatus = null;
    notifyListeners();
  }
}
