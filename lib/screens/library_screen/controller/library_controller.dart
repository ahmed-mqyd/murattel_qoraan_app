import 'dart:async';

import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/services/assistant_parser.dart';
import 'package:murattel_qoraan_app/core/services/audio_download_service.dart';
import 'package:murattel_qoraan_app/core/services/library_scanner.dart';
import 'package:murattel_qoraan_app/core/services/playback_queue.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// «مكتبتي»: السور المحمّلة لكل القرّاء، ومشغّل بإعدادات تكرار وترتيب ومؤقت نوم.
class LibraryController extends GetxController {
  static const String audioKey = 'library';

  AudioController get _audio => Get.find<AudioController>();
  AppStorage get _storage => Get.find<AppStorage>();

  final tracks = <LibraryTrack>[].obs;
  final isLoading = true.obs;
  final currentKey = ''.obs;
  final playCount = 1.obs;

  final scope = RepeatScope.all.obs;
  final timesEach = 1.obs;
  final shuffle = false.obs;
  final speed = 1.0.obs;

  /// دقائق مؤقت النوم المختارة (0 = متوقف).
  final sleepMinutes = 0.obs;

  /// فاصل بالثواني بين تشغيل وآخر.
  final gapSeconds = 0.obs;
  final query = ''.obs;

  /// مفاتيح السور المحددة للحذف.
  final selected = <String>{}.obs;

  /// موضع الاستماع المحفوظ من المرة السابقة.
  final resume = Rxn<({String key, Duration position})>();

  StreamSubscription<Duration>? _positionSub;
  int _savedSecond = -1;

  PlaybackQueue? _queue;
  Timer? _sleepTimer;
  StreamSubscription<PlayerState>? _sub;
  bool _advancing = false;

  @override
  void onInit() {
    super.onInit();
    final s = _storage.getInt('library_scope');
    if (s != null && s >= 0 && s < RepeatScope.values.length) {
      scope.value = RepeatScope.values[s];
    }
    timesEach.value = _storage.getInt('library_times') ?? 1;
    shuffle.value = _storage.getBool('library_shuffle') ?? false;
    speed.value = _storage.getDouble('library_speed') ?? 1.0;
    gapSeconds.value = _storage.getInt('library_gap') ?? 0;
    final resumeKey = _storage.getString('library_resume_key');
    if (resumeKey != null) {
      resume.value = (
        key: resumeKey,
        position: Duration(
          seconds: _storage.getInt('library_resume_second') ?? 0,
        ),
      );
    }
    _sub = _audio.audioPlayer.playerStateStream.listen(_onState);
    _positionSub = _audio.audioPlayer.positionStream.listen(_savePosition);
  }

  @override
  void onReady() {
    super.onReady();
    refreshTracks();
  }

  Future<void> refreshTracks() async {
    isLoading.value = true;
    try {
      tracks.assignAll(await LibraryScanner.scan());
    } catch (e) {
      Get.log('فشل قراءة المكتبة: $e');
    } finally {
      isLoading.value = false;
    }
  }

  bool get isOwner => _audio.playingSelectionKey.value == audioKey;

  LibraryTrack? get currentTrack {
    for (final t in tracks) {
      if (t.key == currentKey.value) return t;
    }
    return null;
  }

  /// السور المطابقة للبحث (باسم السورة أو القارئ).
  List<LibraryTrack> get visibleTracks {
    final needle = AssistantParser.normalize(query.value);
    if (needle.isEmpty) return tracks;
    return tracks
        .where(
          (t) => AssistantParser.normalize(
            '${t.title} ${t.reciter.arabicName}',
          ).contains(needle),
        )
        .toList();
  }

  LibraryTrack? get resumeTrack {
    final key = resume.value?.key;
    for (final t in tracks) {
      if (t.key == key) return t;
    }
    return null;
  }

  Future<void> resumeLast() async {
    final saved = resume.value;
    final track = resumeTrack;
    if (saved == null || track == null) return;
    await playAt(tracks.indexOf(track));
    // موضع المقطع داخل السورة المؤلفة من آيات منفصلة لا يُحفظ، فنبدأ أولها
    if (track.files.length == 1) await _audio.audioPlayer.seek(saved.position);
  }

  void _savePosition(Duration position) {
    if (!isOwner || currentKey.value.isEmpty) return;
    final second = position.inSeconds;
    if (second % 5 != 0 || second == _savedSecond) return;
    _savedSecond = second;
    _storage.setString('library_resume_key', currentKey.value);
    _storage.setInt('library_resume_second', second);
    resume.value = (key: currentKey.value, position: position);
  }

  Future<void> setGap(int seconds) async {
    gapSeconds.value = seconds;
    await _storage.setInt('library_gap', seconds);
  }

  void toggleSelected(LibraryTrack track) {
    if (!selected.remove(track.key)) selected.add(track.key);
  }

  /// يحذف ملفات السور المحددة من الجهاز (يؤكد المستخدم قبل الاستدعاء).
  Future<void> deleteSelected() async {
    final doomed = tracks.where((t) => selected.contains(t.key)).toList();
    if (doomed.any((t) => t.key == currentKey.value)) await stop();
    _queue = null;
    for (final track in doomed) {
      try {
        await AudioDownloadService.deleteSurah(track.reciter, track.surahId);
      } catch (e) {
        Get.log('فشل حذف السورة: $e');
      }
    }
    selected.clear();
    await refreshTracks();
    await _audio.forceRebuildPlaylist();
  }

  Future<void> playAt(int index) async {
    _queue = PlaybackQueue(
      length: tracks.length,
      start: index,
      scope: scope.value,
      timesEach: timesEach.value,
      shuffle: shuffle.value,
    );
    await _playCurrent();
  }

  Future<void> _playCurrent() async {
    final q = _queue;
    if (q == null || q.length == 0) return;
    final track = tracks[q.current];
    currentKey.value = track.key;
    playCount.value = q.playCount;
    try {
      await _audio.playLocalFiles(
        selectionKey: audioKey,
        title: track.title,
        album: track.reciter.arabicName,
        paths: track.files,
        speed: speed.value,
      );
    } catch (_) {
      Get.snackbar(
        'مرتل القرآن',
        'تعذّر تشغيل السورة. قد تكون ملفاتها حُذفت؛ حدّث القائمة.',
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  Future<void> _onState(PlayerState state) async {
    if (state.processingState != ProcessingState.completed) return;
    if (!isOwner || _advancing) return;
    _advancing = true;
    try {
      final q = _queue;
      if (q?.onCompleted() == null) {
        await stop();
      } else {
        final finished = currentKey.value;
        await Future<void>.delayed(Duration(seconds: gapSeconds.value));
        // ربما أوقف المستخدم أو اختار غيرها أثناء الفاصل
        if (isOwner && currentKey.value == finished) await _playCurrent();
      }
    } finally {
      _advancing = false;
    }
  }

  Future<void> togglePlayPause() async {
    if (!isOwner) return;
    if (_audio.isPlaying.value) {
      await _audio.audioPlayer.pause();
    } else {
      await _audio.audioPlayer.play();
    }
  }

  Future<void> next() async {
    if (_queue == null || !isOwner) return;
    _queue!.next();
    await _playCurrent();
  }

  Future<void> previous() async {
    if (_queue == null || !isOwner) return;
    _queue!.previous();
    await _playCurrent();
  }

  Future<void> stop() async {
    currentKey.value = '';
    setSleep(0);
    if (isOwner) await _audio.stopSelection();
  }

  Future<void> setScope(RepeatScope value) async {
    scope.value = value;
    _queue?.scope = value;
    await _storage.setInt('library_scope', value.index);
  }

  Future<void> setTimesEach(int value) async {
    timesEach.value = value;
    _queue?.timesEach = value;
    await _storage.setInt('library_times', value);
  }

  Future<void> setShuffle(bool value) async {
    shuffle.value = value;
    _queue?.shuffle = value;
    await _storage.setBool('library_shuffle', value);
  }

  Future<void> setSpeed(double value) async {
    speed.value = value;
    if (isOwner) await _audio.audioPlayer.setSpeed(value);
    await _storage.setDouble('library_speed', value);
  }

  void setSleep(int minutes) {
    _sleepTimer?.cancel();
    sleepMinutes.value = minutes;
    if (minutes <= 0) return;
    _sleepTimer = Timer(Duration(minutes: minutes), () async {
      sleepMinutes.value = 0;
      if (isOwner) await _audio.audioPlayer.pause();
    });
  }

  @override
  void onClose() {
    _sub?.cancel();
    _positionSub?.cancel();
    _sleepTimer?.cancel();
    super.onClose();
  }
}
