import 'package:deux_lapins_manager/app/app_router.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DuexLapinsAdminApp extends ConsumerWidget {
  const DuexLapinsAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(adminRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'DUEX LAPINS 관리자',
      theme: AdminTheme.light,
      routerConfig: router,
    );
  }
}