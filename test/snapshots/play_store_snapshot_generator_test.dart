// Renders the Google Play listing graphics into <repo>/snapshots/.
//
// Not a regression test: it is a generator that happens to run on the
// flutter_test engine, which can lay out and rasterise the real app UI
// headlessly — no emulator, no device. Each PNG skips when it already exists,
// so an ordinary `flutter test` run costs nothing; see snapshots/README.md for
// how to regenerate.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:memory_palace/mock/mock_data_loader.dart';
import 'package:memory_palace/mock/mock_dataset.dart';
import 'package:memory_palace/models/types.dart';
import 'package:memory_palace/theme/app_palette.dart';

import 'support/app_device.dart';
import 'support/marketing_frame.dart';
import 'support/snapshot_fonts.dart';
import 'support/synthetic_dataset.dart';

/// One Play Console asset.
class _Slide {
  final String file;

  /// Logical canvas size and the scale that maps it to the exact pixel size.
  final Size canvas;
  final double pixelRatio;

  final Widget Function(MockDataset data) build;

  /// Optional interaction before capture (open a sheet, type a PIN…).
  final Future<void> Function(WidgetTester tester)? interact;

  const _Slide({
    required this.file,
    required this.canvas,
    required this.pixelRatio,
    required this.build,
    this.interact,
  });

  Size get pixels => canvas * pixelRatio;
}

const _feature = Size(512, 250); // ×2 → 1024×500
const _phone = Size(360, 640); // ×3 → 1080×1920
const _tablet = Size(960, 600); // ×2 → 1920×1200

JournalEntry _entry(MockDataset d, String headline) =>
    d.journalEntries.firstWhere((e) => e.headline == headline);

Widget _phoneApp(
  MockDataset d,
  AppScreen screen, {
  Brightness brightness = Brightness.dark,
  JournalEntry? entry,
}) =>
    AppDevice(
      data: d,
      screen: screen,
      brightness: brightness,
      screenSize: phoneScreen,
      entry: entry,
    );

Widget _tabletApp(MockDataset d, AppScreen screen,
        {Brightness brightness = Brightness.dark}) =>
    AppDevice(
      data: d,
      screen: screen,
      brightness: brightness,
      screenSize: tabletScreen,
    );

final _slides = <_Slide>[
  _Slide(
    file: '00_feature_graphic_1024x500.png',
    canvas: _feature,
    pixelRatio: 2,
    build: (d) => FeatureGraphic(
      leftPhone: _phoneApp(d, AppScreen.journal),
      rightPhone: _phoneApp(d, AppScreen.identity),
    ),
  ),
  _Slide(
    file: '01_journal_feed.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.menu_book_rounded,
        category: 'Private journal',
        line1: 'Your days, beautifully',
        line2: 'kept in one place',
        subtitle: 'Stories and moments in one calm, offline journal.',
      ),
      device: _phoneApp(d, AppScreen.journal),
    ),
  ),
  _Slide(
    file: '02_entry_editor.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.edit_note_rounded,
        category: 'Story & event modes',
        line1: 'Capture a moment',
        line2: 'the way it felt',
        subtitle: 'Add a mood, tags, a place and photos as you write.',
        accent: AppPalette.fuchsia,
        secondary: AppPalette.amber,
      ),
      device: _phoneApp(
        d,
        AppScreen.editor,
        // The editor's headline field is a single line at display size, so
        // a long headline is clipped mid-word; show a short one.
        entry: _entry(d, 'Coastal hike with Ravi and Meera')
            .copyWith(headline: 'Coastal hike'),
      ),
    ),
  ),
  _Slide(
    file: '03_preference_drift.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.trending_up_rounded,
        category: 'Preference drift',
        line1: 'Watch your tastes',
        line2: 'evolve over time',
        subtitle: 'Rank films, books and places, then see how they shift.',
        accent: AppPalette.emerald,
        secondary: AppPalette.indigo,
      ),
      device: _phoneApp(d, AppScreen.identity),
    ),
  ),
  _Slide(
    file: '04_calendar_recall.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.calendar_month_rounded,
        category: 'Calendar recall',
        line1: 'Every day you lived,',
        line2: 'one tap away',
        subtitle: 'Stories and events, marked day by day.',
        secondary: AppPalette.emerald,
      ),
      device: _phoneApp(d, AppScreen.calendar),
    ),
    interact: (tester) async {
      await tester.tap(
        find.text('${DateTime.now().day}').hitTestable().first,
        warnIfMissed: false,
      );
    },
  ),
  _Slide(
    file: '05_vision_board.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.auto_awesome,
        category: 'Vision board',
        line1: 'Picture the year',
        line2: "you're building",
        subtitle: 'Pin goals with images and tick them off as you go.',
        accent: AppPalette.amber,
        secondary: AppPalette.rose,
      ),
      device: _phoneApp(d, AppScreen.vision),
    ),
  ),
  _Slide(
    file: '06_insights.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.insights_rounded,
        category: 'Insights',
        line1: 'See your streaks',
        line2: 'and patterns grow',
        subtitle: 'Weekly activity, top moods and word counts at a glance.',
        accent: AppPalette.rose,
        secondary: AppPalette.fuchsia,
      ),
      device: _phoneApp(d, AppScreen.profile),
    ),
    interact: (tester) => _scrollMainList(tester, 160),
  ),
  _Slide(
    file: '07_private_by_design.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => PhoneSlide(
      copy: const SlideCopy(
        icon: Icons.lock_rounded,
        category: 'Private by design',
        line1: 'Locked with your PIN,',
        line2: 'kept on your device',
        subtitle: 'Offline-first, with biometric unlock and a Privacy Vault.',
        accent: AppPalette.emerald,
        secondary: AppPalette.indigo,
      ),
      device: _phoneApp(d, AppScreen.lock),
    ),
    interact: (tester) async {
      for (final digit in ['2', '5', '8']) {
        await tester.tap(find.text(digit).last, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 400));
      }
    },
  ),
  _Slide(
    file: '08_dark_and_light.png',
    canvas: _phone,
    pixelRatio: 3,
    build: (d) => DuoPhoneSlide(
      copy: const SlideCopy(
        icon: Icons.palette_outlined,
        category: 'Make it yours',
        line1: 'Dark or light,',
        line2: 'designed for you',
        subtitle: 'Glass-inspired themes, or follow your system setting.',
        accent: AppPalette.fuchsia,
        secondary: AppPalette.indigo,
      ),
      left: _phoneApp(d, AppScreen.journal),
      right: _phoneApp(d, AppScreen.journal, brightness: Brightness.light),
      leftLabel: 'Dark',
      rightLabel: 'Light',
    ),
  ),
  _Slide(
    file: '09_tablet_journal.png',
    canvas: _tablet,
    pixelRatio: 2,
    build: (d) => TabletSlide(
      copy: const SlideCopy(
        icon: Icons.tablet_android_rounded,
        category: 'Tablet ready',
        line1: 'Room to reflect',
        line2: 'on bigger screens',
        subtitle: 'The same private journal, comfortably laid out on tablets.',
      ),
      bullets: const [
        (Icons.timeline_rounded, 'Stories and events on one timeline'),
        (Icons.search_rounded, 'Search, tags and mood filters'),
        (Icons.wifi_off_rounded, 'Works fully offline'),
      ],
      device: _tabletApp(d, AppScreen.journal),
    ),
  ),
  _Slide(
    file: '10_tablet_identity.png',
    canvas: _tablet,
    pixelRatio: 2,
    build: (d) => TabletSlide(
      copy: const SlideCopy(
        icon: Icons.leaderboard_rounded,
        category: 'Identity snapshots',
        line1: 'Everything you love,',
        line2: 'ranked your way',
        subtitle: 'Films, books, places and people, each with its own list.',
        accent: AppPalette.emerald,
        secondary: AppPalette.indigo,
      ),
      bullets: const [
        (Icons.drag_indicator_rounded, 'Drag to re-rank, drift is recorded'),
        (Icons.star_rounded, 'Ratings, notes and cover images'),
        (Icons.light_mode_outlined, 'Light and dark themes'),
      ],
      device: _tabletApp(d, AppScreen.identity, brightness: Brightness.light),
    ),
  ),
];

void main() {
  final outDir = Directory('snapshots');
  final regenerate = File('snapshots/.regenerate').existsSync();
  final onCi = Platform.environment['CI'] == 'true';

  String? skipReason(_Slide s) {
    if (onCi) return 'Play Store snapshots are never rendered on CI';
    if (!regenerate && File('snapshots/${s.file}').existsSync()) {
      return 'exists (create snapshots/.regenerate to re-render)';
    }
    return null;
  }

  final pending = _slides.where((s) => skipReason(s) == null).toList();
  final fontCache = Directory('.dart_tool/snapshot_fonts');
  final artDir = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}dayvault_snapshot_art',
  );
  late MockDataset data;

  setUpAll(() async {
    if (pending.isEmpty) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    await SnapshotFonts.ensureCached(fontCache);
    await SnapshotFonts.load(fontCache);
    final base = await MockDataLoader().load(now: DateTime.now());
    data = await SyntheticDataset.build(base, artDir);
    outDir.createSync(recursive: true);
  });

  tearDownAll(() {
    if (artDir.existsSync()) artDir.deleteSync(recursive: true);
  });

  for (final slide in _slides) {
    final reason = skipReason(slide);
    testWidgets(
      slide.file,
      skip: reason != null,
      (tester) async {
        tester.view.physicalSize = slide.pixels;
        tester.view.devicePixelRatio = slide.pixelRatio;
        addTearDown(tester.view.reset);

        final boundary = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(
                  size: slide.canvas,
                  devicePixelRatio: slide.pixelRatio,
                ),
                child: slide.build(data),
              ),
            ),
          ),
        );

        await _settle(tester);
        if (slide.interact != null) {
          await slide.interact!(tester);
          await _settle(tester);
        }

        final png = await tester.runAsync(() async {
          final render = boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: slide.pixelRatio);
          expect(
            Size(image.width.toDouble(), image.height.toDouble()),
            slide.pixels,
            reason: '${slide.file} must be exactly ${slide.pixels}',
          );
          final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          final width = image.width;
          final height = image.height;
          image.dispose();
          // Play Console requires 24-bit PNGs with no alpha channel; Flutter's
          // own PNG encoder always writes RGBA, so re-encode as RGB.
          final rgb = img
              .Image.fromBytes(
                width: width,
                height: height,
                bytes: rgba!.buffer,
                numChannels: 4,
              )
              .convert(numChannels: 3);
          return img.encodePng(rgb, level: 9);
        });
        File('${outDir.path}/${slide.file}').writeAsBytesSync(png!);

        // Unmount and run out any debounce/idle timers the screens started,
        // so the binding's "no pending timers" invariant holds.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(minutes: 5));
      },
    );
  }
}

/// Scroll the screen's main vertical list to [offset] logical pixels.
Future<void> _scrollMainList(WidgetTester tester, double offset) async {
  final scrollables = find.byType(Scrollable).evaluate().where((e) {
    final state = (e as StatefulElement).state as ScrollableState;
    return state.axisDirection == AxisDirection.down &&
        state.position.maxScrollExtent > 0;
  });
  final state = (scrollables.first as StatefulElement).state as ScrollableState;
  state.position.jumpTo(offset.clamp(0, state.position.maxScrollExtent));
  await tester.pump();
}

/// Let async data loads, image decodes and entrance animations finish.
///
/// `pumpAndSettle` cannot be used: real I/O (file images, font bytes) only
/// progresses in a real async zone, and some screens run indefinite
/// animations. So alternate short real-time waits with fake-clock pumps,
/// precaching every on-screen image in between.
Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 250));
    }
    final images = find.byType(Image).evaluate().toList();
    await tester.runAsync(() async {
      for (final element in images) {
        final widget = element.widget as Image;
        await precacheImage(widget.image, element, onError: (_, __) {});
      }
    });
  }
  await tester.pump(const Duration(seconds: 1));
}
