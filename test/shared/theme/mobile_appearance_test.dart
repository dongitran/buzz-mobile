import 'package:buzz/shared/theme/avatar_palette.dart';
import 'package:buzz/shared/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('desktop surface and text roles match in both modes', () {
    final light = mobileAppearanceTheme(Brightness.light, 'neutral');
    final dark = mobileAppearanceTheme(Brightness.dark, 'neutral');
    expect(light.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(light.colorScheme.onSurface, const Color(0xFF0A0A0A));
    expect(light.colorScheme.onSurfaceVariant, const Color(0xFF646464));
    expect(light.colorScheme.outline, const Color(0xFFE8E8E8));
    expect(dark.colorScheme.surface, const Color(0xFF000000));
    expect(dark.colorScheme.onSurface, const Color(0xFFFFFFFF));
    expect(dark.colorScheme.onSurfaceVariant, const Color(0xFFC7C7C7));
    expect(dark.colorScheme.outline, const Color(0xFF1A1A1A));
  });

  test('people keep their colour, and white initials read on every one', () {
    for (final color in avatarPalette) {
      expect(_contrast(color, Colors.white), greaterThanOrEqualTo(4.5));
    }
    final seeds = [for (var i = 0; i < 64; i++) i.toRadixString(16) * 32];
    final colors = {for (final seed in seeds) avatarColorFor(seed)};
    expect(colors.length, greaterThan(avatarPalette.length ~/ 2));
    expect(avatarColorFor('ABC'), avatarColorFor('abc'));
  });

  for (final brightness in Brightness.values) {
    test('the accent reads as text and under text in $brightness', () {
      final scheme = mobileAppearanceTheme(brightness, 'neutral').colorScheme;
      expect(
        _contrast(scheme.primary, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(scheme.primary, scheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
      // The action of a snackbar.
      expect(
        _contrast(scheme.inversePrimary, scheme.inverseSurface),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('chat colors do not recolor controls in $brightness', () {
      final base = mobileAppearanceTheme(brightness, 'neutral');
      for (final accent in accentColors) {
        final theme = mobileAppearanceTheme(brightness, accent.wireValue);
        expect(theme.colorScheme, base.colorScheme);
        final fill = theme.extension<ChatColors>()!.outgoing;
        final foreground = theme.extension<ChatColors>()!.foreground;
        expect(_contrast(fill, foreground), greaterThanOrEqualTo(4.5));
      }
    });
  }
}

double _contrast(Color one, Color other) {
  final a = one.computeLuminance();
  final b = other.computeLuminance();
  return a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
}
