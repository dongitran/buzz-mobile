// The web prototype: the real app with an in-memory relay and made-up conversations.
// prototype/prepare.py copies this into lib/prototype/ of a throwaway checkout.
import 'dart:async';
import 'dart:convert';
import 'dart:ui_web' as ui_web;

import 'package:buzz/app.dart';
import 'package:buzz/features/age_gate/age_signal_provider.dart';
import 'package:buzz/features/channels/bestie_transcription_draft.dart';
import 'package:buzz/shared/community/community.dart';
import 'package:buzz/shared/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

import 'demo_data.dart';
import 'fake_relay.dart';
import 'web/sqlite.dart';

class _AllowedAge extends AgeSignalNotifier {
  @override
  AgeSignalState build() => AgeSignalState.allowed;

  @override
  Future<void> request() async {}
}

/// The frame of index.html draws a phone's status bar and gesture bar over the
/// app, which runs edge to edge under them, so the app is told what they cover.
class _PhoneBars extends StatelessWidget {
  const _PhoneBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    const bars = EdgeInsets.only(top: 28, bottom: 16);
    return MediaQuery(
      data: media.copyWith(padding: bars, viewPadding: bars),
      child: child,
    );
  }
}

/// The app keeps unsent dictations in files, which a browser does not have.
class _NoTranscripts extends BestieTranscriptStore {
  _NoTranscripts(String scope)
    : super(scope, () => throw UnsupportedError('no files in a browser'));

  @override
  Future<BestieTranscriptDraft?> read() async => null;
}

// Nothing leaves the browser: the relay's description comes from here, and
// everything else that does not go to the fake relay's session finds nothing.
void main() => http.runWithClient(_start, () => MockClient(_answer));

Future<http.Response> _answer(http.Request request) async =>
    request.method == 'GET' && request.url.path.length <= 1
    ? http.Response(
        jsonEncode({'name': 'Solace'}),
        200,
        headers: {'content-type': 'application/nostr+json'},
      )
    : http.Response('', 404);

Future<void> _start() async {
  // Solace Buzz is an Android app, so show that design on every device.
  ui_web.browser.debugOperatingSystemOverride = ui_web.OperatingSystem.android;
  WidgetsFlutterBinding.ensureInitialized();
  await loadWebSqlite();
  // The app shows its unread count on the icon through an Android plugin, which a browser does not have.
  MethodChannel(
    'app_badge_plus',
    const StandardMethodCodec(),
    webPluginRegistrar,
  ).setMethodCallHandler((_) async => null);
  // The mock client below would answer the request for version.json too, and the settings would show no version.
  PackageInfo.setMockInitialValues(
    appName: 'Solace Buzz',
    packageName: 'xyz.goodjob.solacebuzz',
    version: '0.0.0',
    buildNumber: 'prototype',
    buildSignature: '',
  );
  SharedPreferences.setMockInitialValues({'inbox.optionsTip.v2': true});
  final prefs = await SharedPreferences.getInstance();
  final relay = FakeRelay(keys: demoKeys(1));
  final arrive = seedDemo(relay);
  final community = Community.create(
    name: 'Solace',
    relayUrl: 'https://relay.test',
    pubkey: relay.pubkey,
    nsec: relay.keys.nsec,
  );
  FlutterSecureStorage.setMockInitialValues({
    'buzz_communities': jsonEncode([community]),
    'buzz_active_community_id': community.id,
  });
  final app = ProviderScope(
    overrides: [
      ...relay.overrides,
      savedPrefsProvider.overrideWithValue(prefs),
      ageSignalProvider.overrideWith(_AllowedAge.new),
      bestieTranscriptStoreProvider.overrideWith(
        (ref, scope) => _NoTranscripts(scope),
      ),
    ],
    child: const App(),
  );
  // flutter_bootstrap.js marks the page when it shows the app in the frame.
  final framed =
      web.document.documentElement?.classList.contains('framed') ?? false;
  runApp(framed ? _PhoneBars(child: app) : app);
  // A few new messages, some seconds after the app has subscribed.
  Timer.periodic(const Duration(seconds: 1), (timer) {
    if (relay.liveFilters.isEmpty) return;
    timer.cancel();
    Timer(const Duration(seconds: 4), arrive);
  });
}
