import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/features/auth/presentation/viewmodels/admin_auth_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminLoginPage extends ConsumerStatefulWidget {
  const AdminLoginPage({super.key});

  @override
  ConsumerState<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends ConsumerState<AdminLoginPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    await ref
        .read(adminAuthViewModelProvider.notifier)
        .login(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminAuthViewModelProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'DEUX LAPINS',
                        textAlign: TextAlign.center,
                        style: AdminTypography.serif(fontSize: 48),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'ADMINISTRATION',
                        textAlign: TextAlign.center,
                        style: AdminTypography.label(
                          letterSpacing: 3,
                          color: AdminTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 56),
                      Text(
                        '관리자 로그인',
                        style: AdminTypography.body(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _emailController,
                        enabled: !state.loading,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: '이메일'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '이메일을 입력해주세요.';
                          }

                          if (!value.contains('@')) {
                            return '이메일 형식을 확인해주세요.';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !state.loading,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!state.loading) {
                            _submit();
                          }
                        },
                        decoration: InputDecoration(
                          labelText: '비밀번호',
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return '비밀번호를 입력해주세요.';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      if (state.errorMessage != null) ...[
                        Text(
                          state.errorMessage!,
                          style: AdminTypography.body(color: AdminTheme.danger),
                        ),
                        const SizedBox(height: 16),
                      ],
                      FilledButton(
                        onPressed: state.loading ? null : _submit,
                        child: state.loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AdminTheme.background,
                                ),
                              )
                            : const Text('로그인'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminConnectionPage extends ConsumerWidget {
  const AdminConnectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(adminAuthViewModelProvider).session;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('DEUX LAPINS', style: AdminTypography.serif(fontSize: 42)),
                const SizedBox(height: 24),
                Text('${session?.name ?? ''} 관리자님'),
                const SizedBox(height: 12),
                const Text('관리자 서버 인증이 완료되었습니다.'),
                const SizedBox(height: 12),
                const Text(
                  '관리 기능은 실제 API 연동 이후 활성화됩니다.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                OutlinedButton(
                  onPressed: () {
                    ref.read(adminAuthViewModelProvider.notifier).logout();
                  },
                  child: const Text('로그아웃'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
