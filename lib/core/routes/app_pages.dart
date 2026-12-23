import 'package:murattel_qoraan_app/screens/mushaf_page_screen/controller/mushaf_page_controller.dart';
import 'package:murattel_qoraan_app/screens/mushaf_page_screen/view/mushaf_page_view.dart';
import '../../screens/assistant_screen/controller/assistant_controller.dart';
import '../../screens/assistant_screen/view/assistant_view.dart';
import '../../screens/library_screen/controller/library_controller.dart';
import '../../screens/mutashabihat_screen/controller/mutashabihat_controller.dart';
import '../../screens/mutashabihat_screen/view/mutashabihat_view.dart';
import '../../screens/backup_screen/controller/backup_controller.dart';
import '../../screens/backup_screen/view/backup_view.dart';
import '../../screens/page_recitation_screen/controller/page_recitation_controller.dart';
import '../../screens/page_recitation_screen/view/page_recitation_view.dart';
import '../../screens/daily_ayah_screen/controller/daily_ayah_controller.dart';
import '../../screens/daily_ayah_screen/view/daily_ayah_view.dart';
import '../../screens/support_screen/view/support_view.dart';
import '../../screens/learn_methods_screen/view/learn_methods_view.dart';
import '../../screens/hifz_practice_screen/controller/hifz_practice_controller.dart';
import '../../screens/hifz_practice_screen/view/hifz_practice_view.dart';
import '../../screens/tajweed_screen/view/tajweed_view.dart';
import '../../screens/dhikr_companion_screen/controller/dhikr_companion_controller.dart';
import '../../screens/dhikr_companion_screen/view/dhikr_companion_view.dart';
import '../../screens/spoken_reminders_screen/controller/spoken_reminders_controller.dart';
import '../../screens/spoken_reminders_screen/view/spoken_reminders_view.dart';
import '../../screens/hifz_review_screen/controller/hifz_review_controller.dart';
import '../../screens/hifz_review_screen/view/hifz_review_view.dart';
import '../../screens/gaza_aid_screen/view/gaza_aid_view.dart';

import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/screens/main_screen/view/main_view.dart';
import 'package:murattel_qoraan_app/screens/main_screen/controller/main_controller.dart';
import 'package:murattel_qoraan_app/screens/splash_screen/view/splash_view.dart';
import 'package:murattel_qoraan_app/screens/splash_screen/controller/splash_controller.dart';
import 'package:murattel_qoraan_app/screens/home_screen/controller/home_controller.dart';
import 'package:murattel_qoraan_app/screens/mushaf_screen/controller/mushaf_controller.dart';
import 'package:murattel_qoraan_app/screens/hifz_screen/controller/hifz_controller.dart';
import 'package:murattel_qoraan_app/screens/suluk_screen/controller/suluk_controller.dart';
import 'package:murattel_qoraan_app/screens/settings_screen/controller/settings_controller.dart';
import 'package:murattel_qoraan_app/screens/qibla_screen/view/qibla_view.dart';
import 'package:murattel_qoraan_app/screens/qibla_screen/controller/qibla_controller.dart';
import 'package:murattel_qoraan_app/screens/mushaf_reader_screen/view/mushaf_reader_view.dart';
import 'package:murattel_qoraan_app/screens/mushaf_reader_screen/controller/mushaf_reader_controller.dart';
import 'package:murattel_qoraan_app/screens/prayer_times_screen/view/prayer_times_view.dart';
import 'package:murattel_qoraan_app/screens/prayer_times_screen/controller/prayer_times_controller.dart';
import 'package:murattel_qoraan_app/screens/azkar_screen/view/azkar_view.dart';
import 'package:murattel_qoraan_app/screens/azkar_screen/controller/azkar_controller.dart';
import 'package:murattel_qoraan_app/screens/tasbeeh_screen/view/tasbeeh_view.dart';
import 'package:murattel_qoraan_app/screens/tasbeeh_screen/controller/tasbeeh_controller.dart';
import 'package:murattel_qoraan_app/screens/wasiya_screen/view/wasiya_view.dart';
import 'package:murattel_qoraan_app/screens/wasiya_screen/controller/wasiya_controller.dart';
import 'package:murattel_qoraan_app/screens/suluk_screen/controller/khatmah_controller.dart';
import 'package:murattel_qoraan_app/screens/downloads_screen/view/downloads_view.dart';
import 'package:murattel_qoraan_app/screens/downloads_screen/controller/downloads_controller.dart';
import 'package:murattel_qoraan_app/screens/azkar_library_screen/view/azkar_library_view.dart';

abstract class AppPages {
  static const initial = Routes.splash;

  static final routes = [
    GetPage(
      name: Routes.splash,
      page: () => const SplashView(),
      binding: BindingsBuilder(() {
        Get.put(SplashController());
      }),
      transition: Transition.fade,
    ),
    GetPage(
      name: Routes.home,
      page: () => const MainView(),
      binding: BindingsBuilder(() {
        Get.put(MainController());
        Get.put(HomeController());
        Get.put(MushafController());
        Get.put(HifzController());
        Get.put(SulukController());
        Get.put(KhatmahController());
        Get.put(SettingsController());
        Get.put(LibraryController());
      }),
      transition: Transition.fade,
    ),
    GetPage(
      name: Routes.qibla,
      page: () => const QiblaView(),
      binding: BindingsBuilder(() {
        Get.put(QiblaController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.mushafPage,
      page: () => const MushafPageView(),
      binding: BindingsBuilder(() {
        Get.put(MushafPageController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.mushafReader,
      page: () => const MushafReaderView(),
      binding: BindingsBuilder(() {
        Get.put(MushafReaderController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.prayerTimes,
      page: () => const PrayerTimesView(),
      binding: BindingsBuilder(() {
        Get.put(PrayerTimesController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.azkar,
      page: () => const AzkarView(),
      binding: BindingsBuilder(() {
        Get.put(AzkarController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.tasbeeh,
      page: () => const TasbeehView(),
      binding: BindingsBuilder(() {
        Get.put(TasbeehController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.wasiya,
      page: () => const WasiyaView(),
      binding: BindingsBuilder(() {
        Get.put(WasiyaController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.downloads,
      page: () => const DownloadsView(),
      binding: BindingsBuilder(() {
        Get.put(DownloadsController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.azkarLibrary,
      page: () => const AzkarLibraryView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.hifzReview,
      page: () => const HifzReviewView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => HifzReviewController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.dhikrCompanion,
      page: () => const DhikrCompanionView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => DhikrCompanionController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.spokenReminders,
      page: () => const SpokenRemindersView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SpokenRemindersController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.tajweed,
      page: () => const TajweedView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.hifzPractice,
      page: () => const HifzPracticeView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => HifzPracticeController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.learnMethods,
      page: () => const LearnMethodsView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.support,
      page: () => const SupportView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.dailyAyah,
      page: () => const DailyAyahView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => DailyAyahController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.pageRecitation,
      page: () => const PageRecitationView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => PageRecitationController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.assistant,
      page: () => const AssistantView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => AssistantController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.backup,
      page: () => const BackupView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => BackupController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.mutashabihat,
      page: () => const MutashabihatView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => MutashabihatController());
      }),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: Routes.gazaAid,
      page: () => const GazaAidView(),
      transition: Transition.rightToLeft,
    ),
  ];
}
