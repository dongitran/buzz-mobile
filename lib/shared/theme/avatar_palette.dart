import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

/// Fills for people who have no picture. White text reads on each at 4.5:1 or
/// more, and they stand apart on a white page and on a black one.
const avatarPalette = [
  Color(0xFFB91C1C), // red
  Color(0xFFC2410C), // orange
  Color(0xFFA16207), // amber
  Color(0xFF15803D), // green
  Color(0xFF0F766E), // teal
  Color(0xFF0E7490), // cyan
  Color(0xFF1D4ED8), // blue
  Color(0xFF4338CA), // indigo
  Color(0xFF7E22CE), // purple
  Color(0xFFBE185D), // pink
];

/// The colour of [seed], a pubkey where there is one: the same person has the
/// same colour on every screen and on every device.
Color avatarColorFor(String seed) {
  // A digest, not String.hashCode, which the web and the phone compute
  // differently.
  final digest = sha256.convert(utf8.encode(seed.toLowerCase()));
  return avatarPalette[digest.bytes.first % avatarPalette.length];
}
