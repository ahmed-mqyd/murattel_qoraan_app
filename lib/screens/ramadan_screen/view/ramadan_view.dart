import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/app_theme.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/widgets/app_card.dart';
import 'package:murattel_qoraan_app/screens/ramadan_screen/controller/ramadan_controller.dart';

class RamadanView extends GetView<RamadanController> {
  const RamadanView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        title: TextApp(
          text: 'رمضان',
          color: c.primaryColor,
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        final day = controller.day;
        return ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            _header(c, day),
            if (day != null) _wird(c, day),
            _suhoor(c),
            _khatma(c),
            _duas(c),
            _offset(c),
          ],
        );
      }),
    );
  }

  Widget _card(Widget child) => AppCard(
    margin: EdgeInsets.only(bottom: 14.h),
    padding: EdgeInsets.all(16.w),
    child: child,
  );

  Widget _title(ThemeColors c, String text) => TextApp(
    text: text,
    color: c.goldColor,
    fontSize: 15.sp,
    fontWeight: FontWeight.bold,
  );

  Widget _header(ThemeColors c, int? day) {
    if (day == null) {
      return _card(
        Column(
          children: [
            Icon(Icons.nightlight_round, color: c.goldColor, size: 36.r),
            SizedBox(height: 8.h),
            TextApp(
              text:
                  'بقي على رمضان ${arabicDigits(controller.daysLeft)} يوماً '
                  'تقريباً',
              color: c.textColor,
              fontSize: 15.sp,
            ),
          ],
        ),
      );
    }
    final next = controller.nextMoment;
    if (next == null) {
      return AppCard(
        onTap: () => Get.toNamed(Routes.prayerTimes),
        margin: EdgeInsets.only(bottom: 14.h),
        padding: EdgeInsets.all(16.w),
        child: TextApp(
          text: 'افتح مواقيت الصلاة مرة واحدة ليظهر العد التنازلي.',
          color: c.textColor,
          fontSize: 13.sp,
        ),
      );
    }
    final left = next.at.difference(controller.now.value);
    String two(int v) => v.toString().padLeft(2, '0');
    final clock =
        '${two(left.inHours)}:${two(left.inMinutes % 60)}:'
        '${two(left.inSeconds % 60)}';
    return _card(
      Column(
        children: [
          _title(c, '${arabicDigits(day)} رمضان • بقي على ${next.label}'),
          SizedBox(height: 8.h),
          TextApp(
            text: clock,
            color: c.primaryColor,
            fontSize: 36.sp,
            fontWeight: FontWeight.bold,
          ),
        ],
      ),
    );
  }

  Widget _wird(ThemeColors c, int day) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(c, 'ورد اليوم'),
        for (final juz in controller.todayJuz)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.auto_stories_outlined, color: c.primaryColor),
            title: TextApp(
              text: 'الجزء ${arabicDigits(juz)}',
              color: c.textColor,
              fontSize: 14.sp,
            ),
            trailing: Icon(Icons.chevron_left, color: c.goldColor),
            onTap: () => controller.openWird(juz),
          ),
        if (day == 29)
          TextApp(
            text: 'إن كان الشهر ٢٩ يوماً فأتمم وِرد اليوم الثلاثين الليلة.',
            color: c.textColor.withValues(alpha: 0.6),
            fontSize: 11.sp,
          ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryContainerLight,
            foregroundColor: Colors.white,
          ),
          onPressed: controller.toggleToday,
          icon: Icon(
            controller.todayDone ? Icons.check_circle : Icons.circle_outlined,
          ),
          label: Text(controller.todayDone ? 'أتممت ورد اليوم' : 'أتممته'),
        ),
        SizedBox(height: 8.h),
        LinearProgressIndicator(
          value: controller.done.length / 30,
          color: c.goldColor,
          backgroundColor: c.goldColor.withValues(alpha: 0.18),
        ),
        SizedBox(height: 4.h),
        TextApp(
          text: 'أتممت ${arabicDigits(controller.done.length)} من ٣٠ يوماً',
          color: c.textColor.withValues(alpha: 0.6),
          fontSize: 11.sp,
        ),
      ],
    ),
  );

  Widget _chips(
    ThemeColors c,
    Map<int, String> options,
    int selected,
    void Function(int) onSelected,
  ) => Wrap(
    spacing: 8.w,
    children: [
      for (final e in options.entries)
        ChoiceChip(
          label: Text(e.value),
          selected: e.key == selected,
          selectedColor: AppColors.primaryContainerLight,
          checkmarkColor: Colors.white,
          labelStyle: TextStyle(
            color: e.key == selected ? Colors.white : c.textColor,
          ),
          onSelected: (_) => onSelected(e.key),
        ),
    ],
  );

  Widget _suhoor(ThemeColors c) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(c, 'تذكير السحور (قبل الفجر)'),
        SizedBox(height: 8.h),
        _chips(
          c,
          const {
            0: 'متوقف',
            30: '٣٠ دقيقة',
            45: '٤٥ دقيقة',
            60: 'ساعة',
            90: 'ساعة ونصف',
          },
          controller.suhoorMinutes.value,
          controller.setSuhoor,
        ),
      ],
    ),
  );

  Widget _khatma(ThemeColors c) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(c, 'ختمات الشهر'),
        SizedBox(height: 8.h),
        _chips(
          c,
          const {1: 'ختمة', 2: 'ختمتان', 3: 'ثلاث'},
          controller.khatmas.value,
          controller.setKhatmas,
        ),
      ],
    ),
  );

  Widget _duas(ThemeColors c) {
    Widget dua(String when, String text, String source) => Padding(
      padding: EdgeInsets.only(top: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextApp(
            text: when,
            color: c.primaryColor,
            fontSize: 12.sp,
            fontWeight: FontWeight.bold,
          ),
          TextApp(text: text, color: c.textColor, fontSize: 15.sp),
          TextApp(
            text: source,
            color: c.textColor.withValues(alpha: 0.55),
            fontSize: 11.sp,
          ),
        ],
      ),
    );
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(c, 'من أدعية رمضان'),
          dua(
            'عند الإفطار',
            'ذَهَبَ الظَّمَأُ، وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ',
            'رواه أبو داود (٢٣٥٧) وحسّنه الألباني',
          ),
          dua(
            'ليلة القدر',
            'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
            'رواه الترمذي (٣٥١٣) وقال: حسن صحيح',
          ),
        ],
      ),
    );
  }

  Widget _offset(ThemeColors c) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(c, 'تعديل التاريخ الهجري'),
        TextApp(
          text: 'إن خالف بلدك الحساب فقدّم أو أخّر يوماً.',
          color: c.textColor.withValues(alpha: 0.6),
          fontSize: 11.sp,
        ),
        SizedBox(height: 8.h),
        _chips(
          c,
          const {-2: '-٢', -1: '-١', 0: '٠', 1: '+١', 2: '+٢'},
          controller.offset.value,
          controller.setOffset,
        ),
      ],
    ),
  );
}
