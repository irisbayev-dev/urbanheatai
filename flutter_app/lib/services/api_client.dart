import 'dart:convert';
import 'package:http/http.dart' as http;

/// Configurable Backend API URL.
/// Defaults to Android Emulator host (`http://10.0.2.2:3000`);
/// override at build time with `--dart-define=API_BASE_URL=https://your-app.vercel.app`.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000',
);

class AuthResult {
  final bool ok;
  final int statusCode;
  final Map<String, dynamic>? data;
  final String? error;
  const AuthResult({required this.ok, required this.statusCode, this.data, this.error});
}

class ApiClient {
  static const Duration _timeout = Duration(seconds: 5);
  static const Duration _authTimeout = Duration(seconds: 12);

  static Uri _uri(String path, [Map<String, String>? query]) {
    final base = apiBaseUrl.endsWith('/') ? apiBaseUrl.substring(0, apiBaseUrl.length - 1) : apiBaseUrl;
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  static Future<AuthResult> register(Map<String, dynamic> payload) async {
    try {
      final res = await http
          .post(
            _uri('/api/auth/register'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_authTimeout);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 200 && res.statusCode < 300 && body['ok'] == true) {
        return AuthResult(ok: true, statusCode: res.statusCode, data: body);
      }
      return AuthResult(ok: false, statusCode: res.statusCode, error: body['error']?.toString());
    } catch (_) {
      return const AuthResult(ok: false, statusCode: 0, error: 'network');
    }
  }

  static Future<AuthResult> login(String email, String password) async {
    try {
      final res = await http
          .post(
            _uri('/api/auth/login'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(_authTimeout);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 200 && res.statusCode < 300 && body['ok'] == true) {
        return AuthResult(ok: true, statusCode: res.statusCode, data: body);
      }
      return AuthResult(ok: false, statusCode: res.statusCode, error: body['error']?.toString());
    } catch (_) {
      return const AuthResult(ok: false, statusCode: 0, error: 'network');
    }
  }

  static Future<Map<String, dynamic>?> bootstrap(String deviceId, {String? userId}) async {
    try {
      final query = <String, String>{
        'deviceId': deviceId,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      };
      final res = await http.get(_uri('/api/bootstrap', query)).timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> syncUser(Map<String, dynamic> payload) async {
    try {
      final res = await http
          .post(
            _uri('/api/user/sync'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> savePlot(Map<String, dynamic> payload) async {
    try {
      final res = await http
          .post(
            _uri('/api/plots'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> joinTerritory(String territoryId, String deviceId) async {
    try {
      final res = await http
          .post(
            _uri('/api/territories/${Uri.encodeComponent(territoryId)}/join'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceId': deviceId}),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> joinEvent(
    String eventId,
    String deviceId, {
    bool checkIn = false,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/api/events/${Uri.encodeComponent(eventId)}/join'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'deviceId': deviceId, if (checkIn) 'checkIn': true}),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<List<Map<String, dynamic>>?> fetchMessages(String roomId) async {
    try {
      final res = await http
          .get(_uri('/api/chats/${Uri.encodeComponent(roomId)}/messages'))
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        final list = j['messages'] as List?;
        if (list != null) {
          return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> sendMessage(
    String roomId,
    String deviceId,
    String senderName,
    String text, {
    String? userId,
    String? title,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/api/chats/${Uri.encodeComponent(roomId)}/messages'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              if (userId != null && userId.isNotEmpty) 'userId': userId,
              'deviceId': deviceId,
              'senderName': senderName,
              'text': text,
              if (title != null) 'title': title,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<List<Map<String, dynamic>>?> fetchPosts({String? userId, String? deviceId}) async {
    try {
      final query = <String, String>{
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
      };
      final res = await http.get(_uri('/api/posts', query.isEmpty ? null : query)).timeout(_authTimeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        final list = j['posts'] as List?;
        if (list != null) {
          return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> createPost(Map<String, dynamic> payload) async {
    try {
      final res = await http
          .post(
            _uri('/api/posts'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 18));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> togglePostLike(String postId, {String? userId, String? deviceId}) async {
    try {
      final res = await http
          .post(
            _uri('/api/posts/${Uri.encodeComponent(postId)}/like'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              if (userId != null && userId.isNotEmpty) 'userId': userId,
              if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> repostPost(String postId) async {
    try {
      final res = await http
          .post(
            _uri('/api/posts/${Uri.encodeComponent(postId)}/like'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'action': 'repost'}),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> addPostComment(
    String postId, {
    String? userId,
    String? deviceId,
    required String authorName,
    String? authorAvatar,
    required String text,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/api/posts/${Uri.encodeComponent(postId)}/comments'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              if (userId != null && userId.isNotEmpty) 'userId': userId,
              if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
              'authorName': authorName,
              if (authorAvatar != null && authorAvatar.isNotEmpty) 'authorAvatar': authorAvatar,
              'text': text,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> submitReview(String deviceId, String userName, int rating, String text) async {
    try {
      final res = await http
          .post(
            _uri('/api/reviews'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceId': deviceId,
              'userName': userName,
              'rating': rating,
              'text': text,
            }),
          )
          .timeout(_timeout);
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
