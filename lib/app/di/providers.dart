import 'package:deux_lapins_manager/core/network/admin_api_client.dart';
import 'package:deux_lapins_manager/features/categories/data/repositories/admin_category_repository_impl.dart';
import 'package:deux_lapins_manager/features/categories/domain/repositories/admin_category_repository.dart';
import 'package:deux_lapins_manager/features/journals/data/repositories/admin_journal_repository_impl.dart';
import 'package:deux_lapins_manager/features/journals/domain/repositories/admin_journal_repository.dart';
import 'package:deux_lapins_manager/features/orders/data/repositories/admin_order_repository_impl.dart';
import 'package:deux_lapins_manager/features/orders/domain/repositories/admin_order_repository.dart';
import 'package:deux_lapins_manager/features/brands/data/repositories/admin_brand_repository_impl.dart';
import 'package:deux_lapins_manager/features/brands/domain/repositories/admin_brand_repository.dart';
import 'package:deux_lapins_manager/features/products/data/repositories/admin_size_spec_repository_impl.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_size_spec_repository.dart';
import 'package:deux_lapins_manager/features/auth/data/repositories/admin_auth_repository_impl.dart';
import 'package:deux_lapins_manager/features/auth/domain/repositories/admin_auth_repository.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/home/data/repositories/admin_home_section_repository_impl.dart';
import 'package:deux_lapins_manager/features/home/domain/repositories/admin_home_section_repository.dart';
import 'package:deux_lapins_manager/features/inquiries/data/repositories/admin_inquiry_repository_impl.dart';
import 'package:deux_lapins_manager/features/inquiries/domain/repositories/admin_inquiry_repository.dart';
import 'package:deux_lapins_manager/features/inventory/data/repositories/admin_inventory_repository_impl.dart';
import 'package:deux_lapins_manager/features/inventory/domain/repositories/admin_inventory_repository.dart';
import 'package:deux_lapins_manager/features/products/data/repositories/admin_product_repository_impl.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_product_repository.dart';
import 'package:deux_lapins_manager/features/products/data/repositories/admin_product_variant_repository_impl.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_product_variant_repository.dart';
import 'package:deux_lapins_manager/features/customers/data/repositories/admin_customer_repository_impl.dart';
import 'package:deux_lapins_manager/features/customers/domain/repositories/admin_customer_repository.dart';
import 'package:deux_lapins_manager/features/claims/domain/repositories/admin_claim_repository.dart';
import 'package:deux_lapins_manager/features/store_settings/domain/repositories/admin_store_settings_repository.dart';
import 'package:deux_lapins_manager/features/store_settings/data/repositories/admin_store_settings_repository_impl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/claims/data/repositories/admin_claim_repository_impl.dart';

final adminApiClientProvider = Provider<AdminApiClient>((ref) {
  final client = AdminApiClient(
    http.Client(),
    readSessionKey: () =>
    ref.read(adminAuthViewModelProvider).session,
    readAccessToken: (rejectedToken) =>
        ref.read(adminAuthViewModelProvider.notifier)
            .ensureAccessToken(rejectedToken: rejectedToken),
  );

  ref.onDispose(client.close);

  return client;
});

final adminAuthRepositoryProvider = Provider<AdminAuthRepository>((ref) {
  return AdminAuthRepositoryImpl(ref.watch(adminApiClientProvider));
});

final adminSizeSpecRepositoryProvider =
Provider<AdminSizeSpecRepository>((ref) {
  return AdminSizeSpecRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminProductVariantRepositoryProvider =
Provider<AdminProductVariantRepository>((ref) {
  return AdminProductVariantRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminBrandRepositoryProvider =
Provider<AdminBrandRepository>((ref) {
  return AdminBrandRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminProductRepositoryProvider =
Provider<AdminProductRepository>((ref) {
  return AdminProductRepositoryImpl(
    ref.watch(adminApiClientProvider),
    ref.watch(adminBrandRepositoryProvider),
  );
});

final adminInventoryRepositoryProvider =
Provider<AdminInventoryRepository>((ref) {
  return AdminInventoryRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminHomeSectionRepositoryProvider =
Provider<AdminHomeSectionRepository>((ref) {
  return AdminHomeSectionRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminInquiryRepositoryProvider =
Provider<AdminInquiryRepository>((ref) {
  return AdminInquiryRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminOrderRepositoryProvider =
Provider<AdminOrderRepository>((ref) {
  return AdminOrderRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminJournalRepositoryProvider =
Provider<AdminJournalRepository>((ref) {
  return AdminJournalRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminClaimRepositoryProvider =
Provider<AdminClaimRepository>((ref) {
  return AdminClaimRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminStoreSettingsRepositoryProvider =
Provider<AdminStoreSettingsRepository>((ref) {
  return AdminStoreSettingsRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});
final adminCategoryRepositoryProvider =
Provider<AdminCategoryRepository>((ref) {
  return AdminCategoryRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});

final adminCustomerRepositoryProvider =
Provider<AdminCustomerRepository>((ref) {
  return AdminCustomerRepositoryImpl(
    ref.watch(adminApiClientProvider),
  );
});