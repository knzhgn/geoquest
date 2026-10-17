import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

/// История викторин на экране выбора викторины.
class QuizHistoryCubit extends Cubit<List<QuizResult>> {
  QuizHistoryCubit(this._repository) : super(const []);

  final QuizRepository _repository;

  void load() => emit(_repository.getHistory());
}
