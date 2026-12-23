import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/models/reciter.dart';
import 'package:murattel_qoraan_app/core/services/audio_download_service.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';
import 'package:murattel_qoraan_app/core/services/streak_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/screens/home_screen/controller/home_controller.dart';

/// المصحف بالصفحات: التقليب، والتلاوة، والتحميل، والعلامات، وآخر موضع.
///
/// وسائط المسار: رقم صفحة، أو خريطة
/// `{id, initialAyahIndex, autoPlay, autoDownload}` لفتح سورة وآية.
class MushafPageController extends GetxController {
  static const _lastPageKey = 'mushaf_last_page';
  static const _favoritesKey = 'mushaf_favorites_list';
  static const zoomKey = 'mushaf_zoom';
  static const double minZoom = 0.8, maxZoom = 2.2;

  /// حجم خط الصفحة نسبةً إلى ما يملأ الإطار (فوق ١ تُمرَّر الصفحة).
  final RxDouble zoom = 1.0.obs;

  /// إصبعان على الشاشة: يتوقف التقليب أثناء التكبير.
  final RxBool pinching = false.obs;
  final Map<int, Offset> _pointers = {};
  double _startDistance = 0;
  double _startZoom = 1;

  final AudioController audio = Get.find<AudioController>();
  final AppStorage _storage = Get.find<AppStorage>();

  final RxBool isLoading = true.obs;
  final RxBool loadFailed = false.obs;
  final RxBool chromeVisible = true.obs;
  final RxInt page = 1.obs;

  /// السورة التي تعمل عليها أزرار الشريط (التلاوة والتحميل).
  final RxInt surahId = 1.obs;

  /// الآية التي فُتح المصحف عليها أو اختارها المستخدم (تُظلَّل).
  final Rxn<PageAyah> selected = Rxn<PageAyah>();

  final RxList<String> favorites = <String>[].obs;
  final Rx<SurahDownloadState> downloadState =
      SurahDownloadState.notDownloaded.obs;
  final RxBool isDownloading = false.obs;
  final RxDouble downloadProgress = 0.0.obs;

  PageController pages = PageController();
  List<dynamic> _surahs = const [];
  final Map<int, MushafPage> _cache = {};
  Worker? _follow;

  /// طلبات المسار، تُنفَّذ مرة واحدة بعد تحميل المصحف.
  int? _initialSurah;
  int? _initialAyah;
  bool _autoPlay = false;
  bool _autoDownload = false;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is int) {
      page.value = args.clamp(1, kMushafPageCount);
    } else if (args is Map) {
      _initialSurah = args['id'] as int?;
      final index = args['initialAyahIndex'] as int? ?? -1;
      if (index >= 0) _initialAyah = index + 1;
      _autoPlay = args['autoPlay'] == true;
      _autoDownload = args['autoDownload'] == true;
    } else {
      page.value = (_storage.getInt(_lastPageKey) ?? 1).clamp(
        1,
        kMushafPageCount,
      );
    }
    zoom.value = (_storage.getDouble(zoomKey) ?? 1).clamp(minZoom, maxZoom);
    favorites.assignAll(_storage.getStringList(_favoritesKey) ?? []);
  }

  @override
  void onReady() {
    super.onReady();
    load();
  }

  @override
  void onClose() {
    _follow?.dispose();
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
      isLoading.value = false;
      return;
    }
    _openRequested();
    pages.dispose();
    pages = PageController(initialPage: page.value - 1);
    isLoading.value = false;
    _follow ??= ever(audio.playingAyahIndex, (_) => _followPlayback());
    await refreshDownloadState();
    if (_autoDownload && downloadState.value != SurahDownloadState.downloaded) {
      unawaited(download());
    }
    if (_autoPlay) unawaited(playAyah(surahId.value, _initialAyah ?? 1));
    _autoPlay = _autoDownload = false;
  }

  /// فتح السورة المطلوبة: على الآية المحددة، وإلا موضع آخر قراءة فيها.
  void _openRequested() {
    final id = _initialSurah;
    if (id == null) {
      surahId.value = pageAt(page.value).blocks.first.surahId;
      return;
    }
    surahId.value = id;
    var ayah = _initialAyah;
    if (ayah == null && _storage.getInt('bookmark_surah_id') == id) {
      final saved = (_storage.getInt('bookmark_ayah_index') ?? -1) + 1;
      if (saved > 0) ayah = saved;
    }
    page.value = pageOf(id, ayah ?? 1);
    if (ayah != null) selected.value = _find(id, ayah);
    _initialSurah = null;
  }

  int pageOf(int surah, int ayah) {
    final ayahs = _surahs[surah - 1]['ayahs'] as List;
    return ayahs[(ayah - 1).clamp(0, ayahs.length - 1)]['page'] as int;
  }

  PageAyah? _find(int surah, int ayah) {
    for (final block in pageAt(pageOf(surah, ayah)).blocks) {
      for (final a in block.ayahs) {
        if (a.surahId == surah && a.ayah == ayah) return a;
      }
    }
    return null;
  }

  MushafPage pageAt(int number) =>
      _cache.putIfAbsent(number, () => buildMushafPage(_surahs, number));

  String surahName(int id) => _surahs[id - 1]['name'] as String;

  String translationOf(PageAyah a) =>
      (_surahs[a.surahId - 1]['ayahs'] as List)[a.ayah - 1]['enText']
          as String? ??
      '';

  void onPageChanged(int index) {
    page.value = index + 1;
    _storage.setInt(_lastPageKey, page.value);
    final current = pageAt(page.value);
    // تبقى السورة المختارة إن كانت في الصفحة، وإلا أول سورة فيها
    if (!current.blocks.any((b) => b.surahId == surahId.value)) {
      surahId.value = current.blocks.first.surahId;
      refreshDownloadState();
    }
    if (playingAyah == null) {
      _saveLastRead(current.blocks.first.ayahs.first);
    }
  }

  void jumpTo(int number) =>
      pages.jumpToPage(number.clamp(1, kMushafPageCount) - 1);

  void toggleChrome() => chromeVisible.toggle();

  // ── التكبير ──

  void setZoom(double value) {
    // خطوات ٠٫٠٥ حتى لا تُعاد حسابات الصفحة مع كل حركة صغيرة
    final next = ((value * 20).round() / 20).clamp(minZoom, maxZoom);
    if (next == zoom.value) return;
    zoom.value = next;
    _storage.setDouble(zoomKey, next);
  }

  void pointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _startDistance = _distance;
      _startZoom = zoom.value;
      pinching.value = true;
    }
  }

  void pointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2 && _startDistance > 0) {
      setZoom(_startZoom * _distance / _startDistance);
    }
  }

  void pointerUp(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_pointers.length < 2) pinching.value = false;
  }

  double get _distance =>
      (_pointers.values.first - _pointers.values.last).distance;

  /// اختيار آية (ضغط مطوّل أو تلاوة): تُحسب مقروءة ويُحفظ موضعها.
  void select(PageAyah ayah) {
    selected.value = ayah;
    if (surahId.value != ayah.surahId) {
      surahId.value = ayah.surahId;
      refreshDownloadState();
    }
    _trackRead(ayah);
  }

  void _saveLastRead(PageAyah ayah) {
    _storage.setInt('bookmark_surah_id', ayah.surahId);
    _storage.setString('bookmark_surah_name', surahName(ayah.surahId));
    _storage.setInt('bookmark_ayah_index', ayah.ayah - 1);
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().refreshData();
    }
  }

  void _trackRead(PageAyah ayah) {
    final today = DateTime.now().toIso8601String().split('T').first;
    final listKey = 'unique_verses_read_list_$today';
    final list = _storage.getStringList(listKey) ?? [];
    final global =
        (_surahs[ayah.surahId - 1]['ayahs'] as List)[ayah.ayah - 1]['number'];
    final id = '${ayah.surahId}-$global';
    if (!list.contains(id)) {
      list.add(id);
      _storage.setStringList(listKey, list);
      _storage.setInt('verses_read_$today', list.length);
      _storage.setInt(
        'total_verses_read',
        (_storage.getInt('total_verses_read') ?? 0) + 1,
      );
      StreakService(_storage).record(DateTime.parse(today));
    }
    _saveLastRead(ayah);
  }

  // ── العلامات ──

  String _favoriteKey(PageAyah a) => '${a.surahId}-${a.ayah - 1}';

  bool isFavorite(PageAyah a) => favorites.contains(_favoriteKey(a));

  Future<void> toggleFavorite(PageAyah a) async {
    final key = _favoriteKey(a);
    if (!favorites.remove(key)) {
      favorites.add(key);
      await _storage.setString('surah_name_${a.surahId}', surahName(a.surahId));
    }
    await _storage.setStringList(_favoritesKey, favorites.toList());
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().refreshData();
    }
  }

  // ── التلاوة ──

  bool get _isSurahPlayer =>
      audio.playingSelectionKey.value.isEmpty && audio.playingSurahId.value > 0;

  /// الآية المسموعة الآن (null لقرّاء السورة الكاملة).
  PageAyah? get playingAyah {
    final index = audio.playingAyahIndex.value;
    final playing = audio.isPlaying.value;
    if (!_isSurahPlayer || index < 0 || !playing || _surahs.isEmpty) {
      return null;
    }
    return _find(audio.playingSurahId.value, index + 1);
  }

  /// تقليب الصفحة مع التلاوة.
  void _followPlayback() {
    final ayah = playingAyah;
    if (ayah == null) return;
    final target = pageOf(ayah.surahId, ayah.ayah);
    if (target != page.value && pages.hasClients) {
      pages.animateToPage(
        target - 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
    select(ayah);
  }

  Future<void> playAyah(int surah, int ayah) async {
    try {
      await audio.setupPlaylist(
        surah,
        surahName(surah),
        _surahs[surah - 1]['ayahs'] as List,
      );
      await audio.playAyah(ayah - 1);
    } catch (e) {
      debugPrint('Mushaf: فشل التشغيل: $e');
      Get.snackbar(
        'مرتل القرآن',
        'تعذر تشغيل التلاوة، تحقق من اتصالك بالإنترنت.',
      );
    }
  }

  /// زر التشغيل: يوقف مؤقتاً أو يكمل، وإلا يبدأ من أول آية ظاهرة.
  Future<void> togglePlay() async {
    if (_isSurahPlayer && audio.playingSurahId.value == surahId.value) {
      await audio.togglePlayPause();
      return;
    }
    final block = pageAt(
      page.value,
    ).blocks.firstWhere((b) => b.surahId == surahId.value);
    await playAyah(surahId.value, block.ayahs.first.ayah);
  }

  // ── التحميل ──

  Reciter get _reciter => Reciters.selected(_storage);

  Future<void> refreshDownloadState() async {
    final id = surahId.value;
    try {
      final names = await AudioDownloadService.existingFileNames(_reciter);
      if (id != surahId.value) return;
      downloadState.value = AudioDownloadService.surahState(
        _reciter,
        id,
        names,
      );
    } catch (e) {
      debugPrint('Mushaf: تعذر فحص التحميل: $e');
    }
  }

  Future<void> download() async {
    if (isDownloading.value) return;
    final id = surahId.value;
    isDownloading.value = true;
    downloadProgress.value = 0;
    try {
      final done = await AudioDownloadService.downloadSurah(
        _reciter,
        id,
        onProgress: (p) => downloadProgress.value = p,
        isCancelled: () => isClosed,
      );
      if (done) {
        Get.snackbar('مرتل القرآن', 'تم تحميل ${surahName(id)}.');
        await audio.forceRebuildPlaylist();
      }
    } catch (e) {
      debugPrint('Mushaf: فشل التحميل: $e');
      Get.snackbar(
        'مرتل القرآن',
        'تعذر تحميل السورة، تحقق من اتصالك بالإنترنت.',
      );
    } finally {
      isDownloading.value = false;
      await refreshDownloadState();
    }
  }

  Future<void> deleteDownload() async {
    await AudioDownloadService.deleteSurah(_reciter, surahId.value);
    await audio.forceRebuildPlaylist();
    await refreshDownloadState();
  }
}
