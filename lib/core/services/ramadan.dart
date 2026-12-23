/// حساب رمضان بالتقويم الهجري الحسابي. قد يختلف عن الرؤية بيوم أو يومين،
/// لذلك يضبطه المستخدم بتعديل [offset] بالأيام.
library;

class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

/// مفتاح تعديل التاريخ الهجري (-2..2).
const String kHijriOffsetKey = 'hijri_offset';

/// صفحة بداية كل جزء في مصحف المدينة.
const List<int> kJuzStartPages = [
  1, 22, 42, 62, 82, 102, 121, 142, 162, 182, //
  201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
  402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
];

HijriDate hijriFromGregorian(DateTime date, {int offset = 0}) {
  final d = DateTime.utc(date.year, date.month, date.day + offset);
  // رقم اليوم اليولياني
  final jdn = d.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay + 2440588;
  var l = jdn - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j =
      ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l =
      l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final month = (24 * l) ~/ 709;
  return HijriDate(30 * n + j - 30, month, l - (709 * month) ~/ 24);
}

/// رقم يوم رمضان (1..30) أو null خارج رمضان.
int? ramadanDay(DateTime date, {int offset = 0}) {
  final h = hijriFromGregorian(date, offset: offset);
  return h.month == 9 ? h.day : null;
}

/// عدد الأيام حتى أول رمضان القادم (صفر داخل رمضان).
int daysUntilRamadan(DateTime date, {int offset = 0}) {
  for (var i = 0; i < 400; i++) {
    final day = DateTime(date.year, date.month, date.day + i);
    if (ramadanDay(day, offset: offset) != null) return i;
  }
  return 0;
}

/// أجزاء ورد اليوم [day] عند [khatmas] ختمات في الشهر.
List<int> wirdJuz(int day, int khatmas) => [
  for (var i = 0; i < khatmas; i++) ((day - 1) * khatmas + i) % 30 + 1,
];

typedef RamadanMoment = ({String label, DateTime at});

/// الإمساك (الفجر) أو الإفطار (المغرب) القادم.
RamadanMoment? nextRamadanMoment(
  DateTime now, {
  required DateTime? fajr,
  required DateTime? maghrib,
  required DateTime? tomorrowFajr,
}) {
  if (fajr != null && now.isBefore(fajr)) {
    return (label: 'الإمساك', at: fajr);
  }
  if (maghrib != null && now.isBefore(maghrib)) {
    return (label: 'الإفطار', at: maghrib);
  }
  if (tomorrowFajr != null) return (label: 'الإمساك', at: tomorrowFajr);
  return null;
}
