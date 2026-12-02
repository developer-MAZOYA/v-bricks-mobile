import 'package:hive_flutter/hive_flutter.dart';

class OfflineCache {
  static const _boxName = 'vb_cache';
  static Box? _box;

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  static Future<void> put(String key, dynamic value) async {
    await _box?.put(key, value);
  }

  static dynamic get(String key) => _box?.get(key);

  static Future<void> clear() async => _box?.clear();
}
