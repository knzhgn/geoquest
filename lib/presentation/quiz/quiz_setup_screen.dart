import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/strings.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/countries_page.dart';
import '../../domain/entities/quiz.dart';
import '../settings/settings_provider.dart';
import 'quiz_history_cubit.dart';

/// Выбор викторины (тип вопросов и регион) и история результатов.
class QuizSetupScreen extends StatefulWidget {
  const QuizSetupScreen({super.key});

  @override
  State<QuizSetupScreen> createState() => _QuizSetupScreenState();
}

class _QuizSetupScreenState extends State<QuizSetupScreen> {
  QuizType _type = QuizType.flagToCountry;
  WorldRegion? _region;

  Future<void> _start() async {
    final config = QuizConfig(
      type: _type,
      region: _region,
      questionCount: context.read<SettingsProvider>().quizLength,
    );
    await context.push(Routes.quizPlay(config));
    // Вернулись из игры — обновляем историю.
    if (mounted) context.read<QuizHistoryCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.quizTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.quizType, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final type in QuizType.values)
            Card(
              color: type == _type ? theme.colorScheme.secondaryContainer : null,
              child: ListTile(
                leading: Icon(switch (type) {
                  QuizType.flagToCountry => Icons.flag_outlined,
                  QuizType.countryToCapital => Icons.account_balance_outlined,
                  QuizType.capitalToCountry => Icons.location_city_outlined,
                }),
                title: Text(s.quizTypeName(type)),
                trailing: type == _type ? const Icon(Icons.check_circle) : null,
                onTap: () => setState(() => _type = type),
              ),
            ),
          const SizedBox(height: 16),
          Text(s.quizRegion, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(s.allRegions),
                selected: _region == null,
                onSelected: (_) => setState(() => _region = null),
              ),
              for (final region in WorldRegion.values)
                ChoiceChip(
                  label: Text(s.region(region)),
                  selected: _region == region,
                  onSelected: (_) => setState(() => _region = region),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('quiz_start'),
            onPressed: _start,
            icon: const Icon(Icons.play_arrow),
            label: Text(s.quizStart),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          const SizedBox(height: 24),
          Text(s.quizHistory, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          BlocBuilder<QuizHistoryCubit, List<QuizResult>>(
            builder: (context, history) {
              if (history.isEmpty) {
                return EmptyView(message: s.quizHistoryEmpty, icon: Icons.history);
              }
              return Card(
                child: Column(
                  children: [
                    for (final r in history) _HistoryTile(result: r),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.result});

  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final d = result.finishedAt;
    String two(int v) => v.toString().padLeft(2, '0');
    final date = '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
    final region = result.region == null ? s.allRegions : s.region(result.region!);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: result.percent >= 70
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerHighest,
        child: Text('${result.percent}%', style: theme.textTheme.labelSmall),
      ),
      title: Text('${s.quizTypeName(result.type)} · $region'),
      subtitle: Text('${s.score(result.correct, result.total)} · $date'),
    );
  }
}
