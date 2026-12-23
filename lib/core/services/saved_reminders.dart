import 'package:murattel_qoraan_app/core/notification_services/notification_services.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// يعيد جدولة التذكيرات اليومية التي ضبطها المستخدم (الختمة وورد الحفظ وآية
/// اليوم) عند الإقلاع، حتى تأخذ قنوات الإصدار الحالي ونغمته بعد التحديث.
/// المفاتيح هي التي تكتبها شاشاتها.
Future<void> restoreSavedReminders(AppStorage storage) async {
  if (storage.getBool('hifz_daily_enabled') ?? false) {
    final minutes = storage.getInt('hifz_daily_minutes') ?? 6 * 60;
    await NotificationServices.scheduleDailyHifz(minutes ~/ 60, minutes % 60);
  }
  if (storage.getBool('daily_ayah_notify_enabled') ?? false) {
    final minutes = storage.getInt('daily_ayah_notify_minutes') ?? 7 * 60;
    await NotificationServices.scheduleDailyAyah(minutes ~/ 60, minutes % 60);
  }
  if (storage.getBool('khatmah_is_active') ?? false) {
    final days = storage.getInt('khatmah_days') ?? 30;
    await NotificationServices.scheduleKhatmahDailyReminder(
      (604 / days).ceil(),
      storage.getInt('khatmah_notify_hour') ?? 20,
    );
  }
}
