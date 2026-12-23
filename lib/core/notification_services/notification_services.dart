import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_planner.dart';
import 'package:murattel_qoraan_app/core/utils/prayer_time_utils.dart';

/// نطاقات IDs الإشعارات المحجوزة لكل نوع، لتفادي تصادمها عند إضافة نوع جديد:
/// 1-2 الأذكار | 10-16 التذكيرات العشوائية | 100-139 الصلوات (٧ أيام × ٥) | 200 الختمة | 210 ورد الحفظ | 220 آية اليوم | 300-399 التذكيرات الناطقة
class _NotificationIds {
  static const int azkarMorning = 1;
  static const int azkarEvening = 2;
  static const int reminderBase = 10; // 10..16 (7 أيام)
  static const int prayerBase = 100; // 100..139 (٧ أيام × ٥ صلوات)
  static const int prayerMax = 139;
  static const int khatmah = 200;
  static const int hifzDaily = 210;
  static const int dailyAyah = 220;
  static const int spokenBase = 300; // 300..399 التذكيرات الناطقة
  static const int spokenMax = 399;
  static const int suhoorBase = 400; // 400..406
}

/// أوقات صلوات يوم محدد لجدولة الأذان.
class ScheduledPrayerDay {
  const ScheduledPrayerDay(this.date, this.timings);
  final DateTime date;
  final Map<String, String> timings;
}

class NotificationServices {
  /// نغمة «مرتل» (سكينة) لكل التنبيهات عدا الأذان والسحور.
  /// الملف: `res/raw/sakina.wav` وفي حزمة iOS باسم `sakina.wav`.
  static const AndroidNotificationSound _tone =
      RawResourceAndroidNotificationSound('sakina');
  static const DarwinNotificationDetails _toneIos = DarwinNotificationDetails(
    presentSound: true,
    sound: 'sakina.wav',
  );

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // false افتراضيًا (أكثر أمانًا): على أندرويد 12+ التنبيه الدقيق يحتاج صلاحية
  // يمنحها المستخدم يدويًا من الإعدادات، وعلى أول تشغيل (تثبيت جديد) لا تكون
  // ممنوحة أبداً. الجدولة الدقيقة بدون هذا التحقق كانت تُسقط استثناء غير
  // مُعالَج عند الإقلاع وتُسبّب انهيار التطبيق قبل ظهور أي واجهة.
  static bool _canScheduleExact = false;

  static AndroidScheduleMode get _scheduleMode => _canScheduleExact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  static Future<void> initialize() async {
    tz.initializeTimeZones();
    try {
      final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));
    } catch (e) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // طلب صلاحية الإشعارات على Android — مُغلَّفة بـ try/catch
    // لأن Context قد لا يكون جاهزاً تماماً عند أول تشغيل
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      try {
        await androidPlugin.requestNotificationsPermission();
      } catch (e) {
        // Context غير جاهز بعد — نُكمل التشغيل ونطلب الإذن لاحقاً
        Get.log('فشل طلب صلاحية الإشعارات: $e');
      }
      try {
        // طلب صلاحية الإشعارات الدقيقة (مطلوبة لأوقات الأذان)
        await androidPlugin.requestExactAlarmsPermission();
      } catch (e) {
        // تُتجاهَل إذا كانت الصلاحية غير مدعومة على هذا الإصدار
        Get.log('فشل طلب صلاحية التنبيهات الدقيقة: $e');
      }
      try {
        // التحقق الفعلي بعد الطلب: طلب الصلاحية لا يعني منحها.
        // نعتمد على هذا لاختيار وضع الجدولة الآمن بدل افتراض النجاح.
        _canScheduleExact =
            await androidPlugin.canScheduleExactNotifications() ?? false;
      } catch (e) {
        _canScheduleExact = false;
      }
    }
  }

  static void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) {
      if (payload == 'morning') {
        Get.toNamed(Routes.azkar, arguments: 'morning');
      } else if (payload == 'evening') {
        Get.toNamed(Routes.azkar, arguments: 'evening');
      } else if (payload == 'reminder') {
        Get.offAllNamed(Routes.home);
      } else if (payload == 'prayer') {
        Get.offAllNamed(Routes.home);
      } else if (payload == 'spoken') {
        Get.toNamed(Routes.dhikrCompanion);
      } else if (payload == 'hifz') {
        Get.toNamed(Routes.hifzReview);
      } else if (payload == 'daily_ayah') {
        Get.toNamed(Routes.dailyAyah);
      }
    }
  }

  static Future<void> scheduleDailySpiritualGoals() async {
    try {
      // إلغاء إشعارات الأذكار والتذكير فقط (ليس إشعارات الأذان)
      final idsToCancel = [
        _NotificationIds.azkarMorning,
        _NotificationIds.azkarEvening,
        ...List.generate(7, (i) => _NotificationIds.reminderBase + i),
      ];
      for (final notifId in idsToCancel) {
        await _notificationsPlugin.cancel(id: notifId);
      }

      // قنوات الإصدارات السابقة كانت تنبثق فوق الشاشة
      final android = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      for (final id in [
        'azkar_channel',
        'reminders_channel',
        'khatmah_channel',
        'hifz_daily_channel',
        'daily_ayah_channel',
        for (final t in kSpokenTypes) 'spoken_popup_${t.key}_default',
      ]) {
        await android?.deleteNotificationChannel(channelId: id);
      }

      // 1. إشعارات الأذكار
      await _scheduleAzkarNotifications();

      // 2. تذكيرات عشوائية
      await _scheduleRandomReminders();
    } catch (e) {
      // فشل جدولة التذكيرات لا يجب أن يمنع تشغيل التطبيق
      Get.log('فشل جدولة الأذكار والتذكيرات اليومية: $e');
    }
  }

  static Future<void> _scheduleAzkarNotifications() async {
    const AndroidNotificationDetails androidMorning =
        AndroidNotificationDetails(
          'azkar_channel_v2',
          'الأذكار',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          sound: _tone,
        );
    const NotificationDetails platformMorning = NotificationDetails(
      android: androidMorning,
      iOS: _toneIos,
    );

    await _notificationsPlugin.zonedSchedule(
      id: _NotificationIds.azkarMorning,
      title: '☀️ أذكار الصباح',
      body: 'حان وقت أذكار الصباح ✨',
      scheduledDate: _nextInstanceOfTime(7, 0),
      notificationDetails: platformMorning,
      androidScheduleMode: _scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'morning',
    );

    await _notificationsPlugin.zonedSchedule(
      id: _NotificationIds.azkarEvening,
      title: '🌙 أذكار المساء',
      body: 'حان وقت أذكار المساء 🌟',
      scheduledDate: _nextInstanceOfTime(17, 0),
      notificationDetails: platformMorning,
      androidScheduleMode: _scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'evening',
    );
  }

  static Future<void> _scheduleRandomReminders() async {
    final random = Random();
    const AndroidNotificationDetails androidReminder =
        AndroidNotificationDetails(
          'reminders_channel_v2',
          'التذكير بالورد',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          sound: _tone,
        );
    const NotificationDetails platformReminder = NotificationDetails(
      android: androidReminder,
      iOS: _toneIos,
    );

    final titles = ['📖 ورد التلاوة', '📿 ورد التسبيح', '✨ ذكر الله'];
    final msgs = [
      'لا تنسَ وردك اليومي 📖',
      'رطّب لسانك بذكر الله 📿',
      'وردك اليومي ينتظرك ✨',
    ];

    // تذكير واحد ظهراً من الغد. يُعاد بناؤها عند كل فتح، فلا تصل إلا لمن
    // غاب يوماً أو أكثر، ولا تأتي ليلاً.
    final now = tz.TZDateTime.now(tz.local);
    for (int day = 0; day < 7; day++) {
      await _notificationsPlugin.zonedSchedule(
        id: _NotificationIds.reminderBase + day,
        title: titles[random.nextInt(3)],
        body: msgs[random.nextInt(3)],
        scheduledDate: tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + day + 1,
          13,
        ),
        notificationDetails: platformReminder,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'reminder',
      );
    }
  }

  /// إشعار يومي لخطة الختمة الذكية
  static Future<void> scheduleKhatmahDailyReminder(
    int dailyPages,
    int hour,
  ) async {
    try {
      // إلغاء الإشعار القديم أولاً
      await _notificationsPlugin.cancel(id: _NotificationIds.khatmah);

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'khatmah_channel_v2',
            'مخطط الختمة',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            sound: _tone,
          );
      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: _toneIos,
      );

      await _notificationsPlugin.zonedSchedule(
        id: _NotificationIds.khatmah,
        title: '📖 ورد الختمة اليومي',
        body: 'تبقى لك $dailyPages صفحة لهدف اليوم، لا تفوّت الورد!',
        scheduledDate: _nextInstanceOfTime(hour, 0),
        notificationDetails: platformDetails,
        androidScheduleMode: _scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'reminder',
      );
    } catch (e) {
      Get.log('فشل جدولة إشعار الختمة: $e');
    }
  }

  // ───────────── الأذان ─────────────

  static const String _legacyAdhanChannel = 'prayer_times_channel';
  static const String _adhanChannelBase = 'adhan_channel';
  static const String _adhanGenKey = 'adhan_channel_gen';
  static const String _adhanCreatedKey = 'adhan_channel_created_id';

  /// يتأكد أن قناة الأذان سليمة (بصوت الأذان وبأهمية عالية) ويعيد معرّفها.
  ///
  /// قنوات أندرويد يملك المستخدم إعداداتها بعد إنشائها: إذا أوقفها ثم أعاد
  /// تفعيلها قد تبقى صامتة، ولا يستطيع التطبيق تعديلها، وإعادة إنشائها بنفس
  /// المعرّف تستعيد إعداداتها القديمة. لذلك نُنشئ قناة جديدة بمعرّف جديد.
  static Future<String> _ensureAdhanChannel() async {
    final storage = Get.find<AppStorage>();
    var gen = storage.getInt(_adhanGenKey) ?? 2;
    var id = '${_adhanChannelBase}_g$gen';

    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return id; // iOS: لا قنوات

    try {
      final channels = await android.getNotificationChannels() ?? [];
      AndroidNotificationChannel? existing;
      for (final c in channels) {
        if (c.id == id) existing = c;
      }

      final unhealthy =
          existing != null &&
          (existing.importance.value < Importance.high.value ||
              !existing.playSound);
      // قناة أنشأناها سابقاً واختفت = حذفها المستخدم. إعادة إنشائها بنفس المعرّف
      // يُرجع إعداداتها القديمة (صامتة/محظورة)، فنستعمل معرّفاً جديداً.
      final deletedByUser =
          existing == null && storage.getString(_adhanCreatedKey) == id;
      if (unhealthy || deletedByUser) {
        await android.deleteNotificationChannel(channelId: id);
        gen += 1;
        id = '${_adhanChannelBase}_g$gen';
        await storage.setInt(_adhanGenKey, gen);
      }
      if (existing == null || unhealthy || deletedByUser) {
        await storage.setString(_adhanCreatedKey, id);
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            id,
            'الأذان ومواقيت الصلاة',
            description: 'تنبيه الأذان عند دخول وقت كل صلاة',
            importance: Importance.max,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('athan'),
            enableVibration: true,
          ),
        );
      }
      // القناة القديمة (قبل هذا الإصلاح) لم تعد مستعملة
      await android.deleteNotificationChannel(channelId: _legacyAdhanChannel);
    } catch (e) {
      Get.log('فشل فحص قناة الأذان: $e');
    }
    return id;
  }

  /// يجدول أذان الأيام القادمة، كلٌّ بوقته الفعلي — بلا تكرار يومي بوقت ثابت.
  static Future<void> scheduleAdhan(List<ScheduledPrayerDay> days) async {
    try {
      await _scheduleAdhanUnsafe(days);
    } catch (e) {
      Get.log('فشل جدولة إشعارات مواقيت الصلاة: $e');
    }
  }

  static Future<void> _scheduleAdhanUnsafe(
    List<ScheduledPrayerDay> days,
  ) async {
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    // الإشعارات موقوفة من النظام: لا فائدة من الجدولة الآن، وتُعاد عند الرجوع
    if (android != null && await android.areNotificationsEnabled() == false) {
      return;
    }

    final channelId = await _ensureAdhanChannel();

    for (
      int notifId = _NotificationIds.prayerBase;
      notifId <= _NotificationIds.prayerMax;
      notifId++
    ) {
      await _notificationsPlugin.cancel(id: notifId);
    }

    final androidDetails = AndroidNotificationDetails(
      channelId,
      'الأذان ومواقيت الصلاة',
      importance: Importance.max,
      priority: Priority.high,
      sound: const RawResourceAndroidNotificationSound('athan'),
      playSound: true,
      groupKey: 'prayer_notifications',
    );
    const iosDetails = DarwinNotificationDetails(
      presentSound: true,
      sound: 'athan.mp3',
    );
    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    const prayers = [
      ('Fajr', 'الفجر'),
      ('Dhuhr', 'الظهر'),
      ('Asr', 'العصر'),
      ('Maghrib', 'المغرب'),
      ('Isha', 'العشاء'),
    ];

    final now = DateTime.now();
    for (var d = 0; d < days.length; d++) {
      final day = days[d];
      for (var p = 0; p < prayers.length; p++) {
        final raw = day.timings[prayers[p].$1];
        if (raw == null) continue;
        final at = prayerDateTime(day.date, raw);
        if (at == null || !at.isAfter(now)) continue;

        await _notificationsPlugin.zonedSchedule(
          id: _NotificationIds.prayerBase + d * 5 + p,
          title: '🕌 صلاة ${prayers[p].$2}',
          body: 'حان الآن موعد الأذان 📢',
          scheduledDate: tz.TZDateTime.from(at, tz.local),
          notificationDetails: platformDetails,
          androidScheduleMode: _scheduleMode,
          payload: 'prayer',
        );
      }
    }
  }

  // ───────────── سحور رمضان ─────────────

  /// يلغي تذكيرات السحور ثم يجدول [times] (سبعة على الأكثر).
  static Future<void> scheduleSuhoor(List<DateTime> times) async {
    try {
      for (var i = 0; i < 7; i++) {
        await _notificationsPlugin.cancel(id: _NotificationIds.suhoorBase + i);
      }
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'suhoor_channel',
          'تذكير السحور',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(presentSound: true),
      );
      for (var i = 0; i < times.length && i < 7; i++) {
        await _notificationsPlugin.zonedSchedule(
          id: _NotificationIds.suhoorBase + i,
          title: '🌙 وقت السحور',
          body: 'تسحّروا فإن في السحور بركة',
          scheduledDate: tz.TZDateTime.from(times[i], tz.local),
          notificationDetails: details,
          androidScheduleMode: _scheduleMode,
          payload: 'prayer',
        );
      }
    } catch (e) {
      Get.log('فشل جدولة تذكير السحور: $e');
    }
  }

  // ───────────── التذكيرات الناطقة ─────────────

  /// قناة أندرويد لكل نوع وصوت: الصوت خاصية القناة لا الإشعار. المعرّف يتضمن
  /// اسم الصوت فتنفصل القنوات وتُنشأ بصوتها الصحيح عند وصول الملف لاحقاً.
  static String _spokenChannelId(SpokenType t, String? sound) =>
      'spoken_popup_${t.key}_${sound ?? 'sakina'}';

  static Future<void> scheduleSpoken(List<PlannedReminder> planned) async {
    try {
      final android = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null && await android.areNotificationsEnabled() == false) {
        return;
      }

      for (
        var id = _NotificationIds.spokenBase;
        id <= _NotificationIds.spokenMax;
        id++
      ) {
        await _notificationsPlugin.cancel(id: id);
      }

      for (var i = 0; i < planned.length; i++) {
        final p = planned[i];
        final id = _NotificationIds.spokenBase + i;
        if (id > _NotificationIds.spokenMax) break;

        final sound =
            (p.variant.sound != null &&
                kAvailableSpokenSounds.contains(p.variant.sound))
            ? p.variant.sound
            : null;
        final channelId = _spokenChannelId(p.type, sound);

        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            'تذكير: ${p.type.title}',
            channelDescription: p.type.subtitle,
            // منبثق أعلى الشاشة الرئيسية للهاتف مع صوت الإشعار الافتراضي
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.reminder,
            visibility: NotificationVisibility.public,
            playSound: true,
            sound: sound == null
                ? _tone
                : RawResourceAndroidNotificationSound(sound),
            styleInformation: BigTextStyleInformation(p.variant.body),
          ),
          iOS: DarwinNotificationDetails(
            presentSound: true,
            sound: sound == null ? 'sakina.wav' : '$sound.mp3',
          ),
        );

        await _notificationsPlugin.zonedSchedule(
          id: id,
          title: p.type.title,
          body: p.variant.body,
          scheduledDate: tz.TZDateTime.from(p.time, tz.local),
          notificationDetails: details,
          androidScheduleMode: _scheduleMode,
          payload: 'spoken',
        );
      }
    } catch (e) {
      Get.log('فشل جدولة التذكيرات الناطقة: $e');
    }
  }

  // ───────────── ورد الحفظ اليومي ─────────────

  /// تذكير يومي ثابت الساعة بمراجعة الحفظ (ساعة ثابتة مقصودة، لا تحتاج تقويماً).
  static Future<void> scheduleDailyHifz(int hour, int minute) async {
    try {
      await _notificationsPlugin.cancel(id: _NotificationIds.hifzDaily);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'hifz_daily_channel_v2',
          'ورد الحفظ اليومي',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          sound: _tone,
        ),
        iOS: _toneIos,
      );
      await _notificationsPlugin.zonedSchedule(
        id: _NotificationIds.hifzDaily,
        title: '📖 ورد الحفظ',
        body: 'حان وقت مراجعة حفظك اليوم',
        scheduledDate: _nextInstanceOfTime(hour, minute),
        notificationDetails: details,
        androidScheduleMode: _scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'hifz',
      );
    } catch (e) {
      Get.log('فشل جدولة ورد الحفظ: $e');
    }
  }

  /// إشعار يومي ثابت الساعة بآية اليوم. نصه عام لأن الإشعار المتكرر لا يتغير
  /// نصه؛ الآية نفسها تظهر عند فتحه (وتُحسب من التاريخ).
  static Future<void> scheduleDailyAyah(int hour, int minute) async {
    try {
      await _notificationsPlugin.cancel(id: _NotificationIds.dailyAyah);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_ayah_channel_v2',
          'آية اليوم',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          sound: _tone,
        ),
        iOS: _toneIos,
      );
      await _notificationsPlugin.zonedSchedule(
        id: _NotificationIds.dailyAyah,
        title: '🌿 آية اليوم',
        body: 'تأمّل آية اليوم مع تفسيرها الميسّر',
        scheduledDate: _nextInstanceOfTime(hour, minute),
        notificationDetails: details,
        androidScheduleMode: _scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily_ayah',
      );
    } catch (e) {
      Get.log('فشل جدولة آية اليوم: $e');
    }
  }

  static Future<void> cancelDailyAyah() async {
    try {
      await _notificationsPlugin.cancel(id: _NotificationIds.dailyAyah);
    } catch (e) {
      Get.log('فشل إلغاء آية اليوم: $e');
    }
  }

  static Future<void> cancelDailyHifz() async {
    try {
      await _notificationsPlugin.cancel(id: _NotificationIds.hifzDaily);
    } catch (e) {
      Get.log('فشل إلغاء ورد الحفظ: $e');
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  static Future<void> checkAppLaunchNotification() async {
    final details = await _notificationsPlugin
        .getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      final payload = details.notificationResponse?.payload;
      if (payload != null) {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (payload == 'morning') {
            Get.toNamed(Routes.azkar, arguments: 'morning');
          } else if (payload == 'evening') {
            Get.toNamed(Routes.azkar, arguments: 'evening');
          } else if (payload == 'hifz') {
            Get.toNamed(Routes.hifzReview);
          } else if (payload == 'daily_ayah') {
            Get.toNamed(Routes.dailyAyah);
          } else if (payload == 'spoken') {
            Get.toNamed(Routes.dhikrCompanion);
          } else if (payload == 'reminder' || payload == 'prayer') {
            Get.offAllNamed(Routes.home);
          }
        });
      }
    }
  }
}
