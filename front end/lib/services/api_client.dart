import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/models.dart';

/// Lightweight client for the ASP.NET Core MediaHub API (`backend/`).
class ApiClient {
  ApiClient({String? baseUrl}) : baseUrl = _normalizeBaseUrl(baseUrl);

  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _defaultBaseUrl = 'http://127.0.0.1:5000';

  static String _normalizeBaseUrl(String? baseUrl) {
    final configured = (baseUrl ?? _configuredBaseUrl).trim();
    return (configured.isEmpty ? _defaultBaseUrl : configured)
        .replaceFirst(RegExp(r'/+$'), '');
  }

  final String baseUrl;
  String? token;

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty)
          'Authorization': 'Bearer $token',
      };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<({Person? user, String? token, String? error})> login(
    String email,
    String password, {
    bool rememberMe = false,
  }) async {
    try {
      final res = await http.post(
        _uri('/api/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email,
          'password': password,
          'rememberMe': rememberMe,
        }),
      );
      final body = _decodeMap(res.body);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return (
          user: null,
          token: null,
          error: body['message']?.toString() ?? 'Invalid email or password.',
        );
      }
      final t = body['token']?.toString();
      token = t;
      return (
        user: _personFromJson(body['user'] as Map<String, dynamic>),
        token: t,
        error: null,
      );
    } catch (_) {
      return (
        user: null,
        token: null,
        error: 'Cannot connect to the backend server at $baseUrl.',
      );
    }
  }

  Future<({Person? user, String? token, String? error})> register(
    String fullName,
    String email,
    String password,
  ) async {
    try {
      final res = await http.post(
        _uri('/api/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'fullName': fullName,
          'email': email,
          'password': password,
        }),
      );
      final body = _decodeMap(res.body);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return (
          user: null,
          token: null,
          error: body['message']?.toString() ?? 'Could not create account.',
        );
      }
      final t = body['token']?.toString();
      token = t;
      return (
        user: _personFromJson(body['user'] as Map<String, dynamic>),
        token: t,
        error: null,
      );
    } catch (_) {
      return (
        user: null,
        token: null,
        error: 'Cannot connect to the backend server at $baseUrl.',
      );
    }
  }

  Future<({Person? user, String? token, String? error})> guestLogin() async {
    try {
      final res = await http.post(_uri('/api/auth/guest'), headers: _headers());
      final body = _decodeMap(res.body);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return (
          user: null,
          token: null,
          error: body['message']?.toString() ?? 'Guest access unavailable.',
        );
      }
      final t = body['token']?.toString();
      token = t;
      return (
        user: _personFromJson(body['user'] as Map<String, dynamic>),
        token: t,
        error: null,
      );
    } catch (_) {
      return (
        user: null,
        token: null,
        error: 'Cannot connect to the backend server at $baseUrl.',
      );
    }
  }

  Future<String?> forgotPassword(String email) async {
    try {
      final res = await http.post(
        _uri('/api/auth/forgot-password'),
        headers: _headers(),
        body: jsonEncode({'email': email}),
      );
      final body = _decodeMap(res.body);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return body['message']?.toString() ?? 'Could not send reset email.';
      }
      return null;
    } catch (_) {
      return 'Cannot connect to the backend server at $baseUrl.';
    }
  }

  Future<List<Person>?> fetchUsers() async {
    try {
      final res = await http.get(_uri('/api/auth/users'), headers: _headers());
      if (res.statusCode != 200) return null;
      final list = jsonDecode(res.body) as List<dynamic>;
      return [
        for (final item in list)
          _personFromJson(item as Map<String, dynamic>),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<List<Task>?> fetchTasks() async {
    try {
      final res = await http.get(_uri('/api/tasks'), headers: _headers());
      if (res.statusCode != 200) return null;
      return _decodeTasks(res.body);
    } catch (_) {
      return null;
    }
  }

  Future<({List<Task>? tasks, String? error})> createTask(
    Map<String, dynamic> payload,
  ) async {
    return _postTaskAction('/api/tasks', payload);
  }

  Future<({List<Task>? tasks, String? error})> publishSubtask(String id) =>
      _postTaskAction('/api/tasks/$id/publish');

  Future<({List<Task>? tasks, String? error})> claimTask(String id) =>
      _postTaskAction('/api/tasks/$id/claim');

  Future<({List<Task>? tasks, String? error})> releaseTask(String id) =>
      _postTaskAction('/api/tasks/$id/release');

  Future<({List<Task>? tasks, String? error})> submitTask(String id) =>
      _postTaskAction('/api/tasks/$id/submit');

  Future<({List<Task>? tasks, String? error})> leaderDecide(
    String id,
    bool approve,
    String note,
  ) =>
      _postTaskAction(
        '/api/tasks/$id/leader-decide',
        {'approve': approve, 'note': note},
      );

  Future<({List<Task>? tasks, String? error})> finalDecide(
    String id,
    bool approve,
    String note,
  ) =>
      _postTaskAction(
        '/api/tasks/$id/final-decide',
        {'approve': approve, 'note': note},
      );

  Future<({List<Task>? tasks, String? error})> _postTaskAction(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final res = await http.post(
        _uri(path),
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final err = _decodeMap(res.body);
        return (
          tasks: null,
          error: err['message']?.toString() ?? 'Request failed (${res.statusCode}).',
        );
      }
      return (tasks: _decodeTasks(res.body), error: null);
    } catch (_) {
      return (
        tasks: null,
        error: 'Cannot connect to the backend server at $baseUrl.',
      );
    }
  }

  Map<String, dynamic> _decodeMap(String raw) {
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  Person _personFromJson(Map<String, dynamic> j) => Person(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        role: j['role']?.toString() ?? 'guest',
        team: j['team']?.toString() ?? 'none',
        title: j['title']?.toString() ?? '',
        color: j['color']?.toString() ?? '#ff7043',
        initials: j['initials']?.toString() ?? '',
      );

  List<Task> _decodeTasks(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in list) _taskFromJson(item as Map<String, dynamic>),
    ];
  }

  Task _taskFromJson(Map<String, dynamic> j) {
    final rawSubs = (j['subtasks'] as List<dynamic>?) ?? const [];
    final subs = [
      for (final s in rawSubs)
        Subtask(
          id: (s as Map<String, dynamic>)['id']?.toString() ?? '',
          title: s['title']?.toString() ?? '',
          desc: s['desc']?.toString() ?? '',
          team: s['team']?.toString() ?? '',
          leaderId: s['leaderId']?.toString() ?? '',
          due: s['due']?.toString() ?? '',
          deadline: s['deadline']?.toString() ?? 'No deadline',
          priority: s['priority']?.toString() ?? 'medium',
          assignee: s['assignee']?.toString() ?? '',
          status: s['status']?.toString() ?? 'progress',
        ),
    ];
    final rawTeams = (j['teams'] as List<dynamic>?) ?? const [];
    return Task(
      id: j['id']?.toString() ?? '',
      type: j['type']?.toString() ?? 'normal',
      team: j['team']?.toString() ?? 'design',
      title: j['title']?.toString() ?? '',
      desc: j['desc']?.toString() ?? '',
      assignee: j['assignee'] as String?,
      status: j['status']?.toString() ?? 'progress',
      priority: j['priority']?.toString() ?? 'medium',
      deadline: j['deadline']?.toString() ?? 'No deadline',
      due: j['due']?.toString() ?? '',
      image: j['image'] as String?,
      teams: [for (final t in rawTeams) t.toString()],
      leaderId: j['leaderId']?.toString() ?? '',
      memberId: j['memberId']?.toString() ?? '',
      leaderStatus: j['leaderStatus']?.toString() ?? 'none',
      finalStatus: j['finalStatus']?.toString() ?? 'none',
      versions: (j['versions'] as num?)?.toInt() ?? 1,
      submitted: j['submitted']?.toString() ?? '',
      leaderNote: j['leaderNote']?.toString() ?? '',
      memberNote: j['memberNote']?.toString() ?? '',
      finalNote: j['finalNote']?.toString() ?? '',
      parentId: j['parentId']?.toString() ?? '',
      treePos: (j['treePos'] as num?)?.toInt() ?? 0,
      subtasks: subs,
      attachments: const [],
      comments: const [],
    );
  }
}
