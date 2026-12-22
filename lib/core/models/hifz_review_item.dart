/// مقطع محفوظ يُراجَع بالتباعد: سورة + نطاق آيات + حالة الجدولة.
class HifzReviewItem {
  const HifzReviewItem({
    required this.surahId,
    required this.startAyah,
    required this.endAyah,
    required this.dueDate,
    this.intervalDays = 0,
    this.ease = 2.5,
    this.repetitions = 0,
  });

  factory HifzReviewItem.fromJson(Map<String, dynamic> json) {
    return HifzReviewItem(
      surahId: json['surah'] as int,
      startAyah: json['start'] as int,
      endAyah: json['end'] as int,
      dueDate: DateTime.parse(json['due'] as String),
      intervalDays: json['interval'] as int? ?? 0,
      ease: (json['ease'] as num?)?.toDouble() ?? 2.5,
      repetitions: json['reps'] as int? ?? 0,
    );
  }

  final int surahId;
  final int startAyah;
  final int endAyah;

  /// تاريخ الاستحقاق (يوم كامل بلا وقت).
  final DateTime dueDate;
  final int intervalDays;
  final double ease;
  final int repetitions;

  /// معرّف ثابت للمقطع — يمنع إضافة النطاق نفسه مرتين.
  String get id => '$surahId-$startAyah-$endAyah';

  HifzReviewItem copyWith({
    DateTime? dueDate,
    int? intervalDays,
    double? ease,
    int? repetitions,
  }) {
    return HifzReviewItem(
      surahId: surahId,
      startAyah: startAyah,
      endAyah: endAyah,
      dueDate: dueDate ?? this.dueDate,
      intervalDays: intervalDays ?? this.intervalDays,
      ease: ease ?? this.ease,
      repetitions: repetitions ?? this.repetitions,
    );
  }

  Map<String, dynamic> toJson() => {
    'surah': surahId,
    'start': startAyah,
    'end': endAyah,
    'due': dueDate.toIso8601String().split('T').first,
    'interval': intervalDays,
    'ease': ease,
    'reps': repetitions,
  };
}
