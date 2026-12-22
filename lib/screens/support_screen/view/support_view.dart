import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/data/developer_support.dart';
import 'package:murattel_qoraan_app/core/data/gaza_aid_data.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/utils/app_links.dart';
import 'package:url_launcher/url_launcher.dart';

/// صفحة شفافة عن استمرار التطبيق: طرق الدعم غير المالية أولاً، ثم روابط الدعم
/// المالي إن وُجدت. لا حجب لأي ميزة، ولا ضغط على المستخدم.
class SupportView extends StatelessWidget {
  const SupportView({super.key});

  /// روابط دعم التطبيق (قسم «دعم التطبيق» في gaza_aid_data.dart).
  List<AidOrg> get _links =>
      kGazaAidOrgs.where((o) => o.category == AidCategory.app).toList();

  Future<void> _open(AidOrg link) async {
    Get.defaultDialog(
      title: link.name,
      middleText:
          'سيُفتح الرابط في المتصفح، ويتم الدعم هناك مباشرة. '
          'التطبيق نفسه لا يجمع ولا يستلم أي أموال.',
      textConfirm: 'متابعة',
      textCancel: 'إلغاء',
      onConfirm: () async {
        Get.back();
        final ok = await launchUrl(
          Uri.parse(link.url),
          mode: LaunchMode.externalApplication,
        );
        if (!ok) Get.snackbar('مرتل القرآن', 'تعذّر فتح الرابط، حاول لاحقاً.');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final links = _links;
    return Scaffold(
      backgroundColor: c.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: TextApp(
          text: 'ادعم استمرار التطبيق',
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextApp(
                  text: 'مرتل القرآن مجاني بلا إعلانات',
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
                SizedBox(height: 8.h),
                TextApp(
                  text:
                      'نعمل على تطويره وتحديثه ابتغاء الأجر، وكل الميزات متاحة للجميع '
                      'دون اشتراك. إن أفادك التطبيق وأحببت أن تعين على استمراره، '
                      'فهذه طرق الدعم، وأيسرها لا يكلّف مالاً.',
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13.sp,
                ),
              ],
            ),
          ),
          SizedBox(height: 18.h),
          TextApp(
            text: 'دعم بلا مال',
            color: c.primaryColor,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 10.h),
          _tile(
            c,
            Icons.share_rounded,
            'شارك التطبيق',
            'دلّ عليه أهلك وأصحابك، والدال على الخير كفاعله',
            shareApp,
          ),
          _tile(
            c,
            Icons.star_rounded,
            'قيّم التطبيق',
            'تقييمك يوصله لمن يحتاجه',
            rateApp,
          ),
          _tile(
            c,
            Icons.chat_outlined,
            'شاركنا ملاحظاتك',
            'اقتراح أو بلاغ عن خطأ عبر واتساب',
            contactDeveloper,
          ),
          _tile(
            c,
            Icons.favorite_border,
            'ادعُ لنا',
            'دعوة بظهر الغيب خير عون',
            () => Get.snackbar(
              'جزاك الله خيراً',
              'اللهم اغفر لمن أعان على نشر كتابك وارحمه وبارك له',
              snackPosition: SnackPosition.TOP,
            ),
          ),
          if (links.isNotEmpty) ...[
            SizedBox(height: 18.h),
            TextApp(
              text: 'دعم مالي (اختياري)',
              color: c.primaryColor,
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: 4.h),
            TextApp(
              text:
                  'يُصرف في تطوير التطبيق وصيانته. لا يفتح لك ميزة ولا يحجب عن غيرك شيئاً.',
              color: c.textColor.withValues(alpha: 0.65),
              fontSize: 12.sp,
            ),
            SizedBox(height: 10.h),
            for (final l in links)
              _tile(
                c,
                Icons.volunteer_activism,
                l.name,
                l.description,
                () => _open(l),
              ),
          ],
          if (kShowDeveloperWallet) ...[SizedBox(height: 18.h), _walletCard(c)],
          SizedBox(height: 18.h),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () => Get.toNamed(Routes.gazaAid),
              child: TextApp(
                text: 'أو ساهم في دعم غزة عبر جهات الإغاثة',
                color: c.goldColor,
                fontSize: 13.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyAddress() async {
    await Clipboard.setData(const ClipboardData(text: kDeveloperUsdtTrc20));
    Get.snackbar(
      'مرتل القرآن',
      'نُسخ العنوان. تأكد من اختيار شبكة TRC20 عند الإرسال.',
      snackPosition: SnackPosition.TOP,
    );
  }

  Widget _walletCard(ThemeColors c) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: c.cardBackgroundColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: c.outlineColor),
      ),
      child: Column(
        children: [
          TextApp(
            text: 'دعم المطوّر وذويه (اختياري)',
            color: c.primaryColor,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 6.h),
          TextApp(
            text:
                'يصل مباشرة إلى مطوّر التطبيق وذويه فقط. ليس تبرعاً لجهة خيرية '
                'ولا زكاة، ولا يفتح ميزة ولا يحجبها.',
            color: c.textColor.withValues(alpha: 0.75),
            fontSize: 12.sp,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 14.h),
          Container(
            color: Colors.white,
            padding: EdgeInsets.all(6.w),
            child: Image.asset(
              kDeveloperUsdtQrAsset,
              width: 180.w,
              height: 180.w,
              semanticLabel: 'رمز QR لعنوان USDT على شبكة TRC20',
            ),
          ),
          SizedBox(height: 12.h),
          TextApp(
            text: 'USDT — شبكة Tron (TRC20) فقط',
            color: c.textColor,
            fontSize: 14.sp,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 6.h),
          const SelectableText(
            kDeveloperUsdtTrc20,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8.h),
          FilledButton.icon(
            onPressed: _copyAddress,
            icon: const Icon(Icons.copy_rounded),
            label: const Text('نسخ العنوان'),
          ),
          SizedBox(height: 8.h),
          TextApp(
            text:
                'الإرسال على شبكة أخرى يؤدي إلى ضياع المبلغ ولا يمكن استرجاعه.',
            color: const Color(0xFFBA1A1A),
            fontSize: 11.sp,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _tile(
    ThemeColors c,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        color: c.cardBackgroundColor,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: c.outlineColor),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: c.goldColor),
        title: TextApp(
          text: title,
          color: c.textColor,
          fontSize: 14.sp,
          fontWeight: FontWeight.bold,
        ),
        subtitle: TextApp(
          text: subtitle,
          color: c.textColor.withValues(alpha: 0.65),
          fontSize: 12.sp,
        ),
      ),
    );
  }
}
