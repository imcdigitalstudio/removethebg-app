import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Things that stay on this iPhone: a random id in the keychain (it stays after the app is deleted)
/// and Apple's DeviceCheck token (lets the server mark "free photos used" on Apple's side).
class Device {
  Device({FlutterSecureStorage? storage}) : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  static const _ch = MethodChannel('rtbg/device');
  static const _opts = IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device);

  Future<String> id() async {
    String? v;
    try {
      v = await _s.read(key: 'rtbg.device', iOptions: _opts);
    } catch (_) {}
    if (v != null && RegExp(r'^[a-f0-9]{32}$').hasMatch(v)) return v;
    final r = Random.secure();
    v = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    try {
      await _s.write(key: 'rtbg.device', value: v, iOptions: _opts);
    } catch (_) {}
    return v;
  }

  Future<String> deviceCheckToken() async {
    try {
      return await _ch.invokeMethod<String>('deviceCheckToken') ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<String?> read(String key) async {
    try {
      return await _s.read(key: key, iOptions: _opts);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, String value) async {
    try {
      await _s.write(key: key, value: value, iOptions: _opts);
    } catch (_) {}
  }
}
