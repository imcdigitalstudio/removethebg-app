import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// The same server as removethebg.com. The app uses the same credit codes as the website.
const apiBase = String.fromEnvironment('API', defaultValue: 'https://removethebg.com/api');

class CodeInfo {
  CodeInfo({required this.code, required this.total, required this.left, required this.expires, required this.expired, required this.pack});
  final String code;
  final int total;
  final int left;
  final DateTime expires;
  final bool expired;
  final String pack;

  /// Bought in the app: the server sets these 100 years ahead.
  bool get neverExpires => expires.isAfter(DateTime.now().add(const Duration(days: 365 * 50)));

  factory CodeInfo.fromJson(Map<String, dynamic> j) => CodeInfo(
        code: j['code'] as String,
        total: (j['total'] as num?)?.toInt() ?? 0,
        left: (j['left'] as num?)?.toInt() ?? 0,
        expires: DateTime.fromMillisecondsSinceEpoch((j['expires'] as num?)?.toInt() ?? 0),
        expired: j['expired'] == true,
        pack: (j['pack'] ?? '') as String,
      );
  Map<String, dynamic> toJson() => {'code': code, 'total': total, 'left': left, 'expires': expires.millisecondsSinceEpoch, 'expired': expired, 'pack': pack};
}

class ApiError implements Exception {
  ApiError(this.message, {this.status = 0, this.code = ''});
  final String message;
  final int status;
  final String code;
  @override
  String toString() => message;
}

class Api {
  Api({http.Client? client, this.base = apiBase}) : _c = client ?? http.Client();
  final http.Client _c;
  final String base;

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body, {Duration timeout = const Duration(seconds: 20)}) async {
    final http.Response r;
    try {
      r = await _c.post(Uri.parse('$base/$path'), headers: {'content-type': 'application/json'}, body: jsonEncode(body)).timeout(timeout);
    } catch (_) {
      throw ApiError('No internet connection. Please check it and try again.');
    }
    Map<String, dynamic> j;
    try {
      j = jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {
      j = {};
    }
    if (r.statusCode != 200 || j['ok'] == false) {
      throw ApiError((j['error'] as String?) ?? 'Something went wrong. Please try again.', status: r.statusCode, code: (j['code'] as String?) ?? '');
    }
    return j;
  }

  Future<List<CodeInfo>> balance(List<String> codes) async {
    if (codes.isEmpty) return [];
    final j = await _post('balance', {'codes': codes});
    return [for (final c in (j['codes'] as List? ?? [])) CodeInfo.fromJson(c as Map<String, dynamic>)];
  }

  /// Is a free trial still possible on this iPhone?
  Future<bool> freeAvailable(String device, String dc) async {
    final j = await _post('free-ios', {'device': device, 'dc': dc, 'check': true});
    return j['available'] == true;
  }

  Future<CodeInfo> freeClaim(String device, String dc) async => CodeInfo.fromJson(await _post('free-ios', {'device': device, 'dc': dc}));

  /// Sends Apple's signed purchase; the server checks it with Apple's certificates and gives a credit code.
  Future<CodeInfo> appleClaim(String jws) async => CodeInfo.fromJson(await _post('apple-claim', {'jws': jws}));

  /// Removes the background on the server (1 credit). Returns the cutout PNG and the credits left on the code.
  Future<(Uint8List, int?)> cutout(String code, String dataUrl) async {
    final http.Response r;
    try {
      r = await _c
          .post(Uri.parse('$base/cutout'), headers: {'content-type': 'application/json'}, body: jsonEncode({'code': code, 'image': dataUrl}))
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiError('No internet connection. Please check it and try again.');
    }
    if (r.statusCode == 200 && (r.headers['content-type'] ?? '').contains('image/png')) {
      return (r.bodyBytes, int.tryParse(r.headers['x-credits-left'] ?? ''));
    }
    Map<String, dynamic> j = {};
    try {
      j = jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {}
    if (r.statusCode == 502 || r.statusCode == 503) {
      throw ApiError('The cutout service is busy right now. Please try again in a minute. No credit was used.', status: r.statusCode, code: 'busy');
    }
    throw ApiError((j['error'] as String?) ?? 'Could not remove the background.', status: r.statusCode, code: (j['code'] as String?) ?? '');
  }
}
