import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/services/backup_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:share_plus/share_plus.dart';

class BackupController extends GetxController {
  BackupService get _service => BackupService(Get.find<AppStorage>());

  final importError = RxnString();
  final isRestoring = false.obs;

  Future<void> share() async {
    await Share.share(
      _service.export(),
      subject: 'نسخة احتياطية — مرتل القرآن',
    );
  }

  Future<void> copy() async {
    await Clipboard.setData(ClipboardData(text: _service.export()));
    Get.snackbar(
      'مرتل القرآن',
      'نُسخت النسخة الاحتياطية. الصقها في ملاحظة أو رسالة لنفسك.',
    );
  }

  Future<String?> pasteFromClipboard() async =>
      (await Clipboard.getData(Clipboard.kTextPlain))?.text;

  /// يتحقق من النص ويعيد النتيجة دون كتابة شيء.
  BackupParseResult? preview(String text) {
    final result = BackupService.parse(text);
    importError.value = result.error;
    return result.isOk ? result : null;
  }

  Future<void> restore(BackupParseResult result) async {
    isRestoring.value = true;
    try {
      final n = await BackupService(Get.find<AppStorage>()).restore(result);
      Get.snackbar(
        'تمت الاستعادة',
        'استُعيد $n عنصراً. أغلق التطبيق وافتحه من جديد لتظهر كل البيانات.',
        duration: const Duration(seconds: 6),
      );
    } finally {
      isRestoring.value = false;
    }
  }
}
