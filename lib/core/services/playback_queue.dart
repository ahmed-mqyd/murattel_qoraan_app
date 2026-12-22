import 'dart:math';

/// وضع التكرار في «مكتبتي».
enum RepeatScope {
  /// مرّة واحدة على القائمة ثم توقف
  none,

  /// إعادة السورة الحالية وحدها (بعدد المرات المحدد أو بلا نهاية)
  current,

  /// القائمة كلها من جديد بلا نهاية
  all,
}

/// منطق طابور التشغيل (بلا صوت، قابل للاختبار).
///
/// [timesEach] عدد مرات تشغيل كل سورة قبل الانتقال، و[infinite] بلا نهاية.
class PlaybackQueue {
  PlaybackQueue({
    required this.length,
    int start = 0,
    this.scope = RepeatScope.all,
    this.timesEach = 1,
    bool shuffle = false,
    Random? random,
  }) : _random = random ?? Random(),
       _shuffle = shuffle {
    _buildOrder(start);
  }

  /// قيمة [timesEach] التي تعني بلا نهاية (مع [RepeatScope.current]).
  static const int infinite = 0;

  final int length;
  RepeatScope scope;
  int timesEach;
  final Random _random;
  bool _shuffle;

  late List<int> _order;
  int _position = 0;
  int _played = 1;

  bool get shuffle => _shuffle;

  /// فهرس العنصر الحالي في القائمة الأصلية.
  int get current => _order[_position];

  /// رقم مرة التشغيل الحالية للعنصر (يبدأ من ١).
  int get playCount => _played;

  void _buildOrder(int start) {
    final all = List<int>.generate(length, (i) => i);
    if (_shuffle) {
      all.remove(start);
      all.shuffle(_random);
      all.insert(0, start);
      _order = all;
      _position = 0;
    } else {
      _order = all;
      _position = length == 0 ? 0 : start.clamp(0, length - 1);
    }
  }

  set shuffle(bool value) {
    if (value == _shuffle) return;
    final keep = current;
    _shuffle = value;
    _buildOrder(keep);
  }

  /// يُستدعى عند انتهاء العنصر الحالي. يرجع فهرس التالي، أو null للتوقف.
  int? onCompleted() {
    if (length == 0) return null;
    if (scope == RepeatScope.current) {
      if (timesEach == infinite || _played < timesEach) {
        _played++;
        return current;
      }
      return null;
    }
    if (timesEach != infinite && _played < timesEach) {
      _played++;
      return current;
    }
    return _advance(wrap: scope == RepeatScope.all);
  }

  /// زر «التالي»: ينتقل دائماً ويلتف في آخر القائمة.
  int next() => _advance(wrap: true)!;

  /// زر «السابق».
  int previous() {
    _position = (_position - 1 + length) % length;
    _played = 1;
    return current;
  }

  int? _advance({required bool wrap}) {
    if (_position + 1 >= length) {
      if (!wrap) return null;
      _position = 0;
    } else {
      _position++;
    }
    _played = 1;
    return current;
  }
}
