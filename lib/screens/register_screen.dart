import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:stream_vision_ai/generated/l10n/app_localizations.dart';
import '../store/app_store.dart';
import '../utils/theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _displayNameCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    for (final c in [
      _emailCtrl,
      _passwordCtrl,
      _confirmCtrl,
      _usernameCtrl,
      _displayNameCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<AppStore>();
    final ok = await store.register(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      username: _usernameCtrl.text.trim(),
      displayName: _displayNameCtrl.text.trim(),
    );
    if (ok && mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isDark = store.isDarkMode;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.getBackground(isDark),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: AppColors.getTextPrimary(isDark),
          ),
          onPressed: () {
            store.clearError();
            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.register,
                  style: AppTypography.heading1(
                    AppColors.getTextPrimary(isDark),
                  ),
                ).animate().fadeIn().slideY(begin: -0.2),

                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.registerSubtitle,
                  style: AppTypography.bodySmall(
                    AppColors.getTextSecondary(isDark),
                  ),
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: AppSpacing.xxl),

                // Error
                if (store.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: AppColors.error.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            store.errorMessage!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ).animate().shakeX(),
                  const SizedBox(height: AppSpacing.md),
                ],

                _buildField(
                  label: l10n.displayName,
                  controller: _displayNameCtrl,
                  icon: Icons.badge_outlined,
                  hint: l10n.displayNameHint,
                  isDark: isDark,
                  delay: 200,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.validationRequired : null,
                ),

                _buildField(
                  label: l10n.username,
                  controller: _usernameCtrl,
                  icon: Icons.alternate_email,
                  hint: l10n.usernameHint,
                  isDark: isDark,
                  delay: 300,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.validationRequired;
                    if (v.length < 3) return l10n.validationMinChars(3);
                    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v)) {
                      return l10n.validationUsernameChars;
                    }
                    return null;
                  },
                ),

                _buildField(
                  label: l10n.email,
                  controller: _emailCtrl,
                  icon: Icons.email_outlined,
                  hint: 'votre@email.com',
                  isDark: isDark,
                  delay: 400,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.validationRequired;
                    if (!v.contains('@')) return l10n.validationInvalidEmail;
                    return null;
                  },
                ),

                _buildPasswordField(
                  label: l10n.password,
                  controller: _passwordCtrl,
                  obscure: _obscurePassword,
                  onToggle: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  isDark: isDark,
                  delay: 500,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.validationRequired;
                    if (v.length < 6) return l10n.validationMinChars(6);
                    return null;
                  },
                ),

                _buildPasswordField(
                  label: l10n.confirmPassword,
                  controller: _confirmCtrl,
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  isDark: isDark,
                  delay: 600,
                  validator: (v) {
                    if (v != _passwordCtrl.text) {
                      return l10n.validationPasswordMismatch;
                    }
                    return null;
                  },
                ),

                const SizedBox(height: AppSpacing.xl),

                // Register Button
                SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppGradients.primaryGradient,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: store.isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                      child: store.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              l10n.registerButton,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.2),

                const SizedBox(height: AppSpacing.xl),

                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.alreadyAccount,
                        style: TextStyle(
                          color: AppColors.getTextSecondary(isDark),
                          fontSize: 14,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          store.clearError();
                          Navigator.pop(context);
                        },
                        child: Text(
                          l10n.login,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 800.ms),

                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    required bool isDark,
    required int delay,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label(AppColors.getTextSecondary(isDark)),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              style: TextStyle(color: AppColors.getTextPrimary(isDark)),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: AppColors.getTextTertiary(isDark)),
                prefixIcon: Icon(
                  icon,
                  color: AppColors.getTextTertiary(isDark),
                ),
              ),
              validator: validator,
            )
            .animate()
            .fadeIn(delay: Duration(milliseconds: delay))
            .slideX(begin: -0.05),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
    required bool isDark,
    required int delay,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label(AppColors.getTextSecondary(isDark)),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
              controller: controller,
              obscureText: obscure,
              style: TextStyle(color: AppColors.getTextPrimary(isDark)),
              decoration: InputDecoration(
                hintText: '••••••••',
                hintStyle: TextStyle(color: AppColors.getTextTertiary(isDark)),
                prefixIcon: Icon(
                  Icons.lock_outline,
                  color: AppColors.getTextTertiary(isDark),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    obscure ? Icons.visibility_off : Icons.visibility,
                    color: AppColors.getTextTertiary(isDark),
                  ),
                  onPressed: onToggle,
                ),
              ),
              validator: validator,
            )
            .animate()
            .fadeIn(delay: Duration(milliseconds: delay))
            .slideX(begin: -0.05),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
