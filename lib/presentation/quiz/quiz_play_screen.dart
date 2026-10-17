import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/flag_image.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/country.dart';
import '../../domain/entities/quiz.dart';
import 'quiz_cubit.dart';

/// Экран игры. Открывается поверх нижней панели (корневой навигатор).
class QuizPlayScreen extends StatelessWidget {
  const QuizPlayScreen({super.key, required this.config});

  final QuizConfig config;

  Future<void> _confirmExit(BuildContext context) async {
    final s = context.sRead;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.exitQuizTitle),
        content: Text(s.exitQuizBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.stay),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.leave),
          ),
        ],
      ),
    );
    if (leave == true && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return BlocBuilder<QuizCubit, QuizState>(
      builder: (context, state) {
        final inProgress = state.status == QuizStatus.inProgress;
        return PopScope(
          // Во время игры случайный «назад» не должен терять прогресс.
          canPop: !inProgress,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmExit(context);
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(s.quizTypeName(config.type)),
              bottom: inProgress
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(4),
                      child: LinearProgressIndicator(
                        value: (state.index + (state.isAnswered ? 1 : 0)) /
                            state.questions.length,
                      ),
                    )
                  : null,
            ),
            body: SafeArea(
              child: switch (state.status) {
                QuizStatus.loading => const LoadingView(),
                QuizStatus.failure => ErrorView(
                    message: state.error ?? s.notEnoughCountries,
                    onRetry: state.error == null
                        ? null
                        : () => context.read<QuizCubit>().restart(),
                  ),
                QuizStatus.inProgress => _QuestionView(state: state, type: config.type),
                QuizStatus.finished => _ResultView(state: state),
              },
            ),
          ),
        );
      },
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.state, required this.type});

  final QuizState state;
  final QuizType type;

  void _answer(BuildContext context, int index) {
    final cubit = context.read<QuizCubit>();
    if (cubit.state.isAnswered) return;
    final correct = index == state.current!.correctIndex;
    // Тактильный отклик: лёгкий — верно, сильный — ошибка.
    if (correct) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
    cubit.answer(index);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final question = state.current!;
    final prompt = _Prompt(question: question, type: type, state: state);

    final options = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionButton(
              key: Key('quiz_option_$i'),
              label: _optionLabel(question.options[i], type, s.languageCode),
              status: _statusOf(i),
              onPressed: () => _answer(context, i),
            ),
          ),
        if (state.isAnswered) ...[
          const SizedBox(height: 4),
          Text(
            state.lastAnswerCorrect
                ? s.correct
                : s.wrong(_optionLabel(question.answer, type, s.languageCode)),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: state.lastAnswerCorrect
                      ? QuizColors.correct(Theme.of(context).colorScheme)
                      : QuizColors.wrong(Theme.of(context).colorScheme),
                ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('quiz_next'),
            onPressed: () => context.read<QuizCubit>().next(),
            child: Text(state.isLast ? s.finish : s.next),
          ),
        ],
      ],
    );

    return OrientationBuilder(
      builder: (context, orientation) {
        if (orientation == Orientation.landscape) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: Center(child: prompt)),
                const SizedBox(width: 24),
                Expanded(child: SingleChildScrollView(child: options)),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [prompt, const SizedBox(height: 24), options],
              ),
            ),
          ),
        );
      },
    );
  }

  _OptionStatus _statusOf(int i) {
    if (!state.isAnswered) return _OptionStatus.idle;
    if (i == state.current!.correctIndex) return _OptionStatus.correct;
    if (i == state.selectedIndex) return _OptionStatus.wrong;
    return _OptionStatus.disabled;
  }

  static String _optionLabel(Country c, QuizType type, String lang) =>
      type == QuizType.countryToCapital ? (c.capital ?? '—') : c.displayName(lang);
}

class _Prompt extends StatelessWidget {
  const _Prompt({required this.question, required this.type, required this.state});

  final QuizQuestion question;
  final QuizType type;
  final QuizState state;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final answer = question.answer;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          s.questionOf(state.index + 1, state.questions.length),
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.outline),
        ),
        const SizedBox(height: 12),
        Text(
          type == QuizType.flagToCountry ? s.quizPrompt(type) : '${s.quizPrompt(type)}:',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        switch (type) {
          QuizType.flagToCountry => LayoutBuilder(
              builder: (context, c) => FlagImage(
                // Ключ по коду: при смене вопроса картинка точно перестраивается.
                key: ValueKey(answer.code),
                url: answer.flagUrl,
                width: c.maxWidth.clamp(120, 320).toDouble(),
                borderRadius: 12,
                fit: BoxFit.contain,
              ),
            ),
          QuizType.countryToCapital => Text(
              answer.displayName(s.languageCode),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
          QuizType.capitalToCountry => Text(
              answer.capital ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
        },
      ],
    );
  }
}

enum _OptionStatus { idle, correct, wrong, disabled }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    super.key,
    required this.label,
    required this.status,
    required this.onPressed,
  });

  final String label;
  final _OptionStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color? background, Color? foreground, IconData? icon) = switch (status) {
      _OptionStatus.idle => (null, null, null),
      _OptionStatus.correct => (QuizColors.correct(scheme), scheme.surface, Icons.check),
      _OptionStatus.wrong => (QuizColors.wrong(scheme), scheme.onError, Icons.close),
      _OptionStatus.disabled => (null, scheme.outline, null),
    };

    return OutlinedButton(
      onPressed: status == _OptionStatus.idle ? onPressed : () {},
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: background,
        foregroundColor: foreground,
        side: background == null ? null : BorderSide(color: background),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
          if (icon != null) Icon(icon),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.state});

  final QuizState state;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final percent = state.percent;
    final icon = percent >= 80
        ? Icons.emoji_events
        : percent >= 50
            ? Icons.thumb_up_alt_outlined
            : Icons.school_outlined;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(icon, size: 80, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(s.quizFinished, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('$percent%', textAlign: TextAlign.center, style: theme.textTheme.displayMedium),
              Text(
                s.score(state.correctCount, state.questions.length),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () => context.read<QuizCubit>().restart(),
                icon: const Icon(Icons.replay),
                label: Text(s.playAgain),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.pop(),
                child: Text(s.backToQuizzes),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
