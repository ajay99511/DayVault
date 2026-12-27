import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:memory_palace/main.dart' show GlassNavBar;
import 'package:memory_palace/mock/mock_data_repository.dart';
import 'package:memory_palace/mock/mock_data_storage_service.dart';
import 'package:memory_palace/mock/mock_dataset.dart';
import 'package:memory_palace/mock/mock_mode_preference.dart';
import 'package:memory_palace/mock/mock_mode_scope.dart';
import 'package:memory_palace/models/types.dart';
import 'package:memory_palace/providers/mock_mode_provider.dart';
import 'package:memory_palace/screens/calendar_screen.dart';
import 'package:memory_palace/screens/entry_editor.dart';
import 'package:memory_palace/screens/identity_screen.dart';
import 'package:memory_palace/screens/journal_screen.dart';
import 'package:memory_palace/screens/journal_viewer_screen.dart';
import 'package:memory_palace/screens/lock_screen.dart';
import 'package:memory_palace/screens/profile_screen.dart';
import 'package:memory_palace/screens/vision_board_screen.dart';
import 'package:memory_palace/services/identity_view_preferences.dart';
import 'package:memory_palace/services/security_service.dart';
import 'package:memory_palace/services/storage_service.dart';
import 'package:memory_palace/services/vault_security_service.dart';
import 'package:memory_palace/theme/app_palette.dart';
import 'package:memory_palace/theme/app_theme.dart';
import 'package:memory_palace/widgets/glass_widgets.dart';

/// The app surfaces a snapshot can show.
enum AppScreen {
  journal(0),
  calendar(1),
  identity(2),
  vision(3),
  profile(4),
  editor(null),
  viewer(null),
  lock(null);

  /// Bottom-navigation index, or null for full-screen routes without the bar.
  final int? tab;
  const AppScreen(this.tab);

  /// Editor, viewer and lock screens are intentionally always dark.
  bool get alwaysDark => tab == null;
}

/// The real app, running against [data], at a fixed device size.
///
/// Each device is its own [ProviderScope] + [MaterialApp], so a slide can show
/// two devices in different themes side by side. Every platform-bound service
/// is replaced with an in-memory stand-in: there is no real storage, keychain
/// or biometric hardware under `flutter test`, and the snapshots must never
/// read a developer's own data.
class AppDevice extends StatelessWidget {
  final MockDataset data;
  final AppScreen screen;
  final Brightness brightness;

  /// Logical screen size the app lays out at (before the bezel scales it).
  final Size screenSize;

  /// Entry shown by [AppScreen.editor] / [AppScreen.viewer].
  final JournalEntry? entry;

  static const statusBarHeight = 32.0;
  static const gestureBarHeight = 18.0;

  const AppDevice({
    super.key,
    required this.data,
    required this.screen,
    required this.screenSize,
    this.brightness = Brightness.dark,
    this.entry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = brightness == Brightness.dark ? 'dark' : 'light';
    // Device-level settings (theme, lock) are served from the same synthetic
    // store. Security reads as enabled so Profile shows a protected vault.
    final store = MockDataStorageService(MockDataset(
      journalEntries: data.journalEntries,
      rankingCategories: data.rankingCategories,
      visionBoards: data.visionBoards,
      settings: data.settings.copyWith(
        theme: theme,
        securityEnabled: true,
        biometricsEnabled: screen != AppScreen.lock,
      ),
      resolvedAt: data.resolvedAt,
    ));

    final darkChrome = brightness == Brightness.dark || screen.alwaysDark;

    return SizedBox.fromSize(
      size: screenSize,
      child: ProviderScope(
        overrides: [
          // Demo mode stays OFF (so Profile's DEMO MODE switch reads off); the
          // synthetic data arrives as the "real" store instead.
          ...mockModeOverrides(
            repository: MockDataRepository.withDataset(data),
            initiallyEnabled: false,
          ),
          mockModePreferenceProvider.overrideWithValue(const _OffPreference()),
          platformStorageServiceProvider.overrideWithValue(store),
          identityViewPreferencesProvider
              .overrideWithValue(const _MemoryIdentityPreferences()),
          securityServiceProvider.overrideWithValue(_DemoSecurityService()),
          vaultSecurityServiceProvider.overrideWithValue(_DemoVaultService()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode:
              brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            const insets = EdgeInsets.only(
              top: statusBarHeight,
              bottom: gestureBarHeight,
            );
            return MediaQuery(
              data: mq.copyWith(
                size: screenSize,
                padding: insets,
                viewPadding: insets,
                viewInsets: EdgeInsets.zero,
                textScaler: TextScaler.noScaling,
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: child!),
                  // Status and gesture bars sit outside any Scaffold; the
                  // transparent Material gives their text a proper style
                  // (instead of the debug "no Material" underline).
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: Material(
                      type: MaterialType.transparency,
                      child: _StatusBar(dark: darkChrome),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _GestureBar(dark: darkChrome),
                  ),
                ],
              ),
            );
          },
          home: _home(),
        ),
      ),
    );
  }

  Widget _home() {
    switch (screen) {
      case AppScreen.editor:
        return EntryEditor(
          initialDate: entry!.date,
          initialType: entry!.type,
          initialEntry: entry,
          onSave: (_) {},
          onCancel: () {},
          tagSuggestions: const ['reflection', 'friends', 'travel', 'health'],
        );
      case AppScreen.viewer:
        return JournalViewerScreen(entry: entry!);
      case AppScreen.lock:
        return LockScreen(onUnlock: () {});
      default:
        return _Shell(tab: screen.tab!);
    }
  }
}

/// Mirrors `MainShell`: ambient orbs behind the active tab, glass nav on top.
/// (MainShell itself always opens on the first tab and animates forever, so a
/// static equivalent is used to pin any tab in place for a still frame.)
class _Shell extends StatelessWidget {
  final int tab;
  const _Shell({required this.tab});

  static const _screens = [
    JournalScreen(),
    CalendarScreen(),
    IdentityScreen(),
    VisionBoardScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned(
            top: -40,
            left: -50,
            child: AnimatedOrb(
              width: 400,
              height: 400,
              color: AppPalette.indigo.withValues(alpha: 0.15),
            ),
          ),
          Positioned(
            bottom: -115,
            right: -50,
            child: AnimatedOrb(
              width: 300,
              height: 300,
              color: AppPalette.fuchsia.withValues(alpha: 0.1),
            ),
          ),
          Positioned(
            top: 300,
            left: 225,
            child: AnimatedOrb(
              width: 250,
              height: 250,
              color: AppPalette.emerald.withValues(alpha: 0.05),
            ),
          ),
          _screens[tab],
        ],
      ),
      bottomNavigationBar: GlassNavBar(currentIndex: tab, onTap: (_) {}),
    );
  }
}

/// System UI "demo mode" status bar: 9:41, full signal, 100% battery, nothing
/// in the notification area.
class _StatusBar extends StatelessWidget {
  final bool dark;
  const _StatusBar({required this.dark});

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : AppPalette.slate900;
    return SizedBox(
      height: AppDevice.statusBarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Row(
          children: [
            Text(
              '9:41',
              style: GoogleFonts.outfit(
                color: ink,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Icon(Icons.signal_cellular_4_bar, size: 15, color: ink),
            const SizedBox(width: 4),
            Icon(Icons.wifi, size: 16, color: ink),
            const SizedBox(width: 6),
            Text(
              '100%',
              style: GoogleFonts.outfit(
                color: ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 3),
            Icon(Icons.battery_full, size: 16, color: ink),
          ],
        ),
      ),
    );
  }
}

class _GestureBar extends StatelessWidget {
  final bool dark;
  const _GestureBar({required this.dark});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppDevice.gestureBarHeight,
      child: Center(
        child: Container(
          width: 112,
          height: 4.5,
          decoration: BoxDecoration(
            color: dark
                ? Colors.white.withValues(alpha: 0.85)
                : AppPalette.slate900.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

// ─── In-memory stand-ins for platform-bound services ─────────────────────

class _OffPreference implements MockModePreference {
  const _OffPreference();
  @override
  Future<bool> read() async => false;
  @override
  Future<void> write(bool enabled) async {}
}

class _MemoryIdentityPreferences implements IdentityViewPreferences {
  const _MemoryIdentityPreferences();
  @override
  Future<IdentityViewState> read() async => IdentityViewState.defaults;
  @override
  Future<void> write(IdentityViewState state) async {}
}

/// A PIN is set and biometrics are available; nothing is ever verified.
class _DemoSecurityService implements SecurityService {
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> isPinSet() async => true;
  @override
  Future<bool> isBiometricAvailable() async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
      'Snapshot SecurityService: ${invocation.memberName} not stubbed');
}

class _DemoVaultService implements VaultSecurityService {
  @override
  Future<bool> isPasscodeSet() async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
      'Snapshot VaultSecurityService: ${invocation.memberName} not stubbed');
}
