// A browser has no isolates: run the work where it is.
import 'dart:async';

abstract final class Isolate {
  static Future<R> run<R>(
    FutureOr<R> Function() computation, {
    String? debugName,
  }) async => computation();
}
