import 'dart:math' as math;

import 'package:bible_games/design_system/bible_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('text and button pairings meet WCAG AA contrast', () {
    final pairs = <(Color, Color, String)>[
      (BibleColors.ink, BibleColors.background, 'ink on cream'),
      (BibleColors.muted, BibleColors.background, 'muted on cream'),
      (BibleColors.surface, BibleColors.primary, 'white on primary'),
      (BibleColors.ink, BibleColors.surface, 'ink on white'),
      (BibleColors.muted, BibleColors.surface, 'muted on white'),
      (BibleColors.success, BibleColors.surface, 'success on white'),
      (BibleColors.error, BibleColors.surface, 'error on white'),
      (BibleColors.ink, BibleColors.primarySoft, 'ink on selected'),
    ];
    for (final (foreground, background, label) in pairs) {
      expect(contrastRatio(foreground, background), greaterThanOrEqualTo(4.5), reason: label);
    }
  });
}

double contrastRatio(Color foreground, Color background) {
  final lighter = math.max(_luminance(foreground), _luminance(background));
  final darker = math.min(_luminance(foreground), _luminance(background));
  return (lighter + 0.05) / (darker + 0.05);
}

double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.04045 ? value / 12.92 : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) + 0.7152 * channel(color.g) + 0.0722 * channel(color.b);
}
