// The app's HTTP client without the native iOS and Android transports.
import 'dart:async';
import 'dart:io' show SocketException, TlsException, WebSocketException;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../diagnostics/diagnostic_reporter.dart';
import '../diagnostics/network_event_reporting.dart';

part 'counted_http_client.dart';

enum HttpTraffic { api, media }

enum TransportFailure { unreachable, insecure, timedOut }

http.Client newAppHttpClient([HttpTraffic traffic = HttpTraffic.api]) =>
    _CountedClient(http.Client(), traffic);

void useDartIoHttpOnly() {}

bool get hasNativeHttpSession => false;

TransportFailure? transportFailure(Object error) => null;

bool isOfflineTransportError(Object error) => false;

bool isConnectionLostTransportError(Object error) => false;
