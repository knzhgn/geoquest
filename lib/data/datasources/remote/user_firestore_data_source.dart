import 'package:cloud_firestore/cloud_firestore.dart';

/// Облачное хранилище данных пользователя. Интерфейс нужен, чтобы
/// репозитории можно было тестировать без Firebase (подставить фейк).
abstract interface class UserCloudStore {
  Future<void> upsertProfile({required String uid, required String name, required String email});
  Future<void> addFcmToken(String uid, String token);
  Future<List<Map<String, dynamic>>> fetchFavorites(String uid);
  Future<void> putFavorite(String uid, String code, Map<String, dynamic> country);
  Future<void> removeFavorite(String uid, String code);
  Future<List<Map<String, dynamic>>> fetchQuizResults(String uid);
  Future<void> putQuizResult(String uid, Map<String, dynamic> result);
}

/// Кто сейчас вошёл: null — гость или Firebase выключен.
typedef CurrentUserId = String? Function();

/// Данные пользователя в Cloud Firestore.
///
/// Структура:
/// ```
/// users/{uid}                     name, email, updatedAt, fcmTokens[]
/// users/{uid}/favorites/{code}    страна целиком (как в Hive) + addedAt
/// users/{uid}/quiz_results/{id}   type, region, total, correct, finishedAt
/// ```
/// Доступ ограничен владельцем — см. `firestore.rules`.
class UserFirestoreDataSource implements UserCloudStore {
  UserFirestoreDataSource([FirebaseFirestore? firestore])
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _user(uid).collection('favorites');

  CollectionReference<Map<String, dynamic>> _results(String uid) =>
      _user(uid).collection('quiz_results');

  @override
  Future<void> upsertProfile({required String uid, required String name, required String email}) =>
      _user(uid).set({
        'name': name,
        'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> addFcmToken(String uid, String token) => _user(uid).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  // --- Избранное ---

  @override
  Future<List<Map<String, dynamic>>> fetchFavorites(String uid) async {
    final snapshot = await _favorites(uid).get();
    return [for (final doc in snapshot.docs) _withoutMeta(doc.data())];
  }

  @override
  Future<void> putFavorite(String uid, String code, Map<String, dynamic> country) =>
      _favorites(uid).doc(code).set({...country, 'addedAt': FieldValue.serverTimestamp()});

  @override
  Future<void> removeFavorite(String uid, String code) => _favorites(uid).doc(code).delete();

  // --- Результаты викторин ---

  @override
  Future<List<Map<String, dynamic>>> fetchQuizResults(String uid) async {
    final snapshot =
        await _results(uid).orderBy('finishedAt', descending: true).limit(100).get();
    return [for (final doc in snapshot.docs) doc.data()];
  }

  /// id документа = время окончания: повторная отправка не создаёт дубликат.
  @override
  Future<void> putQuizResult(String uid, Map<String, dynamic> result) =>
      _results(uid).doc(result['finishedAt'] as String).set(result);

  static Map<String, dynamic> _withoutMeta(Map<String, dynamic> data) =>
      Map.of(data)..remove('addedAt');
}
