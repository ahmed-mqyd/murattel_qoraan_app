import 'dart:math';

import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';

/// ذكر أو دعاء يعرضه «رفيق الذكر»: نوعه وصيغته.
class DhikrItem {
  const DhikrItem(this.type, this.variant);

  final SpokenType type;
  final SpokenVariant variant;

  String get title => type.title;
  String get text => variant.body;

  bool sameAs(DhikrItem? other) =>
      other != null &&
      other.type.key == type.key &&
      other.variant.body == variant.body;
}

/// اختيار الذكر المعروض (دالة نقية قابلة للاختبار) ومسار صوته إن وُجد.
class DhikrCompanion {
  const DhikrCompanion._();

  /// يختار ذكراً عشوائياً من الأنواع المسموحة ([onlyKeys] وإلا كلها)،
  /// ولا يكرر [exclude] إن وُجد غيره.
  static DhikrItem pick({
    required Random random,
    List<SpokenType>? types,
    Set<String>? onlyKeys,
    DhikrItem? exclude,
  }) {
    final source = (types ?? kSpokenTypes)
        .where((t) => onlyKeys == null || onlyKeys.contains(t.key))
        .toList();
    final pool = <DhikrItem>[
      for (final t in source)
        for (final v in t.variants) DhikrItem(t, v),
    ];
    if (pool.isEmpty) {
      throw StateError('لا توجد أذكار متاحة للاختيار');
    }
    final candidates = pool.where((i) => !i.sameAs(exclude)).toList();
    final list = candidates.isEmpty ? pool : candidates;
    return list[random.nextInt(list.length)];
  }

  /// مسار الصوت داخل التطبيق إن كان الملف متاحاً فعلاً، وإلا null.
  /// الملفات تُوضع في `assets/sound/{sound}.mp3` وتُسجَّل في [available].
  static String? assetFor(DhikrItem item, {Set<String>? available}) {
    final sound = item.variant.sound;
    if (sound == null) return null;
    if (!(available ?? kAvailableSpokenSounds).contains(sound)) return null;
    return 'assets/sound/$sound.mp3';
  }
}
