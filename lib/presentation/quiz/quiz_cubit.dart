import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/country_repository.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../../domain/services/quiz_generator.dart';

enum QuizStatus { loading, inProgress, finished, failure }

class QuizState extends Equatable {
  const QuizState({
    this.status = QuizStatus.loading,
    this.questions = const [],
    this.index = 0,
    this.selectedIndex,
    this.correctCount = 0,
    this.error,
  });

  final QuizStatus status;
  final List<QuizQuestion> questions;
  final int index;

  /// Выбранный вариант текущего вопроса; null — ещё не ответили.
  final int? selectedIndex;
  final int correctCount;

  /// Текст ошибки. null при status == failure значит «мало стран для викторины».
  final String? error;

  QuizQuestion? get current => index < questions.length ? questions[index] : null;
  bool get isAnswered => selectedIndex != null;
  bool get isLast => index == questions.length - 1;
  bool get lastAnswerCorrect => isAnswered && selectedIndex == current?.correctIndex;
  int get percent => questions.isEmpty ? 0 : (correctCount * 100 / questions.length).round();

  QuizState copyWith({
    QuizStatus? status,
    List<QuizQuestion>? questions,
    int? index,
    int? Function()? selectedIndex,
    int? correctCount,
    String? error,
  }) =>
      QuizState(
        status: status ?? this.status,
        questions: questions ?? this.questions,
        index: index ?? this.index,
        selectedIndex: selectedIndex != null ? selectedIndex() : this.selectedIndex,
        correctCount: correctCount ?? this.correctCount,
        error: error ?? this.error,
      );

  @override
  List<Object?> get props => [status, questions, index, selectedIndex, correctCount, error];
}

/// Ход викторины: вопросы → ответы → итог (сохраняется в историю).
class QuizCubit extends Cubit<QuizState> {
  QuizCubit({
    required CountryRepository countries,
    required QuizRepository quiz,
    required QuizGenerator generator,
    DateTime Function()? clock,
  })  : _countries = countries,
        _quiz = quiz,
        _generator = generator,
        _clock = clock ?? DateTime.now,
        super(const QuizState());

  final CountryRepository _countries;
  final QuizRepository _quiz;
  final QuizGenerator _generator;
  final DateTime Function() _clock;
  QuizConfig _config = const QuizConfig();

  Future<void> start(QuizConfig config) async {
    _config = config;
    emit(const QuizState());
    try {
      final all = await _countries.getAllCountries();
      final questions = _generator.generate(countries: all.countries, config: config);
      if (questions.isEmpty) {
        emit(const QuizState(status: QuizStatus.failure));
        return;
      }
      emit(QuizState(status: QuizStatus.inProgress, questions: questions));
    } on Failure catch (e) {
      emit(QuizState(status: QuizStatus.failure, error: e.message));
    }
  }

  void answer(int optionIndex) {
    final question = state.current;
    if (state.status != QuizStatus.inProgress || state.isAnswered || question == null) return;
    final correct = optionIndex == question.correctIndex;
    emit(state.copyWith(
      selectedIndex: () => optionIndex,
      correctCount: state.correctCount + (correct ? 1 : 0),
    ));
  }

  Future<void> next() async {
    if (!state.isAnswered) return;
    if (!state.isLast) {
      emit(state.copyWith(index: state.index + 1, selectedIndex: () => null));
      return;
    }
    await _quiz.saveResult(QuizResult(
      type: _config.type,
      region: _config.region,
      total: state.questions.length,
      correct: state.correctCount,
      finishedAt: _clock(),
    ));
    emit(state.copyWith(status: QuizStatus.finished));
  }

  Future<void> restart() => start(_config);
}
