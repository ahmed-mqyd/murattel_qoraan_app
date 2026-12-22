import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/data/learn_methods_data.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

/// طرق الحفظ والفهم العميق مشفوعة بالتشجيع، مع زر لتطبيق كل طريقة في التطبيق.
class LearnMethodsView extends StatelessWidget {
  const LearnMethodsView({super.key});

  /// تشجيع اليوم يتبدل يومياً بحسب رقم اليوم في السنة.
  LearnEncouragement get _today {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    return kEncouragements[dayOfYear % kEncouragements.length];
  }

  void _go(String route) {
    // الرئيسية ضمن الشريط السفلي: نرجع إليها بدل فتح مسار جديد
    if (route == Routes.home) {
      Get.until((r) => r.isFirst);
    } else {
      Get.toNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final tip = _today;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: c.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: TextApp(
            text: 'طرق الحفظ والفهم',
            color: c.primaryColor,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
            onPressed: Get.back,
          ),
          bottom: TabBar(
            labelColor: c.goldColor,
            unselectedLabelColor: c.textColor.withValues(alpha: 0.6),
            indicatorColor: c.goldColor,
            tabs: const [
              Tab(text: 'الحفظ'),
              Tab(text: 'الفهم والتدبر'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              margin: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 4.h),
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: const Color(0xFF064E3B),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Column(
                children: [
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      tip.text,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        textStyle: TextStyle(
                          fontSize: 17.sp,
                          color: Colors.white,
                          height: 1.9,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  TextApp(
                    text: tip.source,
                    color: c.goldColor,
                    fontSize: 11.sp,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _list(c, kMemorizationMethods),
                  _list(c, kUnderstandingMethods),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(ThemeColors c, List<LearnMethod> methods) {
    return ListView(
      padding: EdgeInsets.all(20.w),
      children: [
        for (var i = 0; i < methods.length; i++)
          Container(
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: c.cardBackgroundColor,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: c.outlineColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 12.r,
                      backgroundColor: c.goldColor.withValues(alpha: 0.2),
                      child: TextApp(
                        text: '${i + 1}',
                        color: c.goldColor,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: TextApp(
                        text: methods[i].title,
                        color: c.primaryColor,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                TextApp(
                  text: methods[i].body,
                  color: c.textColor,
                  fontSize: 13.sp,
                ),
                if (methods[i].actionRoute != null) ...[
                  SizedBox(height: 10.h),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () => _go(methods[i].actionRoute!),
                      child: TextApp(
                        text: methods[i].actionLabel ?? 'طبّقها',
                        color: c.goldColor,
                        fontSize: 12.sp,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
