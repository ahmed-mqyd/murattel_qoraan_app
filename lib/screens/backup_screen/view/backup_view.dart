import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/backup_controller.dart';

/// نسخ احتياطي واستعادة لتقدّمك (ختمة، سلسلة، مراجعة، إعدادات).
class BackupView extends GetView<BackupController> {
  const BackupView({super.key});

  Future<void> _import() async {
    final textCtrl = TextEditingController(
      text: await controller.pasteFromClipboard() ?? '',
    );
    final text = await Get.dialog<String>(
      AlertDialog(
        title: const Text('استعادة نسخة'),
        content: TextField(
          controller: textCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'الصق نص النسخة الاحتياطية هنا',
          ),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Get.back(result: textCtrl.text),
            child: const Text('تحقق'),
          ),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;

    final result = controller.preview(text);
    if (result == null) {
      Get.snackbar(
        'مرتل القرآن',
        controller.importError.value ?? 'نسخة غير صالحة',
      );
      return;
    }
    final date = result.createdAt;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('تأكيد الاستعادة'),
        content: Text(
          'ستحلّ بيانات النسخة (${result.items.length} عنصراً'
          '${date == null ? '' : '، بتاريخ ${date.year}-${date.month}-${date.day}'}'
          ') محلّ ما يقابلها في هذا الجهاز. لا يمكن التراجع. متابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.restore(result);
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
          text: 'النسخ الاحتياطي',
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
          TextApp(
            text:
                'تقدّمك محفوظ على هذا الجهاز فقط. احفظ نسخة منه قبل تغيير الهاتف '
                'أو حذف التطبيق: الختمة والسلسلة والأوسمة ومراجعة الحفظ والإعدادات. '
                'لا يُرسَل شيء إلى أي خادم، والنسخة نص تحفظه أنت حيث شئت.',
            color: c.textColor.withValues(alpha: 0.75),
            fontSize: 13.sp,
          ),
          SizedBox(height: 18.h),
          _action(
            c,
            Icons.ios_share_rounded,
            'احفظ نسخة / أرسلها لنفسي',
            'يفتح قائمة المشاركة (واتساب، ملاحظات، بريد...)',
            controller.share,
          ),
          _action(
            c,
            Icons.copy_rounded,
            'انسخ النسخة إلى الحافظة',
            'ثم الصقها في ملاحظة أو رسالة',
            controller.copy,
          ),
          _action(
            c,
            Icons.restore_rounded,
            'استعد من نسخة',
            'الصق النص الذي حفظته سابقاً',
            _import,
          ),
          SizedBox(height: 12.h),
          TextApp(
            text:
                'لا تتضمن النسخة بيانات مؤقتة (نصوص محمّلة، مواقيت، موقعك)، فتُعاد '
                'تلقائياً. بعد الاستعادة أغلق التطبيق وافتحه من جديد.',
            color: c.textColor.withValues(alpha: 0.6),
            fontSize: 12.sp,
          ),
        ],
      ),
    );
  }

  Widget _action(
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
