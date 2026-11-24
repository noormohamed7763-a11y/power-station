import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/station_emblem.dart';
import '../../../core/widgets/yemeni_phone_field.dart';
import 'auth_controller.dart';

final class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

final class _LoginScreenState extends ConsumerState<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    await ref.read(authControllerProvider.notifier).login(
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );
  }

  Future<void> _showServerConfigDialog() async {
    final TextEditingController urlController = TextEditingController(
      text: ref.read(serverUrlProvider),
    );

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
          title: const Text('إعدادات عنوان الخادم', style: AppTypography.sectionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'أدخل عنوان الخادم المحلي أو السحابي للمحطة:',
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlController,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: 'http://192.168.1.100:5120',
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                final String updated = urlController.text.trim();
                if (updated.isNotEmpty) {
                  ref.read(serverUrlProvider.notifier).state = updated;
                }
                Navigator.of(dialogContext).pop();
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );

    urlController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AuthState authState = ref.watch(authControllerProvider);
    final bool isLoading = authState is AuthLoading;
    final String? errorMessage = authState is AuthError ? authState.message : null;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: <Widget>[
          // Solid Deep Navy Institutional Header
          Container(
            width: double.infinity,
            color: AppColors.primaryNavy,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          tooltip: 'إعدادات الخادم',
                          onPressed: isLoading ? null : _showServerConfigDialog,
                          icon: const Icon(
                            Icons.settings_outlined,
                            color: AppColors.surface,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                    const StationEmblem(size: 64, inverted: true),
                    const SizedBox(height: 14),
                    Text(
                      'نظام إدارة محطات الكهرباء',
                      textAlign: TextAlign.center,
                      style: AppTypography.displayTitle.copyWith(color: AppColors.surface),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'التحصيل الميداني والفوترة',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary.copyWith(
                        color: AppColors.surface.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Centered Official Login Form Card
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SectionCard(
                        title: 'تسجيل دخول الموظف',
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              if (errorMessage != null) ...<Widget>[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.dangerTint,
                                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                                    border: Border.all(
                                      color: AppColors.danger.withValues(alpha: 0.4),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Icon(
                                        Icons.error_outline,
                                        color: AppColors.danger,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          errorMessage,
                                          style: AppTypography.bodySecondary.copyWith(
                                            color: AppColors.danger,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              YemeniPhoneField(
                                controller: _phoneController,
                                enabled: !isLoading,
                              ),
                              const SizedBox(height: 16),
                              const Text('كلمة المرور', style: AppTypography.fieldLabel),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _passwordController,
                                enabled: !isLoading,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  hintText: 'أدخل كلمة المرور',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: AppColors.textSecondary,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                validator: (String? value) {
                                  if (value == null || value.isEmpty) {
                                    return 'يرجى إدخال كلمة المرور.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 22),
                              FieldActionButton(
                                label: 'تسجيل الدخول',
                                isLoading: isLoading,
                                onPressed: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'الإصدار 0.1.0  •  يعمل بكفاءة بدون اتصال بالإنترنت',
                        textAlign: TextAlign.center,
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
