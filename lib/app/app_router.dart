import 'package:deux_lapins_manager/app/admin_shell.dart';
import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/features/auth/presentation/pages/admin_login_page.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:deux_lapins_manager/features/brands/presentation/pages/brands_page.dart';
import 'package:deux_lapins_manager/features/categories/presentation/pages/categories_page.dart';
import 'package:deux_lapins_manager/features/claims/presentation/pages/claims_page.dart';
import 'package:deux_lapins_manager/features/home/presentation/pages/content_page.dart';
import 'package:deux_lapins_manager/features/customers/presentation/pages/customers_page.dart';
import 'package:deux_lapins_manager/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:deux_lapins_manager/features/inquiries/presentation/pages/inquiries_page.dart';
import 'package:deux_lapins_manager/features/inventory/presentation/pages/inventory_page.dart';
import 'package:deux_lapins_manager/features/journals/presentation/pages/journal_editor_page.dart';
import 'package:deux_lapins_manager/features/journals/presentation/pages/journal_page.dart';
import 'package:deux_lapins_manager/features/orders/presentation/pages/order_detail_page.dart';
import 'package:deux_lapins_manager/features/orders/presentation/pages/orders_page.dart';
import 'package:deux_lapins_manager/features/products/presentation/pages/product_create_page.dart';
import 'package:deux_lapins_manager/features/products/presentation/pages/products_page.dart';
import 'package:deux_lapins_manager/features/store_settings/presentation/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final adminRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AdminRoutePath.dashboard,
    redirect: (context, state) {
      final auth = ref.read(adminAuthViewModelProvider);
      final location = state.uri.path;

      if (!auth.isAuthenticated) {
        return location == AdminRoutePath.login ? null : AdminRoutePath.login;
      }

      const enabledRoutes = {
        AdminRoutePath.homeContent,
        AdminRoutePath.inquiries,
        AdminRoutePath.inventory,
        AdminRoutePath.brands,
        AdminRoutePath.categories,
        AdminRoutePath.customers,
        AdminRoutePath.orders,
        AdminRoutePath.journal,
        AdminRoutePath.journalCreate,
      };

      final isProductRoute =
          location == AdminRoutePath.products ||
              location == AdminRoutePath.productCreate ||
              RegExp(r'^/products/\d+/edit$').hasMatch(location);

      final isOrderRoute =
      RegExp(r'^/orders/\d+$').hasMatch(location);

      final isJournalRoute =
      RegExp(r'^/journal/\d+/edit$').hasMatch(location);

      if (!enabledRoutes.contains(location) &&
          !isProductRoute &&
          !isOrderRoute &&
          !isJournalRoute) {
        return AdminRoutePath.homeContent;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AdminRoutePath.login,
        pageBuilder: (context, state) => _page(state, const AdminLoginPage()),
      ),
      GoRoute(
        path: AdminRoutePath.connection,
        pageBuilder: (context, state) =>
            _page(state, const AdminConnectionPage()),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AdminRoutePath.dashboard,
            pageBuilder: (context, state) =>
                _page(state, const DashboardPage()),
          ),
          GoRoute(
            path: AdminRoutePath.products,
            pageBuilder: (context, state) => _page(state, const ProductsPage()),
          ),
          GoRoute(
            path: AdminRoutePath.brands,
            pageBuilder: (context, state) => _page(state, const BrandsPage()),
          ),
          GoRoute(
            path: AdminRoutePath.categories,
            pageBuilder: (context, state) =>
                _page(state, const CategoriesPage()),
          ),
          GoRoute(
            path: AdminRoutePath.productCreate,
            pageBuilder: (context, state) =>
                _page(state, const ProductCreatePage()),
          ),
          GoRoute(
            path: '/products/:productId/edit',
            pageBuilder: (context, state) => _page(
              state,
              ProductCreatePage(productId: state.pathParameters['productId']),
            ),
          ),
          GoRoute(
            path: AdminRoutePath.inventory,
            pageBuilder: (context, state) =>
                _page(state, const InventoryPage()),
          ),
          GoRoute(
            path: AdminRoutePath.orders,
            pageBuilder: (context, state) => _page(state, const OrdersPage()),
          ),
          GoRoute(
            path: '/orders/:orderId',
            pageBuilder: (context, state) => _page(
              state,
              OrderDetailPage(orderId: state.pathParameters['orderId'] ?? ''),
            ),
          ),
          GoRoute(
            path: AdminRoutePath.claims,
            pageBuilder: (context, state) => _page(state, const ClaimsPage()),
          ),
          GoRoute(
            path: AdminRoutePath.customers,
            pageBuilder: (context, state) =>
                _page(state, const CustomersPage()),
          ),
          GoRoute(
            path: AdminRoutePath.inquiries,
            pageBuilder: (context, state) =>
                _page(state, const InquiriesPage()),
          ),
          GoRoute(
            path: AdminRoutePath.homeContent,
            pageBuilder: (context, state) => _page(state, const ContentPage()),
          ),
          GoRoute(
            path: AdminRoutePath.journal,
            pageBuilder: (context, state) => _page(state, const JournalPage()),
          ),
          GoRoute(
            path: AdminRoutePath.journalCreate,
            pageBuilder: (context, state) =>
                _page(state, const JournalEditorPage()),
          ),
          GoRoute(
            path: '/journal/:journalId/edit',
            pageBuilder: (context, state) => _page(
              state,
              JournalEditorPage(journalId: state.pathParameters['journalId']),
            ),
          ),
          GoRoute(
            path: AdminRoutePath.settings,
            pageBuilder: (context, state) => _page(state, const SettingsPage()),
          ),
        ],
      ),
    ],
  );

  ref.listen(adminAuthViewModelProvider, (previous, next) {
    if (previous?.session != next.session) {
      router.refresh();
    }
  });

  ref.onDispose(router.dispose);

  return router;
});

Page<void> _page(GoRouterState state, Widget child) {
  return NoTransitionPage<void>(key: state.pageKey, child: child);
}
