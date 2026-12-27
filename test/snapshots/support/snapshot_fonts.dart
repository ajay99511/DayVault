import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Real typography for headless snapshot rendering.
///
/// `flutter test` draws every glyph it has no font for as a solid box, so a
/// screenshot rendered naively would show the app's Outfit / Libre Baskerville
/// text as rows of rectangles. This makes the actual fonts available without
/// touching the app:
///
/// * The static TTFs `google_fonts` would download at runtime are fetched once
///   from fonts.gstatic.com into `.dart_tool/snapshot_fonts/` (git-ignored) and
///   verified against the SHA-256 pinned below — the same hashes the
///   `google_fonts` package itself pins. Nothing is committed to the repo.
/// * `path_provider` is pointed at that cache, so `google_fonts`' own loader
///   finds the files on "disk" and serves them exactly as on a device.
/// * Material Icons (from the test bundle's FontManifest) and Noto Emoji (for
///   the mood indicators) are loaded directly.
///
/// All fonts used are licensed under the SIL Open Font License.
class SnapshotFonts {
  SnapshotFonts._();

  /// `<family>_<variant>` (the key google_fonts loads under) → file SHA-256.
  static const _googleFonts = <String, String>{
    'Outfit_100':
        '7862cd4b53431575b32ae6509a15cb714d274bde8088481d858a1795cd7b7c0e',
    'Outfit_200':
        'ffb3337923f8f928ad02b0ed5170bc6d3f57595453b0e8fd2d822552c06fd9eb',
    'Outfit_300':
        'd50dc4a5ec5b238e67bd0ca121356315cec4f7bceaebb9cc68b3c7b88be34427',
    'Outfit_regular':
        'b667551a8e7d406c089cb2fdf754f2fddfb1dc256a33fcc06c690965c6b9d5d7',
    'Outfit_500':
        '593c02128a0077461e58f5c86a2432a3894ad365c8302f13120fc17b2c4aad88',
    'Outfit_600':
        '3b9c6753e282f674c8acfa64c24eba2057c1c123830595cba4e3adbf8c5e9f24',
    'Outfit_700':
        '8d3a851bbdbcef9f4e7bbee2ffdb74271a80d745c40dbb68888e5759d5976477',
    'Outfit_800':
        '95f91a67031e82a8ddcdbac44fcf4fff74e58f1e017f1759f90087390922f14a',
    'Outfit_900':
        'f1d36e271d33f7c75eca8ea0c0192635ae255c4b0d39fb5a49779f42a53bcdb7',
    'LibreBaskerville_regular':
        'da3c66f8c68b65d31611ad23cc7699924b3525ad8cc0e29cd36e3da5be1c7b23',
    'LibreBaskerville_italic':
        '9968638d0769bbcfa14c179f011f7c79b162f9a63405c2bf79376367538ceeae',
    'LibreBaskerville_700':
        '86914ab6f48f701c8f0eeb2665404b36d9a9f4f5123d18779efa529a98c511c3',
  };

  // Monochrome Noto Emoji. The flutter_test engine does not paint colour
  // glyphs at all — neither the bitmap (CBDT) nor the vector (COLRv1) build of
  // Noto Color Emoji draws anything — so mood emoji render as clean line art.
  static const _emojiKey = 'NotoEmoji_regular';
  static const _emojiHash =
      'bc11c3a417c412df752565be8c4c619415bf1858bbb15a8654242af597a63e5b';

  static const _pathProviderChannel =
      MethodChannel('plugins.flutter.io/path_provider');

  /// Font family used by the marketing frame's own copy (not the app UI).
  static const marketingFamily = 'SnapshotOutfit';

  static File _file(Directory cache, String key, String hash) =>
      File('${cache.path}${Platform.pathSeparator}${key}_$hash.ttf');

  /// Download any missing font into [cache], verifying each against its hash.
  ///
  /// Must run in a real async zone (e.g. `setUpAll`, or `tester.runAsync`).
  static Future<void> ensureCached(Directory cache) async {
    cache.createSync(recursive: true);
    final wanted = {..._googleFonts, _emojiKey: _emojiHash};
    final missing = wanted.entries
        .where((e) => !_file(cache, e.key, e.value).existsSync())
        .toList();
    if (missing.isEmpty) return;

    // flutter_test replaces HttpClient with one that answers every request
    // with HTTP 400. The base HttpOverrides restores the real client for the
    // duration of the download only.
    await HttpOverrides.runWithHttpOverrides(() async {
      final client = HttpClient();
      try {
        for (final font in missing) {
          final url = Uri.parse('https://fonts.gstatic.com/s/a/${font.value}.ttf');
          final request = await client.getUrl(url);
          final response = await request.close();
          if (response.statusCode != 200) {
            throw StateError('Font download failed (${response.statusCode}): $url');
          }
          final bytes = await response.fold<List<int>>(
            <int>[],
            (all, chunk) => all..addAll(chunk),
          );
          final digest = sha256.convert(bytes).toString();
          if (digest != font.value) {
            throw StateError('Checksum mismatch for ${font.key}: $digest');
          }
          await _file(cache, font.key, font.value).writeAsBytes(bytes);
        }
      } finally {
        client.close();
      }
    }, _RealNetwork());
  }

  /// Make every font available to the test engine. Call once, after
  /// [ensureCached], before the first pump.
  static Future<void> load(Directory cache) async {
    GoogleFonts.config.allowRuntimeFetching = false;

    // google_fonts looks for previously downloaded fonts in the application
    // support directory; answer that lookup with the cache.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, (call) async {
      return cache.path;
    });

    Future<ByteData> bytesOf(String key, String hash) async {
      final data = await _file(cache, key, hash).readAsBytes();
      return ByteData.sublistView(data);
    }

    // Icon fonts (MaterialIcons, package fonts) from the test asset bundle.
    final manifest = json.decode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<dynamic>;
    for (final family in manifest.cast<Map<String, dynamic>>()) {
      final loader = FontLoader(family['family'] as String);
      for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }

    final emoji = await bytesOf(_emojiKey, _emojiHash);

    // google_fonts styles carry `fontFamilyFallback: [<family>]`. Registering
    // the emoji font under those bare family names is what lets a mood emoji
    // inside an Outfit string resolve to a real glyph: flutter_test has no
    // system font fallback to find it otherwise.
    for (final family in ['Outfit', 'LibreBaskerville']) {
      await (FontLoader(family)..addFont(Future.value(emoji))).load();
    }

    // Any text left on the platform default resolves to Outfit rather than
    // the test font's placeholder boxes.
    final roboto = FontLoader('Roboto');
    for (final entry in _googleFonts.entries) {
      if (entry.key.startsWith('Outfit_')) {
        roboto.addFont(bytesOf(entry.key, entry.value));
      }
    }
    await roboto.load();

    // The marketing frame's own text: every Outfit weight under one family so
    // FontWeight selects the right file.
    final outfit = FontLoader('SnapshotOutfit');
    for (final entry in _googleFonts.entries) {
      if (entry.key.startsWith('Outfit_')) {
        outfit.addFont(bytesOf(entry.key, entry.value));
      }
    }
    outfit.addFont(Future.value(emoji));
    await outfit.load();

    // Resolve every google_fonts variant now, while in a real async zone, so
    // the very first frame is laid out with real metrics. Text measured with
    // the wide test font would overflow and report errors before the real
    // font arrived.
    for (final weight in const [
      FontWeight.w100,
      FontWeight.w200,
      FontWeight.w300,
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
      FontWeight.w800,
      FontWeight.w900,
    ]) {
      GoogleFonts.outfit(fontWeight: weight);
    }
    GoogleFonts.libreBaskerville();
    GoogleFonts.libreBaskerville(fontStyle: FontStyle.italic);
    GoogleFonts.libreBaskerville(fontWeight: FontWeight.w700);
    await GoogleFonts.pendingFonts();
  }
}

/// The unmodified dart:io networking stack.
class _RealNetwork extends HttpOverrides {}
