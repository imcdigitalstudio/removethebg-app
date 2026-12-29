import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'device.dart';

/// Pictures and Reels can be made with --dart-define=DEMO=true: sample credits, no server.
const demoMode = bool.fromEnvironment('DEMO');

/// Credit codes on this iPhone (kept in the keychain), their balances from the server,
/// the free trial, and the cutout call that uses 1 credit per photo.
class Credits extends ChangeNotifier {
  Credits({Api? api, Device? device, this.demo = demoMode})
      : api = api ?? Api(),
        device = device ?? Device();
  final Api api;
  final Device device;
  final bool demo;

  List<String> codes = [];
  List<CodeInfo> info = [];
  bool? freeAvailable; // null = not known yet
  bool loaded = false;

  int get left => demo ? 12 : info.fold(0, (a, b) => a + b.left);

  Future<void> load() async {
    if (demo) {
      info = [CodeInfo(code: 'RTBG-DEMO-2345', total: 50, left: 12, expires: DateTime(2126), expired: false, pack: 'apple')];
      freeAvailable = false;
      loaded = true;
      notifyListeners();
      return;
    }
    final saved = await device.read('rtbg.codes');
    if (saved != null) {
      try {
        codes = [for (final c in jsonDecode(saved) as List) c as String];
      } catch (_) {}
    }
    loaded = true;
    notifyListeners();
    await refresh();
    if (left == 0) await checkFree();
  }

  Future<void> _save() => device.write('rtbg.codes', jsonEncode(codes));

  Future<void> refresh() async {
    if (demo || codes.isEmpty) return;
    try {
      info = await api.balance(codes);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> checkFree() async {
    if (demo) return;
    try {
      freeAvailable = await api.freeAvailable(await device.id(), await device.deviceCheckToken());
    } catch (_) {
      freeAvailable = null;
    }
    notifyListeners();
  }

  /// Adds a code (from the website, a purchase or the free trial). Returns its balance, or null if not found.
  Future<CodeInfo?> addCode(String raw) async {
    final code = cleanCode(raw);
    if (code == null) return null;
    if (demo) return info.first;
    final found = await api.balance([code]);
    if (found.isEmpty) return null;
    if (!codes.contains(code)) {
      codes = [code, ...codes];
      await _save();
    }
    await refresh();
    return found.first;
  }

  Future<CodeInfo> startFree() async {
    final c = await api.freeClaim(await device.id(), await device.deviceCheckToken());
    freeAvailable = false;
    await addCode(c.code);
    return c;
  }

  /// Turns an App Store purchase into credits. Throws if the server could not check it.
  Future<CodeInfo> claimApple(String jws) async {
    final c = await api.appleClaim(jws);
    await addCode(c.code);
    return c;
  }

  /// Removes a background on the server: uses 1 credit from the code that ends first.
  Future<Uint8List> cutout(String dataUrl) async {
    final live = [...info.where((c) => c.left > 0)]..sort((a, b) => a.expires.compareTo(b.expires));
    if (live.isEmpty) throw ApiError('No credits left.', code: 'no_credits');
    ApiError? last;
    for (final c in live) {
      try {
        final (png, _) = await api.cutout(c.code, dataUrl);
        await refresh();
        return png;
      } on ApiError catch (e) {
        if (e.status == 402) {
          last = e;
          continue;
        }
        rethrow;
      }
    }
    await refresh();
    throw last ?? ApiError('No credits left.', code: 'no_credits');
  }

  static final _alpha = RegExp(r'^[2-9A-HJ-NP-Z]{8}$');

  /// "rtbg 7k2m 9xq4" -> "RTBG-7K2M-9XQ4"; null if it can't be a code.
  static String? cleanCode(String raw) {
    var s = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (s.startsWith('RTBG')) s = s.substring(4);
    if (!_alpha.hasMatch(s)) return null;
    return 'RTBG-${s.substring(0, 4)}-${s.substring(4)}';
  }
}
