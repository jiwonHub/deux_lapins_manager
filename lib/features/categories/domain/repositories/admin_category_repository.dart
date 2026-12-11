import '../models/admin_category.dart';

abstract interface class AdminCategoryRepository {
  Future<List<AdminCategory>> fetchAll();

  Future<void> save({
    int? id,
    required AdminCategoryDraft draft,
  });

  Future<void> delete(int id);

  Future<void> reorder(List<int> categoryIds);
}