import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/services/mutashabihat_quiz.dart';
import 'package:murattel_qoraan_app/screens/hifz_practice_screen/controller/hifz_practice_controller.dart';

class MutashabihatController extends GetxController {
  final questions = <MutashabihQuestion>[].obs;
  final current = 0.obs;
  final score = 0.obs;
  final answered = (-1).obs;
  final isLoading = true.obs;
  final failed = false.obs;

  List<dynamic>? _surahs;
  List<MutashabihPair>? _pairs;

  bool get finished =>
      questions.isNotEmpty && current.value >= questions.length;

  @override
  void onInit() {
    super.onInit();
    start();
  }

  Future<void> start() async {
    isLoading.value = true;
    failed.value = false;
    questions.clear();
    current.value = 0;
    score.value = 0;
    answered.value = -1;
    try {
      _surahs ??=
          jsonDecode(await rootBundle.loadString('assets/quran.json'))
              as List<dynamic>;
      _pairs ??= [
        for (final p
            in jsonDecode(
                  await rootBundle.loadString('assets/mutashabihat.json'),
                )
                as List)
          MutashabihPair.fromJson(p as List),
      ];
      final built = MutashabihatQuiz.build(_surahs!, _pairs!);
      if (built.isEmpty) {
        failed.value = true;
      } else {
        questions.assignAll(built);
      }
    } catch (e) {
      debugPrint('Mutashabihat: فشل التحميل: $e');
      failed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void answer(int option) {
    if (answered.value != -1 || finished) return;
    answered.value = option;
    recordStreakActivity();
    if (option == questions[current.value].correctIndex) score.value++;
  }

  void next() {
    answered.value = -1;
    current.value++;
  }
}
