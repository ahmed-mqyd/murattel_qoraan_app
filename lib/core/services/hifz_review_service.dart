import 'dart:convert';

import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

import '../models/hifz_review_item.dart';

/// حفظ مقاطع المراجعة محلياً (بيانات غير حساسة فتكفي AppStorage).
class HifzReviewService {
  HifzReviewService(this._prefs);

  static const String _key = 'hifz_review_items';

  final AppStorage _prefs;

  List<HifzReviewItem> load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => HifzReviewItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      // بيانات تالفة: نبدأ من قائمة فارغة بدل إسقاط الشاشة
      return [];
    }
  }

  Future<void> save(List<HifzReviewItem> items) {
    return _prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}
