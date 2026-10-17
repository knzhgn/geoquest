import 'dart:async';

import '../../domain/entities/countries_page.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../datasources/local/quiz_history_data_source.dart';
import '../datasources/remote/user_firestore_data_source.dart';

/// История викторин: Hive + копия в Firestore для вошедшего пользователя.
class QuizRepositoryImpl implements QuizRepository {
  QuizRepositoryImpl(this._local, {UserCloudStore? cloud, CurrentUserId? currentUserId})
      : _cloud = cloud,
        _currentUserId = currentUserId ?? (() => null);

  final QuizHistoryDataSource _local;
  final UserCloudStore? _cloud;
  final CurrentUserId _currentUserId;

  static Map<String, dynamic> toMap(QuizResult r) => {
        'type': r.type.name,
        'region': r.region?.apiName,
        'total': r.total,
        'correct': r.correct,
        'finishedAt': r.finishedAt.toIso8601String(),
      };

  static QuizResult fromMap(Map<String, dynamic> m) => QuizResult(
        type: QuizType.fromName(m['type'] as String?),
        region: WorldRegion.fromApi(m['region'] as String?),
        total: (m['total'] as num?)?.toInt() ?? 0,
        correct: (m['correct'] as num?)?.toInt() ?? 0,
        finishedAt: DateTime.tryParse(m['finishedAt'] as String? ?? '') ?? DateTime(2000),
      );

  @override
  Future<void> saveResult(QuizResult result) async {
    final map = toMap(result);
    await _local.add(map);
    final uid = _currentUserId();
    final cloud = _cloud;
    if (uid != null && cloud != null) {
      unawaited(cloud.putQuizResult(uid, map).catchError((Object _) {}));
    }
  }

  @override
  List<QuizResult> getHistory({int limit = 20}) =>
      _local.readAll().take(limit).map(fromMap).toList();

  @override
  int? bestPercent() {
    final history = getHistory(limit: 1000);
    if (history.isEmpty) return null;
    return history.map((r) => r.percent).reduce((a, b) => a > b ? a : b);
  }

  /// После входа: результаты с других устройств появляются здесь,
  /// а локальные — в облаке. Ключ — время окончания, дубликатов нет.
  Future<void> syncWithCloud(String uid) async {
    final cloud = _cloud;
    if (cloud == null) return;
    final remote = await cloud.fetchQuizResults(uid);
    final remoteKeys = {for (final m in remote) m['finishedAt']};
    for (final m in remote) {
      await _local.add(m);
    }
    for (final m in _local.readAll()) {
      if (!remoteKeys.contains(m['finishedAt'])) {
        unawaited(cloud.putQuizResult(uid, m).catchError((Object _) {}));
      }
    }
  }

  Future<void> clearLocal() => _local.clear();
}
