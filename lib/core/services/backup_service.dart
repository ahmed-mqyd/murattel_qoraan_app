import 'dart:convert';

import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// نتيجة قراءة نسخة احتياطية.
class BackupParseResult {
  const BackupParseResult.ok(this.items, this.createdAt) : error = null;
  const BackupParseResult.error(this.error)
    : items = const {},
      createdAt = null;

  final Map<String, String> items;
  final DateTime? createdAt;
  final String? error;

  bool get isOk => error == null;
}

/// نسخ احتياطي لتقدّم المستخدم (ختمة، سلسلة، مراجعة الحفظ، إعدادات...) إلى
/// نص JSON يحفظه المستخدم أو يرسله لنفسه، دون خادم.
class BackupService {
  BackupService(this._storage);

  static const String format = 'murattel-backup';
  static const int version = 1;

  /// مفاتيح لا تُنسخ: مخزّنات مؤقتة تُعاد من الشبكة، وأشياء خاصة بالجهاز
  /// (قنوات الإشعارات، الموقع المخزّن)، وأي مفتاح يبدو سرّاً.
  static const List<String> _excludedPrefixes = [
    'hifz_surah_text_simple_',
    'wbw_',
    'daily_tafsir_',
    'prayer_calendar',
    'cached_',
    'adhan_channel',
    'surah_name_',
  ];
  static const List<String> _secretHints = ['token', 'secret', 'password'];

  static bool isPortable(String key) {
    final k = key.toLowerCase();
    if (_excludedPrefixes.any(k.startsWith)) return false;
    if (_secretHints.any(k.contains)) return false;
    return true;
  }

  final AppStorage _storage;

  String export([DateTime? now]) {
    final items = <String, String>{
      for (final e in _storage.exportRaw().entries)
        if (isPortable(e.key)) e.key: e.value,
    };
    return const JsonEncoder.withIndent(null).convert({
      'format': format,
      'version': version,
      'createdAt': (now ?? DateTime.now()).toIso8601String(),
      'items': items,
    });
  }

  static BackupParseResult parse(String text) {
    try {
      final json = jsonDecode(text.trim());
      if (json is! Map || json['format'] != format) {
        return const BackupParseResult.error(
          'هذا ليس ملف نسخة احتياطية من مرتل القرآن.',
        );
      }
      if ((json['version'] as int? ?? 0) > version) {
        return const BackupParseResult.error(
          'النسخة أحدث من تطبيقك، حدّث التطبيق أولاً.',
        );
      }
      final raw = json['items'];
      if (raw is! Map) {
        return const BackupParseResult.error('النسخة تالفة.');
      }
      final items = <String, String>{
        for (final e in raw.entries)
          if (e.value is String && isPortable(e.key as String))
            e.key as String: e.value as String,
      };
      return BackupParseResult.ok(
        items,
        DateTime.tryParse(json['createdAt'] as String? ?? ''),
      );
    } catch (_) {
      return const BackupParseResult.error(
        'تعذّرت قراءة النص. تأكد أنك نسخته كاملاً.',
      );
    }
  }

  /// يستورد النسخة فوق البيانات الحالية (المفاتيح الموجودة فيها فقط).
  Future<int> restore(BackupParseResult result) =>
      _storage.importRaw(result.items);
}
