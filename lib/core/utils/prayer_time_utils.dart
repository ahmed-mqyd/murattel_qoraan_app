/// ينظّف نص وقت الصلاة القادم من API، حيث قد يُرجع صيغة مثل "04:32 (EET)"
/// فنُبقي على جزء الوقت "04:32" فقط.
String cleanPrayerTimeString(String rawTime) => rawTime.split(' ').first;

/// يضيف [minutes] (موجبة أو سالبة) إلى وقت بصيغة "HH:mm" ويعيد "HH:mm".
/// يعالج تجاوز منتصف الليل. يعيد النص كما هو إن تعذّر تحليله.
String addMinutesToTime(String rawTime, int minutes) {
  final clean = cleanPrayerTimeString(rawTime);
  final parts = clean.split(':');
  if (parts.length != 2) return clean;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return clean;
  final total = ((h * 60 + m + minutes) % 1440 + 1440) % 1440;
  final hh = (total ~/ 60).toString().padLeft(2, '0');
  final mm = (total % 60).toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// يبني لحظة الصلاة من يوم [day] ووقت "HH:mm" (بتوقيت الجهاز)، أو null.
DateTime? prayerDateTime(DateTime day, String rawTime) {
  final parts = cleanPrayerTimeString(rawTime).split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return DateTime(day.year, day.month, day.day, h, m);
}
