import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quick_actions/quick_actions.dart';
import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'services/local_db.dart';
import 'services/notification_service.dart';
import 'services/settings_provider.dart';
import 'services/auth_provider.dart';
import 'services/bank_notification_service.dart';
import 'services/rent_cheques.dart';
import 'services/remittances.dart';
import 'services/debts.dart';
import 'services/widget_service.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/register_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/tour_screen.dart';
import 'package:hive/hive.dart';
import 'screens/lock_screen.dart';
import 'screens/add_expense_screen.dart';
import 'screens/add_income_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.init();

  final db = LocalDb();
  await db.init();
  await db.rescheduleAllReminders();
  updatePocketWidget(db);
  db.addListener(() => updatePocketWidget(db));

  final auth = AuthProvider();
  await auth.init();
  final bankAlerts = BankNotificationService();
  await bankAlerts.start();
  final rentCheques = RentChequesService();
  await rentCheques.init();
  final remittances = RemittancesService();
  await remittances.init();
  final debts = DebtsService();
  await debts.init();
  final onboardBox = await Hive.openBox('onboarding');
  final onboardDone = onboardBox.get('done', defaultValue: false) as bool;
  final tourDone = onboardBox.get('tourDone', defaultValue: false) as bool;

  // Auto-lock: if the app stays in the background for over a minute,
// require the PIN again when it comes back.
  DateTime? backgroundedAt;
  final lifecycleListener = AppLifecycleListener(
    onStateChange: (state) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        backgroundedAt = DateTime.now();
      } else if (state == AppLifecycleState.resumed) {
        bankAlerts.refreshInbox();
        if (backgroundedAt != null &&
            DateTime.now().difference(backgroundedAt!) >
                const Duration(minutes: 1)) {
          auth.lockApp();
        }
        backgroundedAt = null;
      }
    },
  );
// Referenced so the listener is not garbage-collected.
  lifecycleListener.hashCode;

  final settings = SettingsProvider();
  await settings.init();

// Shake to hide amounts (only when enabled in Settings).
  DateTime lastShake = DateTime.fromMillisecondsSinceEpoch(0);
  userAccelerometerEventStream().listen((event) {
    if (!settings.shakeToHide) return;
    final force =
        sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
    final now = DateTime.now();
    if (force > 18 &&
        now.difference(lastShake) > const Duration(milliseconds: 800)) {
      lastShake = now;
      settings.toggleAmountsHidden();
    }
  });

  // Listens for the unlock, then triggers the pending shortcut
  auth.addListener(() {
    if (auth.isUnlocked && auth.pendingShortcut != null) {
      final type = auth.pendingShortcut!;
      auth.pendingShortcut = null;

      Future.delayed(const Duration(milliseconds: 300), () {
        if (type == 'add_expense') {
          navigatorKey.currentState?.push(
              MaterialPageRoute(builder: (_) => const AddExpenseScreen()));
        } else if (type == 'add_income') {
          navigatorKey.currentState?.push(
              MaterialPageRoute(builder: (_) => const AddIncomeScreen()));
        }
      });
    }
  });

  final QuickActions quickActions = const QuickActions();
  quickActions.setShortcutItems(<ShortcutItem>[
    const ShortcutItem(
        type: 'add_expense',
        localizedTitle: 'Add Expense',
        icon: 'ic_expense_minus'),
    const ShortcutItem(
        type: 'add_income',
        localizedTitle: 'Add Income',
        icon: 'ic_income_plus'),
  ]);

  quickActions.initialize((String type) {
    if (auth.isUnlocked || !auth.isLockEnabled) {
      if (type == 'add_expense') {
        navigatorKey.currentState
            ?.push(MaterialPageRoute(builder: (_) => const AddExpenseScreen()));
      } else if (type == 'add_income') {
        navigatorKey.currentState
            ?.push(MaterialPageRoute(builder: (_) => const AddIncomeScreen()));
      }
    } else {
      auth.pendingShortcut = type;
    }
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: db),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: bankAlerts),
        ChangeNotifierProvider.value(value: rentCheques),
        ChangeNotifierProvider.value(value: remittances),
        ChangeNotifierProvider.value(value: debts),
        Provider<(bool, bool)>.value(value: (onboardDone, tourDone)),
      ],
      child: const PocketApp(),
    ),
  );
}

class PocketApp extends StatelessWidget {
  const PocketApp({super.key});

  ThemeData _pocketTheme(Color seed, Brightness brightness, String preset) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: dark ? const Color(0xFF1C1C1E) : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: switch (preset) {
        'minimal' => dark ? const Color(0xFF000000) : const Color(0xFFF6F7F9),
        'sand' => dark ? const Color(0xFF1A140E) : const Color(0xFFFAF3E8),
        _ => Colors.transparent, // dirham: background image shows through
      },
      fontFamily: GoogleFonts.inter().fontFamily,
      fontFamilyFallback: const ['DirhamSign'],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: dark ? Colors.white : Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle:
            dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: preset == 'dirham'
            ? scheme.surface.withValues(alpha: dark ? 0.82 : 0.88)
            : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF1C1C1E) : Colors.white,
        indicatorColor: seed.withValues(alpha: 0.18),
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: seed,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF2C2C2E) : const Color(0xFFEFF1F4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();

    return MaterialApp(
      title: 'Pocket',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      themeMode: settings.themeMode,
      locale: Locale(settings.language),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _pocketTheme(
          settings.seedColor, Brightness.light, settings.themePreset),
      darkTheme: _pocketTheme(
          settings.seedColor, Brightness.dark, settings.themePreset),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(settings.textScale)),
          child: Stack(
            children: [
              if (settings.themePreset == 'custom' &&
                  settings.customBgPath != null &&
                  File(settings.customBgPath!).existsSync()) ...[
                Positioned.fill(
                  child: Image.file(File(settings.customBgPath!),
                      fit: BoxFit.cover),
                ),
                Positioned.fill(
                  child: Container(
                      color: (dark ? Colors.black : Colors.white)
                          .withValues(alpha: settings.bgDim)),
                ),
              ] else if (settings.themePreset == 'dirham' ||
                  settings.themePreset == 'custom')
                Positioned.fill(
                  child: Image.asset(
                    dark
                        ? 'assets/images/bg_dark.jpg'
                        : 'assets/images/bg_light.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
              child!,
            ],
          ),
        );
      },
      routes: {
        '/home': (_) => const MainNavigationScreen(),
      },
      home: !auth.isSetup
          ? const RegisterScreen()
          : (auth.isLockEnabled && !auth.isUnlocked
              ? const LockScreen()
              : (!context.read<(bool, bool)>().$1
                  ? const OnboardingScreen()
                  : (!context.read<(bool, bool)>().$2
                      ? const TourScreen()
                      : const MainNavigationScreen()))),
    );
  }
}
