import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:stream_vision_ai/generated/l10n/app_localizations.dart';
import 'firebase_options.dart';
import 'package:stream_vision_ai/utils/theme.dart' as AppTheme;
import 'store/app_store.dart';
import 'store/app_translations.dart';
import 'utils/theme.dart';
import 'screens/home_screen.dart';
import 'screens/browse_lives_screen.dart';
import 'screens/go_live_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/photo_capture_screen.dart';

/// ─── Entry Point ──────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final appStore = AppStore();
  await appStore.init();

  runApp(StreamVisionApp(appStore: appStore));
}

/// ─── App Root ─────────────────────────────────────────────────────
class StreamVisionApp extends StatelessWidget {
  final AppStore appStore;
  const StreamVisionApp({super.key, required this.appStore});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: appStore,
      child: Consumer<AppStore>(
        builder: (_, store, __) {
          // Convertir AppLanguage → Locale
          final locale = switch (store.appLanguage) {
            AppLanguage.fr => const Locale('fr'),
            AppLanguage.en => const Locale('en'),
            AppLanguage.ar => const Locale('ar'),
          };

          return MaterialApp(
            title: 'StreamVision AI',
            debugShowCheckedModeBanner: false,

            // ── i18n ──────────────────────────────────────────────
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate, // RTL automatique
              GlobalCupertinoLocalizations.delegate,
            ],

            // ── Thème ─────────────────────────────────────────────
            theme: store.isDarkMode
                ? AppTheme.darkTheme()
                : AppTheme.lightTheme(),

            // ── Routes ────────────────────────────────────────────
            initialRoute: '/',
            routes: {
              '/': (_) => const AppRouter(),
              '/home': (_) => const MainNavScreen(),
              '/login': (_) => const LoginScreen(),
              '/register': (_) => const RegisterScreen(),
              '/photo-capture': (_) => const PhotoCaptureScreen(),
            },
          );
        },
      ),
    );
  }
}

/// ─── App Router ───────────────────────────────────────────────────
class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    if (!store.isInitialized) return const SplashScreen();
    return const MainNavScreen();
  }
}

/// ─── Main Navigation ──────────────────────────────────────────────
class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => MainNavScreenState();
}

class MainNavScreenState extends State<MainNavScreen> {
  int _tab = 0;

  void setTab(int i) => setState(() => _tab = i);

  final _screens = const [
    HomeScreen(),
    BrowseLivesScreen(),
    GoLiveScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isDark = store.isDarkMode;
    final l10n = AppLocalizations.of(context);

    // Labels traduits — reconstruits à chaque changement de locale
    final navItems = [
      {'icon': Icons.home_rounded, 'label': l10n.navHome},
      {'icon': Icons.explore_rounded, 'label': l10n.navBrowse},
      {'icon': Icons.fiber_manual_record, 'label': l10n.navGoLive},
      {'icon': Icons.person_rounded, 'label': l10n.navProfile},
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.getSurface(isDark),
          border: Border(
            top: BorderSide(color: AppColors.getBorder(isDark), width: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (i) {
                final item = navItems[i];
                final selected = _tab == i;
                final isLive = i == 2;

                return GestureDetector(
                  onTap: () => setTab(i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? (isLive
                                ? AppColors.error.withOpacity(0.15)
                                : AppColors.primary.withOpacity(0.12))
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item['icon'] as IconData,
                          size: isLive ? 26 : 24,
                          color: selected
                              ? (isLive ? AppColors.error : AppColors.primary)
                              : AppColors.getTextTertiary(isDark),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item['label'] as String,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.normal,
                            color: selected
                                ? (isLive ? AppColors.error : AppColors.primary)
                                : AppColors.getTextTertiary(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// ─── Splash Screen ────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _scale = Tween(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _opacity = Tween(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // AppLocalizations peut être null ici si les delegates
    // ne sont pas encore chargés — on garde les strings en dur pour le splash.
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Opacity(
          opacity: _opacity.value,
          child: Transform.scale(
            scale: _scale.value,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: AppGradients.primaryGradient,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.videocam_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'StreamVision AI',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Intelligent Streaming',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
