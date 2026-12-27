import 'dart:io';

import 'package:memory_palace/mock/mock_dataset.dart';
import 'package:memory_palace/models/types.dart';

import 'procedural_art.dart';

/// A copyright-safe, screenshot-ready copy of the demo dataset.
///
/// The shipped demo fixtures (`assets/mock/`) are written for developers: they
/// rank real films, books and albums and point at stock photos by URL. None of
/// that may appear in a store listing. This derives a marketing dataset from
/// them *without modifying the fixtures*:
///
/// * real titles and creators are swapped for invented ones;
/// * every image reference — journal photos, ranking covers, vision pins — is
///   replaced by procedurally painted artwork written to a temp directory, and
///   covers are added to items that had none so the screens look lived-in;
/// * the most recent entries are moved onto consecutive days, so the streak,
///   the calendar and the weekly chart show an active journal rather than
///   gaps.
class SyntheticDataset {
  SyntheticDataset._();

  /// Fictional replacements, keyed by the fixture's original item name.
  static const _renames = <String, (String, String)>{
    // Films
    'In the Mood for Love': ('The Lantern Hours', 'Imani Okafor, 2019'),
    'Arrival': ('Signal Garden', 'Tomas Reyes, 2021'),
    'Past Lives': ('Two Summers North', 'Hana Seo, 2023'),
    'Spirited Away': ('The Paper Kite', 'Ren Aoki, 2016'),
    'Before Sunset': ('Last Train to Vela', 'Lucien Marr, 2012'),
    'Paddington 2': ('A Bear Called Biscuit', 'Ollie Grant, 2018'),
    // Books
    'The Dispossessed': ('The Unwalled City', 'Ines Calder'),
    'Piranesi': ('House of Tides', 'Saoirse Quill'),
    'The Overstory': ('Rings of the Old Wood', 'Martin Hale'),
    'Thinking in Systems': ('Loops and Levers', 'Dana Whitfield'),
    'A Psalm for the Wild-Built': ('Song for a Patient Machine', 'Bea Lorne'),
    // Albums
    'For Emma, Forever Ago': ('Cabin Weather', 'North Pine, 2008'),
    'In Rainbows': ('Prism Hours', 'The Glass Choir, 2007'),
    'Blue': ('Indigo Letters', 'June Avalon, 1972'),
    'Promises': ('Slow Constellations', 'Tidewater Ensemble, 2021'),
    // A real restaurant name
    'Koya Ramen Bar': ('Kumo Ramen Bar', ''),
  };

  static const _headlineRenames = <String, String>{
    'Finished the Le Guin, started it again':
        'Finished the novel, started it again',
  };

  static const displayName = 'Aria Sen';

  /// Consecutive days, ending today, that the newest entries are moved onto.
  static const _streakDays = 12;

  /// Entries placed on today itself.
  static const _entriesToday = 3;

  /// Build the dataset. Must run in a real async zone (it rasterises art).
  static Future<MockDataset> build(MockDataset base, Directory artDir) async {
    artDir.createSync(recursive: true);
    final art = _ArtWriter(artDir);

    final entries = await _entries(base, art);
    final categories = await _categories(base, art);
    final boards = await _boards(base, art);

    return MockDataset(
      journalEntries: List.unmodifiable(entries),
      rankingCategories: List.unmodifiable(categories),
      visionBoards: List.unmodifiable(boards),
      settings: base.settings.copyWith(username: displayName),
      resolvedAt: base.resolvedAt,
    );
  }

  static Future<List<JournalEntry>> _entries(
    MockDataset base,
    _ArtWriter art,
  ) async {
    final now = base.resolvedAt;
    final sorted = [...base.journalEntries]
      ..sort((a, b) => b.date.compareTo(a.date));

    final result = <JournalEntry>[];
    // Only feed entries count towards the streak and appear on the calendar;
    // vault (private) entries keep their original, older dates.
    // The newest [_entriesToday] land on today so the calendar's day sheet
    // has a full timeline to show; the rest fill one day each, going back.
    var feedIndex = 0;
    for (var i = 0; i < sorted.length; i++) {
      var e = sorted[i];

      final day = feedIndex < _entriesToday
          ? 0
          : feedIndex - _entriesToday + 1;
      if (!e.isPrivate && day < _streakDays) {
        var date = DateTime(now.year, now.month, now.day - day, e.date.hour,
            e.date.minute);
        if (date.isAfter(now)) {
          date = now.subtract(Duration(minutes: 50 * (feedIndex + 1)));
        }
        e = e.copyWith(date: date);
      }
      if (!e.isPrivate) feedIndex++;

      e = e.copyWith(headline: _headlineRenames[e.headline] ?? e.headline);

      final images = <ImageReference>[];
      for (var k = 0; k < e.images.length; k++) {
        images.add(await art.write(
          'entry_${e.id}_$k',
          style: _styleForTags(e.tags, k),
          width: 960,
          height: 640,
        ));
      }
      result.add(e.copyWith(images: images));
    }
    return result;
  }

  static ArtStyle _styleForTags(List<String> tags, int k) {
    if (tags.contains('travel')) return k.isEven ? ArtStyle.landscape : ArtStyle.waves;
    if (tags.contains('music')) return ArtStyle.aurora;
    if (tags.contains('food')) return ArtStyle.bloom;
    if (tags.contains('celebration')) return ArtStyle.skyline;
    if (tags.contains('work')) return ArtStyle.rings;
    if (tags.contains('milestones')) return ArtStyle.waves;
    return ArtStyle.landscape;
  }

  static Future<List<RankingCategory>> _categories(
    MockDataset base,
    _ArtWriter art,
  ) async {
    final result = <RankingCategory>[];
    for (final c in base.rankingCategories) {
      final items = <RankedItem>[];
      for (var i = 0; i < c.items.length; i++) {
        var item = c.items[i];
        final rename = _renames[item.name];
        if (rename != null) {
          item = item.copyWith(
            name: rename.$1,
            subtitle: rename.$2.isEmpty ? item.subtitle : rename.$2,
          );
        }
        item = item.copyWith(
          image: await art.write(
            'rank_${item.id}',
            style: _styleForCategory(c.id, i),
            width: 600,
            height: 800,
          ),
        );
        items.add(item);
      }
      result.add(c.copyWith(items: items));
    }
    return result;
  }

  static ArtStyle _styleForCategory(String id, int i) {
    switch (id) {
      case 'movies':
        return i.isEven ? ArtStyle.rings : ArtStyle.skyline;
      case 'books':
        return ArtStyle.bloom;
      case 'places':
        return i.isEven ? ArtStyle.landscape : ArtStyle.waves;
      case 'restaurants':
        return i.isEven ? ArtStyle.bloom : ArtStyle.rings;
      default:
        return ArtStyle.aurora;
    }
  }

  static Future<List<VisionBoard>> _boards(
    MockDataset base,
    _ArtWriter art,
  ) async {
    const cycle = [
      ArtStyle.rings,
      ArtStyle.waves,
      ArtStyle.landscape,
      ArtStyle.aurora,
      ArtStyle.bloom,
      ArtStyle.skyline,
    ];
    final result = <VisionBoard>[];
    for (final board in base.visionBoards) {
      final items = <VisionBoardItem>[];
      for (var i = 0; i < board.items.length; i++) {
        final item = board.items[i];
        items.add(item.copyWith(images: [
          await art.write(
            'vision_${item.id}',
            style: cycle[i % cycle.length],
            width: 800,
            height: 1000,
          ),
        ]));
      }
      result.add(board.copyWith(items: items));
    }
    return result;
  }
}

/// Writes procedural artwork to disk and hands back a file reference to it,
/// exactly the kind of reference a user-picked photo produces.
class _ArtWriter {
  final Directory dir;
  int _n = 0;

  _ArtWriter(this.dir);

  Future<ImageReference> write(
    String name, {
    required ArtStyle style,
    required int width,
    required int height,
  }) async {
    final seed = name.hashCode & 0x7fffffff;
    final palette = ArtPalettes.all[_n++ % ArtPalettes.all.length];
    final bytes = await renderArtPng(
      style: style,
      seed: seed,
      palette: palette,
      width: width,
      height: height,
    );
    final file = File('${dir.path}${Platform.pathSeparator}$name.png');
    await file.writeAsBytes(bytes);
    return ImageReference(
      source: file.absolute.path,
      type: ImageSourceType.filePath,
      displayName: 'Artwork',
    );
  }
}
