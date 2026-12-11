import 'package:deux_lapins_manager/features/inventory/domain/models/inventory_row.dart';

abstract interface class AdminInventoryRepository {
  Future<List<InventoryRow>> fetchAll();

  Future<InventoryRow> adjust({
    required InventoryRow row,
    required String movementType,
    required int quantityDelta,
    required String idempotencyKey,
    String? reason,
  });
}