import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/favorite_food.dart';
import '../../domain/entities/food_item.dart';
import '../../domain/enums.dart';
import '../../domain/repositories/favorite_repository.dart';
import 'firestore_converters.dart';
import 'firestore_paths.dart';

/// Món hay ăn `users/{uid}/favorites/{favId}` phục vụ "Ăn lại".
class FirestoreFavoriteRepository implements FavoriteRepository {
  FirestoreFavoriteRepository(this._paths);

  final FirestorePaths _paths;

  @override
  Stream<List<FavoriteFood>> watchFavorites(String uid, {int limit = 20}) {
    return _paths
        .favorites(uid)
        .orderBy('last_used_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => favoriteFromMap(d.id, d.data())).toList());
  }

  @override
  void recordUse(String uid, FoodItem item) {
    final id = FavoriteFood.buildId(item.name, item.category);
    // merge + increment: lần đầu tạo document với use_count = 1,
    // các lần sau cộng dồn mà không cần đọc trước.
    FirestoreConverters.fireAndForget(
      _paths.favorites(uid).doc(id).set({
        ...itemToMap(item),
        'use_count': FieldValue.increment(1),
        'last_used_at': Timestamp.now(),
      }, SetOptions(merge: true)),
      'recordFavorite',
    );
  }

  static Map<String, dynamic> itemToMap(FoodItem item) => {
        'name': item.name,
        'category': item.category.value,
        'levels': FirestoreConverters.levelsToMap(item.levels),
        'known_levels': item.knownLevels?.map((a) => a.itemKey).toList() ??
            (item.confidence == Confidence.low ? <String>[] : null),
        'serving': FirestoreConverters.servingToMap(item.serving, item.category),
      };

  static FavoriteFood favoriteFromMap(String id, Map<String, dynamic> m) {
    final category = parseWire(FoodCategory.values, m['category'], FoodCategory.mainDish);
    return FavoriteFood(
      id: id,
      name: (m['name'] as String?) ?? '',
      category: category,
      serving: FirestoreConverters.servingFromMap(m['serving'], category),
      levels: FirestoreConverters.levelsFromMap(m['levels']),
      knownLevels: m['known_levels'] is List
          ? LevelAttribute.values.where((a) => (m['known_levels'] as List).contains(a.itemKey)).toSet()
          : null,
      useCount: FirestoreConverters.toInt(m['use_count']),
      lastUsedAt: FirestoreConverters.toDateTime(m['last_used_at']),
    );
  }
}
