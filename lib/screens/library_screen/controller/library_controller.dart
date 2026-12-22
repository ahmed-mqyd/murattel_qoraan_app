import 'dart:async';

import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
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
    _sub = _audio.audioPlayer.playerStateStream.listen(_onState);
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
        await _playCurrent();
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
    _sleepTimer?.cancel();
    super.onClose();
  }
}
