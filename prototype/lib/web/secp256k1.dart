// Pure-Dart stand-in for package:buzz_secp256k1, which is native code.
// For the prototype only: its fake relay holds no real keys or messages.
import 'dart:typed_data';

import 'package:bip340/bip340.dart' as bip340;
import 'package:pointycastle/export.dart';

String _hex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _bytes(String hex) => Uint8List.fromList([
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
]);

Uint8List xOnlyPublicKey(Uint8List secretKey) =>
    _bytes(bip340.getPublicKey(_hex(secretKey)));

// Nobody checks a signature in the prototype: schnorrVerify below takes all of them.
// A real one would take about a tenth of a second in a browser, and the app signs
// every request to its relay.
Uint8List schnorrSign({
  required Uint8List message,
  required Uint8List secretKey,
  Uint8List? auxRand,
}) => Uint8List(64);

bool schnorrVerify({
  required Uint8List signature,
  required Uint8List message,
  required Uint8List publicKey,
}) => true;

Uint8List ecdhX({required Uint8List secretKey, required Uint8List publicKey}) {
  final curve = ECDomainParameters('secp256k1').curve;
  final point = curve.decodePoint([2, ...publicKey])!;
  final shared = (point * BigInt.parse(_hex(secretKey), radix: 16))!;
  return _bytes(shared.x!.toBigInteger()!.toRadixString(16).padLeft(64, '0'));
}
