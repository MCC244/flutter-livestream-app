import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../store/app_store.dart';
import '../utils/theme.dart';
import '../i18n/translations.dart';

/// Onboarding screen with gesture tutorials and permissions
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: Column(
          children: [
            // Language selector
            _buildLanguageSelector(store),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                children: [
                  _buildWelcomePage(store),
                  _buildGesturesPage(store),
                  _buildPermissionsPage(store),
                ],
              ),
            ),

            // Page indicators
            _buildPageIndicators(),

            // Navigation buttons
            _buildNavigationButtons(store),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(AppStore store) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: supportedLanguages.map((lang) {
          final isSelected = store.language == lang.code;
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return GestureDetector(
            onTap: () => store.setLanguageByCode(lang.code),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withOpacity(0.3)
                    : AppColors.glassMedium.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: isSelected
                    ? Border.all(color: AppColors.primary, width: 1)
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(lang.flag, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 4),
                  Text(
                    lang.nativeName,
                    style: TextStyle(
                      fontSize: 14,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.getTextSecondary(isDark),
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWelcomePage(AppStore store) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                'AI',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ).animate(onPlay: (controller) => controller.forward()),
          const SizedBox(height: AppSpacing.xl),
          Text(
            t('onboarding.welcome', language: store.language),
            style: AppTypography.heading1(AppColors.getTextPrimary(isDark)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            t('onboarding.welcomeSubtitle', language: store.language),
            style: AppTypography.bodySmall(AppColors.getTextPrimary(isDark)),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildGesturesPage(AppStore store) {
    final gestures = [
      {
        'icon': Icons.vpn_key,
        'name': t('gestures.peaceSign', language: store.language),
        'desc': t('gestures.peaceSignDesc', language: store.language),
        'color': AppColors.primary,
      },
      {
        'icon': Icons.thumb_up,
        'name': t('gestures.thumbsUp', language: store.language),
        'desc': t('gestures.thumbsUpDesc', language: store.language),
        'color': AppColors.info,
      },
      {
        'icon': Icons.pan_tool,
        'name': t('gestures.openPalm', language: store.language),
        'desc': t('gestures.openPalmDesc', language: store.language),
        'color': AppColors.warning,
      },
      {
        'icon': Icons.close,
        'name': t('gestures.armsCrossed', language: store.language),
        'desc': t('gestures.armsCrossedDesc', language: store.language),
        'color': AppColors.error,
      },
      {
        'icon': Icons.touch_app,
        'name': t('gestures.pointingIndex', language: store.language),
        'desc': t('gestures.pointingIndexDesc', language: store.language),
        'color': AppColors.accent,
      },
      {
        'icon': Icons.celebration,
        'name': t('gestures.doubleThumbsUp', language: store.language),
        'desc': t('gestures.doubleThumbsUpDesc', language: store.language),
        'color': AppColors.success,
      },
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          const Spacer(),
          const Icon(Icons.gesture, size: 80, color: AppColors.primary),
          const SizedBox(height: AppSpacing.lg),
          Text(
            t('onboarding.gestureTutorial', language: store.language),
            style: AppTypography.heading2(AppColors.getTextPrimary(isDark)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t('onboarding.gestureTutorialSubtitle', language: store.language),
            style: AppTypography.bodySmall(AppColors.getTextPrimary(isDark)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.2,
              ),
              itemCount: gestures.length,
              itemBuilder: (context, index) {
                final gesture = gestures[index];
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.glassMedium,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(
                      color: (gesture['color'] as Color).withOpacity(0.5),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        gesture['icon'] as IconData,
                        size: 36,
                        color: gesture['color'] as Color,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        gesture['name'] as String,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: gesture['color'] as Color,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        gesture['desc'] as String,
                        style: AppTypography.caption(
                          AppColors.getTextPrimary(isDark),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsPage(AppStore store) {
    final permissions = [
      {
        'icon': Icons.camera_alt,
        'title': t('permissions.camera', language: store.language),
        'desc': t('permissions.cameraDesc', language: store.language),
      },
      {
        'icon': Icons.mic,
        'title': 'Microphone',
        'desc': 'Required for audio capture during streams',
      },
      {
        'icon': Icons.folder,
        'title': 'Storage',
        'desc': 'Required to save your recordings',
      },
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          const Icon(Icons.security, size: 80, color: AppColors.success),
          const SizedBox(height: AppSpacing.lg),
          Text(
            t('onboarding.permissions', language: store.language),
            style: AppTypography.heading2(AppColors.getTextPrimary(isDark)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t('onboarding.permissionsSubtitle', language: store.language),
            style: AppTypography.bodySmall(AppColors.getTextPrimary(isDark)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxl),
          ...permissions.map(
            (perm) => Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.glassMedium,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Icon(
                    perm['icon'] as IconData,
                    size: 32,
                    color: AppColors.getTextPrimary(isDark),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          perm['title'] as String,
                          style: AppTypography.body(
                            AppColors.getTextPrimary(isDark),
                          ).copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          perm['desc'] as String,
                          style: AppTypography.caption(
                            AppColors.getTextPrimary(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildPageIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = _currentPage == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.glassLight,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildNavigationButtons(AppStore store) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage < 2)
            TextButton(
              onPressed: () => store.completeOnboarding(),
              child: Text(
                t('onboarding.skip', language: store.language),
                style: TextStyle(
                  color: AppColors.getTextTertiary(isDark),
                  fontSize: 16,
                ),
              ),
            )
          else
            const SizedBox(width: 80),
          if (_currentPage < 2)
            ElevatedButton(
              onPressed: () => _goToPage(_currentPage + 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.darkBackground,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t('onboarding.next', language: store.language),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward, size: 20),
                ],
              ),
            )
          else
            ElevatedButton(
              onPressed: () => store.completeOnboarding(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.darkBackground,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxl,
                  vertical: AppSpacing.lg,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t('onboarding.getStarted', language: store.language),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('🚀', style: TextStyle(fontSize: 20)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
