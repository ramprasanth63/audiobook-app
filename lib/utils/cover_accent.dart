import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';

/// Picks an accent color from a cover's [palette].
///
/// Guards against a small but highly-saturated corner badge (e.g. the yellow
/// "Only from Audible" banner) hijacking the result. PaletteGenerator's
/// "vibrant" target is scored mostly on saturation, so a tiny vivid badge can
/// outrank the dominant artwork color - turning a mostly-blue cover's accent
/// yellow. When the vibrant swatch covers only a small slice of the cover
/// relative to the dominant color, we treat it as a badge and fall back to the
/// most prominent swatch that still reads as a real color. Genuinely vibrant
/// covers (where the vivid color IS a large share of the image) are unaffected.
Color? accentFromCoverPalette(PaletteGenerator palette) {
  final vibrant = palette.vibrantColor ??
      palette.lightVibrantColor ??
      palette.darkVibrantColor;
  final dominant = palette.dominantColor;

  if (vibrant != null &&
      dominant != null &&
      vibrant.population < dominant.population * 0.4) {
    final colorful = _mostProminentColorful(palette);
    if (colorful != null) return colorful;
    return dominant.color;
  }

  return vibrant?.color ??
      dominant?.color ??
      (palette.colors.isEmpty ? null : palette.colors.first);
}

/// Mean brightness of the top strip of a blurred cover - the strip the
/// player's progress row sits on. Read from the small blurred image the cards
/// already keep, and only every fourth pixel, so this is a few thousand
/// samples once per cover.
///
/// Deliberately averages the gamma-encoded bytes rather than linearising them:
/// the threshold this feeds is about what the eye reads as light or dark, and
/// mid-grey should land near the middle.
Future<double?> topStripLuminance(ui.Image image) async {
  try {
    final rows = (image.height * 0.28).round().clamp(1, image.height);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    final bytes = data.buffer.asUint8List();
    var total = 0.0;
    var count = 0;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < image.width; x += 4) {
        final i = (y * image.width + x) * 4;
        if (i + 2 >= bytes.length) break;
        total +=
            (0.2126 * bytes[i] + 0.7152 * bytes[i + 1] + 0.0722 * bytes[i + 2]) /
            255.0;
        count++;
      }
    }
    return count == 0 ? null : total / count;
  } catch (_) {
    return null;
  }
}

/// What the eye actually sees when a [scrim] at [scrimAlpha] is laid over
/// artwork of [artworkLuminance].
double scrimmedLuminance(
  double artworkLuminance,
  Color scrim,
  double scrimAlpha,
) =>
    artworkLuminance * (1 - scrimAlpha) +
    scrim.computeLuminance() * scrimAlpha;

/// Ink and its shadow for text drawn on a backdrop of [luminance].
///
/// The player's elapsed/percent/remaining row used to take its color from the
/// app theme, which says nothing about the cover behind it: a pale cover in
/// dark mode left white text on a near-white backdrop, which is what a user
/// reported as unreadable. Choosing by what is actually behind the text fixes
/// it in both directions, and needs no setting.
({Color ink, Color shadow}) inkForLuminance(double luminance) {
  final useLightInk = luminance < 0.45;
  return (
    ink: useLightInk
        ? Colors.white.withValues(alpha: 0.82)
        : Colors.black.withValues(alpha: 0.72),
    shadow: useLightInk
        ? Colors.black.withValues(alpha: 0.6)
        : Colors.white.withValues(alpha: 0.6),
  );
}

/// Highest-population swatch that still reads as a color - skips grey, near
/// white and near black so the fallback accent matches the artwork rather than
/// washing out.
Color? _mostProminentColorful(PaletteGenerator palette) {
  PaletteColor? best;
  for (final pc in palette.paletteColors) {
    final hsv = HSVColor.fromColor(pc.color);
    if (hsv.saturation < 0.15) continue; // grey / white / black
    if (hsv.value < 0.12) continue; // near black
    if (best == null || pc.population > best.population) best = pc;
  }
  return best?.color;
}

/// Curated palette and visual styling for books that do not have cover art.
class BookPalette {
  final Color primary;
  final Color secondary;
  final List<Color> gradientColors;
  final Color accentIconColor;
  final IconData motifIcon;
  final String genreBadge;

  const BookPalette({
    required this.primary,
    required this.secondary,
    required this.gradientColors,
    required this.accentIconColor,
    required this.motifIcon,
    required this.genreBadge,
  });
}

/// Generates or resolves a tailored luxury palette for a book based on its title and author.
BookPalette bookPaletteFor(String? title, String? author) {
  final cleanTitle = (title ?? '').toLowerCase().trim();

  // 1. Classical Epics
  if (cleanTitle.contains('mahabharat') || cleanTitle.contains('mahabarath')) {
    return const BookPalette(
      primary: Color(0xFFFFB300), // Royal Gold
      secondary: Color(0xFFC2185B), // Deep Crimson
      gradientColors: [Color(0xFF2A0914), Color(0xFF5E1228), Color(0xFFB71C1C)],
      accentIconColor: Color(0xFFFFD54F),
      motifIcon: Icons.military_tech_rounded,
      genreBadge: 'ANCIENT SANSKRIT EPIC',
    );
  }

  if (cleanTitle.contains('ramayan')) {
    return const BookPalette(
      primary: Color(0xFFFF9800), // Sacred Amber
      secondary: Color(0xFF7B1FA2), // Royal Purple
      gradientColors: [Color(0xFF250730), Color(0xFF541240), Color(0xFFE65100)],
      accentIconColor: Color(0xFFFFE082),
      motifIcon: Icons.wb_sunny_rounded,
      genreBadge: 'SACRED EPIC • VALMIKI',
    );
  }

  // 2. Personal Finance & Wealth
  if (cleanTitle.contains('rich dad')) {
    return const BookPalette(
      primary: Color(0xFF26A69A), // Wealth Emerald
      secondary: Color(0xFFFFD54F), // Gold Accent
      gradientColors: [Color(0xFF031A12), Color(0xFF0B3828), Color(0xFF00695C)],
      accentIconColor: Color(0xFFFFD54F),
      motifIcon: Icons.trending_up_rounded,
      genreBadge: 'FINANCIAL MASTERPIECE',
    );
  }

  if (cleanTitle.contains('psychology of money')) {
    return const BookPalette(
      primary: Color(0xFF00ACC1), // Mind Cyan
      secondary: Color(0xFF1976D2), // Sapphire
      gradientColors: [Color(0xFF061426), Color(0xFF0B2D4A), Color(0xFF006064)],
      accentIconColor: Color(0xFF80DEEA),
      motifIcon: Icons.psychology_rounded,
      genreBadge: 'TIMELESS WEALTH LESSONS',
    );
  }

  // 3. Procedural Luxury Fallbacks
  const fallbackPalettes = [
    BookPalette(
      primary: Color(0xFFAB47BC),
      secondary: Color(0xFF7E57C2),
      gradientColors: [Color(0xFF1F0D3D), Color(0xFF4A154B), Color(0xFF7B1FA2)],
      accentIconColor: Color(0xFFE1BEE7),
      motifIcon: Icons.auto_stories_rounded,
      genreBadge: 'AUDIO EDITION',
    ),
    BookPalette(
      primary: Color(0xFF26A69A),
      secondary: Color(0xFF42A5F5),
      gradientColors: [Color(0xFF051C1B), Color(0xFF0E3E3B), Color(0xFF00695C)],
      accentIconColor: Color(0xFF80CBC4),
      motifIcon: Icons.explore_rounded,
      genreBadge: 'ESSENTIAL LISTENING',
    ),
    BookPalette(
      primary: Color(0xFFFF7043),
      secondary: Color(0xFFFFB74D),
      gradientColors: [Color(0xFF26120B), Color(0xFF522213), Color(0xFFD84315)],
      accentIconColor: Color(0xFFFFCCBC),
      motifIcon: Icons.lightbulb_rounded,
      genreBadge: 'FEATURED AUDIOBOOK',
    ),
    BookPalette(
      primary: Color(0xFFEC407A),
      secondary: Color(0xFFAB47BC),
      gradientColors: [Color(0xFF260A18), Color(0xFF541434), Color(0xFFAD1457)],
      accentIconColor: Color(0xFFF8BBD0),
      motifIcon: Icons.favorite_rounded,
      genreBadge: 'LITERARY SELECTION',
    ),
    BookPalette(
      primary: Color(0xFF42A5F5),
      secondary: Color(0xFF26C6DA),
      gradientColors: [Color(0xFF07172B), Color(0xFF0D3259), Color(0xFF1565C0)],
      accentIconColor: Color(0xFFBBDEFB),
      motifIcon: Icons.headphones_rounded,
      genreBadge: 'ORIGINAL RECORDING',
    ),
    BookPalette(
      primary: Color(0xFF66BB6A),
      secondary: Color(0xFF9CCC65),
      gradientColors: [Color(0xFF091C0F), Color(0xFF143D1F), Color(0xFF2E7D32)],
      accentIconColor: Color(0xFFC8E6C9),
      motifIcon: Icons.park_rounded,
      genreBadge: 'CURATED CLASSIC',
    ),
    BookPalette(
      primary: Color(0xFFFFCA28),
      secondary: Color(0xFFFF7043),
      gradientColors: [Color(0xFF241C06), Color(0xFF4A380C), Color(0xFFB26A00)],
      accentIconColor: Color(0xFFFFECB3),
      motifIcon: Icons.star_rounded,
      genreBadge: 'EDITOR\'S PICK',
    ),
    BookPalette(
      primary: Color(0xFF7E57C2),
      secondary: Color(0xFFEC407A),
      gradientColors: [Color(0xFF180F33), Color(0xFF381F69), Color(0xFF512DA8)],
      accentIconColor: Color(0xFFD1C4E9),
      motifIcon: Icons.menu_book_rounded,
      genreBadge: 'MODERN MASTERPIECE',
    ),
  ];

  final hashStr = '$title-$author';
  int hash = 0;
  for (var i = 0; i < hashStr.length; i++) {
    hash = (hash * 31 + hashStr.codeUnitAt(i)) & 0x7FFFFFFF;
  }
  return fallbackPalettes[hash % fallbackPalettes.length];
}
