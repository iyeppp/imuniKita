import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/quiz_score_model.dart';

/// Sumber data lokal skor kuis via Hive CE.
class QuizScoreLocalDatasource {
  const QuizScoreLocalDatasource();

  Future<Box<QuizScoreModel>> _openBox() =>
      Hive.openBox<QuizScoreModel>(AppConstants.educationQuizScoresBox);

  Future<Map<String, QuizScoreModel>> getAll() async {
    final box = await _openBox();
    return {for (final skor in box.values) skor.quizId: skor};
  }

  Future<QuizScoreModel?> getById(String quizId) async {
    final box = await _openBox();
    return box.get(quizId);
  }

  Future<void> put(QuizScoreModel model) async {
    final box = await _openBox();
    await box.put(model.quizId, model);
  }

  /// Hapus cache skor lokal saat logout agar tidak terbawa ke akun lain.
  Future<void> clearAll() async {
    final box = await _openBox();
    await box.clear();
  }
}
