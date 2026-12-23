import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:murattel_qoraan_app/core/theme/app_theme.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/routes/app_pages.dart';
import 'package:murattel_qoraan_app/core/bindings/initial_binding.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/core/services/home_insights.dart';
import 'package:murattel_qoraan_app/core/services/app_links.dart';
import 'package:murattel_qoraan_app/screens/main_screen/controller/main_controller.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:murattel_qoraan_app/screens/dhikr_companion_screen/overlay/dhikr_overlay.dart';

/// نقطة دخول الفقاعة العائمة (محرّك مستقل يشغّله flutter_overlay_window).
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DhikrOverlay());
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize background audio playback service
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.ahmdmqyd.murattelqoraan.channel.audio',
      androidNotificationChannelName: 'تلاوة القرآن الكريم',
      androidNotificationOngoing: true,
    );
  } catch (e) {
    // التطبيق يعمل بدون تشغيل في الخلفية إذا فشلت التهيئة
    Get.log('فشل تهيئة خدمة الصوت الخلفي: $e');
  }

  // Initialize AppStorage and register it for DI
  final prefs = await AppStorage.create();
  Get.put<AppStorage>(prefs, permanent: true);

  // ملاحظة: تهيئة الإشعارات وطلب صلاحياتها انتقلت إلى MainController.onInit()
  // — بعد ظهور الشاشة الرئيسية فعليًا، وليس هنا أثناء الإقلاع. راجع
  // lib/screens/main_screen/controller/main_controller.dart

  Get.put(ThemeController());
  AppLinks.listen(() => Get.isRegistered<MainController>());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return ScreenUtilPlusInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return Obx(() {
          return GetMaterialApp(
            title: 'مرتل القرآن',
            debugShowCheckedModeBanner: false,
            theme: themeController.themeModeString == 'sepia'
                ? AppTheme.sepiaTheme
                : AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeController.themeMode,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            initialRoute: AppPages.initial,
            getPages: AppPages.routes,
            initialBinding: InitialBinding(),
            // لترتيب «اختصاراتي» بحسب الاستعمال (محلياً فقط)
            routingCallback: (routing) {
              if (routing == null || (routing.isBack ?? false)) return;
              HomeInsights.recordVisit(Get.find<AppStorage>(), routing.current);
            },
          );
        });
      },
    );
  }
}
