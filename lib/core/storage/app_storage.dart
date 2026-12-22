import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تخزين التطبيق المحلي فوق [FlutterSecureStorage] (Keychain على iOS،
/// Keystore على Android).
///
/// القراءة متزامنة من ذاكرة مؤقتة تُحمَّل مرة واحدة عند الإقلاع، والكتابة
/// تُحدّث الذاكرة فوراً ثم تُحفَظ بشكل مشفّر — فتبقى واجهة الاستخدام نفسها
/// التي كانت مع SharedPreferences ولا تتغيّر شيفرة الشاشات.
class AppStorage {
  AppStorage._(this._secure, this._cache);

  /// علامة تدل على أن بيانات SharedPreferences القديمة نُقلت إلى هنا.
  static const String _migrationFlag = '__migrated_from_shared_prefs_v1';

  final FlutterSecureStorage _secure;
  final Map<String, String> _cache;

  /// يحمّل كل القيم، وينقل بيانات SharedPreferences القديمة مرة واحدة حتى
  /// لا يفقد المستخدمون تقدمهم (الختمة، العلامات، الإعدادات...).
  static Future<AppStorage> create({
    FlutterSecureStorage? secure,
    bool migrateLegacy = true,
  }) async {
    final storage = secure ?? const FlutterSecureStorage();
    Map<String, String> data;
    try {
      data = Map<String, String>.from(await storage.readAll());
    } catch (e) {
      // فشل فك التشفير (مثلاً تغيّر مفاتيح الجهاز): نبدأ بتخزين نظيف
      // بدل إسقاط التطبيق عند الإقلاع.
      debugPrint('AppStorage: تعذّرت قراءة التخزين الآمن: $e');
      data = {};
    }
    final result = AppStorage._(storage, data);
    if (migrateLegacy && !data.containsKey(_migrationFlag)) {
      await result._migrateFromSharedPreferences();
    }
    return result;
  }

  Future<void> _migrateFromSharedPreferences() async {
    try {
      final legacy = await SharedPreferences.getInstance();
      for (final key in legacy.getKeys()) {
        final value = legacy.get(key);
        if (value is String) {
          await setString(key, value);
        } else if (value is int) {
          await setInt(key, value);
        } else if (value is bool) {
          await setBool(key, value);
        } else if (value is double) {
          await setDouble(key, value);
        } else if (value is List) {
          await setStringList(key, value.cast<String>());
        }
      }
      // نمسح القديم فقط بعد نجاح النسخ كله
      await legacy.clear();
    } catch (e) {
      debugPrint('AppStorage: فشل نقل البيانات القديمة: $e');
      return; // لا نضع العلامة، فتُعاد المحاولة في الإقلاع القادم
    }
    await _write(_migrationFlag, '1');
  }

  // ───────────── القراءة (متزامنة من الذاكرة) ─────────────

  Set<String> getKeys() =>
      _cache.keys.where((k) => k != _migrationFlag).toSet();

  bool containsKey(String key) => _cache.containsKey(key);

  static final RegExp _validRaw = RegExp(r'^[sidbl]:');

  /// نسخة من كل القيم بصيغتها المخزّنة (للنسخ الاحتياطي).
  Map<String, String> exportRaw() => {
    for (final e in _cache.entries)
      if (e.key != _migrationFlag) e.key: e.value,
  };

  /// يكتب قيماً مستوردة (يتجاهل ما ليس بصيغة تخزيننا). يعيد عدد ما كُتب.
  Future<int> importRaw(Map<String, String> items) async {
    var written = 0;
    for (final e in items.entries) {
      if (e.key == _migrationFlag || !_validRaw.hasMatch(e.value)) continue;
      if (await _write(e.key, e.value)) written++;
    }
    return written;
  }

  String? getString(String key) => _read(key, 's:');

  int? getInt(String key) => int.tryParse(_read(key, 'i:') ?? '');

  double? getDouble(String key) => double.tryParse(_read(key, 'd:') ?? '');

  bool? getBool(String key) {
    final v = _read(key, 'b:');
    if (v == null) return null;
    return v == 'true';
  }

  List<String>? getStringList(String key) {
    final v = _read(key, 'l:');
    if (v == null) return null;
    try {
      return List<String>.from(jsonDecode(v));
    } catch (_) {
      return null;
    }
  }

  // ───────────── الكتابة ─────────────

  Future<bool> setString(String key, String value) => _write(key, 's:$value');

  Future<bool> setInt(String key, int value) => _write(key, 'i:$value');

  Future<bool> setDouble(String key, double value) => _write(key, 'd:$value');

  Future<bool> setBool(String key, bool value) => _write(key, 'b:$value');

  Future<bool> setStringList(String key, List<String> value) =>
      _write(key, 'l:${jsonEncode(value)}');

  Future<bool> remove(String key) async {
    _cache.remove(key);
    try {
      await _secure.delete(key: key);
      return true;
    } catch (e) {
      debugPrint('AppStorage: فشل الحذف ($key): $e');
      return false;
    }
  }

  // ───────────── داخلي ─────────────

  String? _read(String key, String prefix) {
    final raw = _cache[key];
    if (raw == null || !raw.startsWith(prefix)) return null;
    return raw.substring(prefix.length);
  }

  Future<bool> _write(String key, String encoded) async {
    _cache[key] = encoded;
    try {
      await _secure.write(key: key, value: encoded);
      return true;
    } catch (e) {
      debugPrint('AppStorage: فشل الحفظ ($key): $e');
      return false;
    }
  }
}
