import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/data/gaza_aid_data.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// صفحة توجّه المستخدم إلى مواقع جهات الإغاثة الرسمية. لا دفع داخل التطبيق.
class GazaAidView extends StatelessWidget {
  const GazaAidView({super.key});

  Future<void> _open(String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) {
      Get.snackbar('مرتل القرآن', 'تعذّر فتح الرابط، حاول لاحقاً.');
    }
  }

  void _confirmOpen(AidOrg org) {
    Get.defaultDialog(
      title: org.name,
      middleText:
          'سيُفتح الموقع الرسمي للجهة في المتصفح، ويتم التبرع هناك مباشرة. '
          'تطبيق مرتل القرآن لا يجمع ولا يستلم أي أموال.',
      textConfirm: 'متابعة',
      textCancel: 'إلغاء',
      onConfirm: () {
        Get.back();
        _open(org.url);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: TextApp(
          text: 'ساهم في دعم غزة',
          color: c.primaryColor,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              color: const Color(0xFF064E3B),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Row(
              children: [
                Icon(Icons.volunteer_activism, color: c.goldColor, size: 32.r),
                SizedBox(width: 14.w),
                Expanded(
                  child: TextApp(
                    text:
                        'اختر جهة إغاثة موثوقة وتبرّع عبر موقعها الرسمي. '
                        'التطبيق لا يجمع أي أموال ولا يطّلع على بيانات تبرعك.',
                    color: Colors.white,
                    fontSize: 13.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),
          for (final cat in AidCategory.values)
            if (kGazaAidOrgs.any((o) => o.category == cat)) ...[
              TextApp(
                text: cat.title,
                color: c.primaryColor,
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
              SizedBox(height: 2.h),
              TextApp(
                text: cat.subtitle,
                color: c.textColor.withValues(alpha: 0.65),
                fontSize: 12.sp,
              ),
              SizedBox(height: 10.h),
              for (final org in kGazaAidOrgs.where((o) => o.category == cat))
                Container(
                  margin: EdgeInsets.only(bottom: 12.h),
                  decoration: BoxDecoration(
                    color: c.cardBackgroundColor,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: c.outlineColor),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 6.h,
                    ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _confirmOpen(org);
                    },
                    title: TextApp(
                      text: org.name,
                      color: c.textColor,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                    ),
                    subtitle: Padding(
                      padding: EdgeInsets.only(top: 4.h),
                      child: TextApp(
                        text: org.description,
                        color: c.textColor.withValues(alpha: 0.7),
                        fontSize: 12.sp,
                      ),
                    ),
                    trailing: Icon(Icons.open_in_new, color: c.goldColor),
                  ),
                ),

              SizedBox(height: 12.h),
            ],
        ],
      ),
    );
  }
}
