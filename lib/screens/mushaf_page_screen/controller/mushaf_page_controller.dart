import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/data/azkar_library_data.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

class MushafPageController extends GetxController {
  static const _lastPageKey = 'mushaf_last_page';
  static const _selectionPrefix = 'mushaf_page_';

  final AudioController audio = Get.find<AudioController>();
  final AppStorage _storage = Get.find<AppStorage>();

  final RxBool isLoading = true.obs;
  final RxBool loadFailed = false.obs;
  final RxBool chromeVisible = true.obs;
  final RxInt page = 1.obs;

  late final PageController pages;
  List<dynamic> _surahs = const [];
  final Map<int, MushafPage> _cache = {};

  /// الآيات التي يشغّلها هذا العرض حالياً، بترتيب قائمة التشغيل.
  List<PageAyah> _playing = const [];

  @override
  void onInit() {
    super.onInit();
    final requested = Get.arguments;
    page.value =
        (requested is int ? requested : _storage.getInt(_lastPageKey) ?? 1)
            .clamp(1, kMushafPageCount);
    pages = PageController(initialPage: page.value - 1);
  }

  @override
  void onReady() {
    super.onReady();
    load();
  }

  @override
  void onClose() {
    pages.dispose();
    super.onClose();
  }

  Future<void> load() async {
    isLoading.value = true;
    loadFailed.value = false;
    try {
      _surahs =
          jsonDecode(await rootBundle.loadString('assets/quran.json'))
              as List<dynamic>;
    } catch (e) {
      debugPrint('Mushaf: تعذر تحميل المصحف: $e');
      loadFailed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  MushafPage pageAt(int number) =>
      _cache.putIfAbsent(number, () => buildMushafPage(_surahs, number));

  void onPageChanged(int index) {
    page.value = index + 1;
    _storage.setInt(_lastPageKey, page.value);
  }

  void toggleChrome() => chromeVisible.toggle();

  /// الآية المسموعة الآن إن كان التشغيل من هذا العرض (تقرأ قيماً تفاعلية).
  PageAyah? get playingAyah {
    final key = audio.playingSelectionKey.value;
    final index = audio.playingAyahIndex.value;
    if (!key.startsWith(_selectionPrefix) ||
        index < 0 ||
        index >= _playing.length) {
      return null;
    }
    return _playing[index];
  }

  bool get isPlayingHere =>
      audio.playingSelectionKey.value.startsWith(_selectionPrefix);

  /// الاستماع من [from] إلى آخر الصفحة.
  Future<void> playFrom(int pageNumber, PageAyah from) async {
    final all = [for (final b in pageAt(pageNumber).blocks) ...b.ayahs];
    _playing = all.sublist(all.indexOf(from));
    await audio.playAyahSelection(
      selectionKey: '$_selectionPrefix$pageNumber',
      albumTitle: 'صفحة $pageNumber',
      ayahs: [for (final a in _playing) AyahRef(a.surahId, a.ayah)],
    );
  }

  Future<void> stop() => audio.stopSelection();
}
