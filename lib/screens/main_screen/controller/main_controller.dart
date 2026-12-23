import 'package:murattel_qoraan_app/core/services/saved_reminders.dart';
import 'package:murattel_qoraan_app/core/services/app_links.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_bubble_service.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/notification_services/notification_services.dart';
import 'package:murattel_qoraan_app/core/services/prayer_times_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/screens/home_screen/view/home_view.dart';
import 'package:murattel_qoraan_app/screens/mushaf_screen/view/mushaf_view.dart';
import 'package:murattel_qoraan_app/screens/hifz_screen/view/hifz_view.dart';
import 'package:murattel_qoraan_app/screens/library_screen/controller/library_controller.dart';
import 'package:murattel_qoraan_app/screens/library_screen/view/library_view.dart';
import 'package:murattel_qoraan_app/screens/more_screen/view/more_view.dart';

class MainController extends GetxController with WidgetsBindingObserver {
  final currentIndex = 2.obs;

  /// آخر وقت ضغط زر الرجوع — لتتبع الضغطة المزدوجة للخروج من التطبيق
  DateTime? lastBackPressTime;

  @override
  void onReady() {
    super.onReady();
    AppLinks.openPending();
  }

  @override
  void onInit() {
    super.onInit();
    // تهيئة الإشعارات وطلب صلاحياتها (بما فيها التنبيه الدقيق) بعد ظهور
    // الشاشة الرئيسية فعليًا وليس أثناء إقلاع التطبيق في main() — طلب
    // الصلاحيات قبل أول إطار يعتمد على Activity context قد لا يكون جاهزًا
    // بعد على بعض الأجهزة، وهو ما كان يسبب فشل فتح التطبيق عند جوجل بلاي.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await NotificationServices.initialize();
        await NotificationServices.scheduleDailySpiritualGoals();
        await restoreSavedReminders(Get.find<AppStorage>());
        await NotificationServices.checkAppLaunchNotification();
        await _refreshAdhan();
      } catch (e) {
        Get.log('فشل تهيئة/جدولة الإشعارات: $e');
      }
    });
    WidgetsBinding.instance.addObserver(this);
  }

  DateTime? _lastAdhanRefresh;

  /// تحديث مواقيت الأذان وإعادة جدولتها (وفحص قناة الأذان) — عند الإقلاع
  /// وعند الرجوع للتطبيق، ولو كان المستخدم قد غيّر إعدادات الإشعارات.
  Future<void> _refreshAdhan() async {
    _lastAdhanRefresh = DateTime.now();
    try {
      await PrayerTimesService(Get.find<AppStorage>()).refreshAndSchedule();
      await SpokenReminderService(Get.find<AppStorage>()).reschedule();
      await DhikrBubbleService(Get.find<AppStorage>()).restoreIfEnabled();
    } catch (e) {
      Get.log('فشل تحديث مواقيت الأذان: $e');
    }
  }

  Future<void> _rescheduleAdhanLocally() async {
    try {
      await PrayerTimesService(Get.find<AppStorage>()).scheduleFromCache();
    } catch (e) {
      Get.log('فشل إعادة جدولة الأذان محلياً: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final last = _lastAdhanRefresh;
    if (last == null || DateTime.now().difference(last).inMinutes >= 10) {
      _refreshAdhan();
    } else {
      // رجوع سريع (مثلاً من إعدادات الإشعارات في النظام): لا تحميل من الشبكة،
      // لكن نفحص القناة ونعيد الجدولة محلياً حتى لا يبقى الأذان صامتاً.
      _rescheduleAdhanLocally();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  final List<Widget> pages = [
    const HifzView(),
    const MushafView(),
    const HomeScreen(),
    const LibraryView(),
    const MoreView(),
  ];

  final List<String> pageNames = [
    'الحفظ',
    'المصحف',
    'الرئيسية',
    'مكتبتي',
    'المزيد',
  ];

  final List<IconData> pageIcons = [
    Icons.mic_rounded,
    Icons.menu_book_rounded,
    Icons.home_filled,
    Icons.library_music_rounded,
    Icons.grid_view_rounded,
  ];

  void changePage(int index) {
    currentIndex.value = index;
    // مكتبتي تُقرأ من جديد عند فتحها لتظهر التنزيلات الأخيرة
    if (index == 3 && Get.isRegistered<LibraryController>()) {
      Get.find<LibraryController>().refreshTracks();
    }
  }
}
