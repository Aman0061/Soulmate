import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _pinHashKey = 'pin_hash';

class PinNotifier extends StateNotifier<bool> {
  PinNotifier() : super(false) {
    _load();
  }

  static const _storage = FlutterSecureStorage();

  Future<void> _load() async {
    final hash = await _storage.read(key: _pinHashKey);
    state = hash != null;
  }

  Future<bool> hasPin() async {
    return await _storage.read(key: _pinHashKey) != null;
  }

  Future<void> setPin(String pin) async {
    await _storage.write(key: _pinHashKey, value: _hashPin(pin));
    state = true;
  }

  Future<bool> verify(String pin) async {
    final hash = await _storage.read(key: _pinHashKey);
    return hash != null && hash == _hashPin(pin);
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _pinHashKey);
    state = false;
  }

  String _hashPin(String pin) => sha256.convert(utf8.encode(pin)).toString();
}

final pinProvider = StateNotifierProvider<PinNotifier, bool>((ref) {
  return PinNotifier();
});
