#!/usr/bin/env python3
"""Turns a checkout of the app into one that builds as the web prototype.

    python3 -I prototype/prepare.py <checkout>

Run it on a throwaway checkout: it rewrites files under lib/. Run `flutter pub get` first, and
`flutter create --platforms=web`, which makes web/. It stops at the first change it cannot make, so an update of
the app that moves something fails here, with a name, and not somewhere deep in the compiler.
"""

from __future__ import annotations

import hashlib
import pathlib
import shutil
import sys
import urllib.request

# The same version as package:sqlite3 in pubspec.lock.
SQLITE_VERSION = "3.9.1"
SQLITE_SHA256 = "e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9"

# Replaced in every file of lib/. The app calls native code through these.
IMPORTS = {
    "'package:sqlite3/sqlite3.dart'": "'package:buzz/prototype/web/sqlite.dart'",
    "'package:buzz_secp256k1/buzz_secp256k1.dart'": "'package:buzz/prototype/web/secp256k1.dart'",
}
# The Android design leaves the web out, where the prototype would then show another app than the phone's.
DESIGN = {
    "!kIsWeb && defaultTargetPlatform == TargetPlatform.android": "defaultTargetPlatform == TargetPlatform.android",
}
TEXTS = {
    "Platform.isIOS": "false",
    "Platform.isAndroid": "false",
    "Platform.pathSeparator": "'/'",
    # JavaScript has no 64-bit integers.
    "0x7fffffffffffffff": "0x1fffffffffffff",
}

# What the test helper needs from flutter_test, and what a browser does not have.
FAKE_RELAY_CUTS = [
    "import 'package:flutter_test/flutter_test.dart';\n",
    "    addTearDown(() {\n      expect(unanswerable, isEmpty, reason: 'requests FakeRelay cannot answer');\n    });\n",
]
# The test relay sends only deletions with a page of a channel. The real one sends reactions too.
FAKE_RELAY_AUX = (
    "event.kind == EventKind.nip29DeleteEvent) &&\n              event.channelId?.toLowerCase() == channel &&",
    "event.kind == EventKind.nip29DeleteEvent ||\n                  event.kind == EventKind.reaction) &&\n"
    "              event.channelId?.toLowerCase() == channel &&",
)
# The tests never search, so the test relay refuses the filter; the prototype's search finds words in messages.
FAKE_RELAY_SEARCH_KEY = ("const _filterKeys = {\n", "const _filterKeys = {\n  'search',\n")
FAKE_RELAY_SEARCH = (
    "    for (final MapEntry(:key, :value) in filter.entries) {\n",
    "    final search = filter['search'] as String?;\n"
    "    if (search != null &&\n"
    "        !event.content.toLowerCase().contains(search.toLowerCase())) {\n"
    "      return false;\n"
    "    }\n"
    "    for (final MapEntry(:key, :value) in filter.entries) {\n",
)
FAKE_RELAY_CONSTRUCTOR = (
    "  }) : _now = now,\n       _elapsed = elapsed,\n       keys = keys ?? nostr.Keys.generate() {\n  }\n",
    "  }) : _now = now,\n       _elapsed = elapsed,\n       keys = keys ?? nostr.Keys.generate();\n",
)

# The test relay signs with the nostr package, whose arithmetic in Dart takes about a tenth of a second an event in a
# browser, so the prototype took seconds to start. Here it signs as the app does, through
# lib/prototype/web/secp256k1.dart, and events without an author are from one member instead of a new one each.
FAKE_RELAY_SIGN = (
    "    final event = nostr.Event.from(\n"
    "      kind: kind,\n"
    "      tags: tags,\n"
    "      content: content,\n"
    "      createdAt: createdAt,\n"
    "      secretKey: (author ?? nostr.Keys.generate()).secret,\n"
    "      verify: false,\n"
    "    );\n",
    "    final event = signNostrEvent(\n"
    "      kind: kind,\n"
    "      tags: tags,\n"
    "      content: content,\n"
    "      createdAt: createdAt,\n"
    "      secretKey: (author ?? demoKeys(5)).secret,\n"
    "    );\n",
)
FAKE_RELAY_IMPORT = (
    "import 'package:nostr/nostr.dart' as nostr;\n",
    "import 'package:nostr/nostr.dart' as nostr;\nimport 'package:buzz/shared/crypto/event_signing.dart';\n",
)

# http.Response writes a text body as Latin-1, so an emoji in a message would throw. The tests use none.
FAKE_RELAY_RESPONSE = """
http.Response _utf8Response(String body, int status) => http.Response.bytes(
  utf8.encode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
"""

FAKE_RELAY_KEYS = """
// The smallest private keys there are, for the made-up people of the prototype. Nothing about them is secret, and their
// public keys take no time to compute, where a random key takes a tenth of a second in a browser.
nostr.Keys demoKeys(int number) =>
    nostr.Keys(number.toRadixString(16).padLeft(64, '0'));
"""


def fail(message: str) -> None:
    sys.exit(f"prepare.py: {message}")


def copy_sources(source: pathlib.Path, root: pathlib.Path) -> None:
    """Puts the prototype's own code into lib/, and its HTTP client over the app's."""
    client = root / "lib/shared/http/app_http_client.dart"
    if not client.is_file():
        fail(f"{client.relative_to(root)} is gone, so the HTTP client cannot be replaced")
    shutil.copytree(source / "lib", root / "lib/prototype", dirs_exist_ok=True)
    (root / "lib/prototype/web/app_http_client.dart").replace(client)


def rewrite_app(root: pathlib.Path) -> None:
    own = root / "lib/prototype"
    required = IMPORTS | DESIGN
    found = dict.fromkeys(required, 0)
    for path in (root / "lib").rglob("*.dart"):
        if own in path.parents:
            continue
        before = after = path.read_text()
        for old in required:
            found[old] += after.count(old)
        for old, new in (required | TEXTS).items():
            after = after.replace(old, new)
        # media_upload.dart starts a real isolate and is not reached by the prototype.
        if path.name != "media_upload.dart":
            after = after.replace("import 'dart:isolate';", "import 'package:buzz/prototype/web/isolate.dart';")
        if after != before:
            path.write_text(after)
    missing = [old for old, count in found.items() if count == 0]
    if missing:
        fail(f"no file has {', '.join(missing)} any more: update IMPORTS and DESIGN")


def make_fake_relay(root: pathlib.Path) -> None:
    """The relay that the app's own tests use, without the parts that only a test has."""
    helper = root / "test/helpers/fake_relay.dart"
    text = helper.read_text()
    for cut in FAKE_RELAY_CUTS:
        if text.count(cut) != 1:
            fail(f"{helper.relative_to(root)} changed, not found once: {cut!r}")
        text = text.replace(cut, "")
    changes = (FAKE_RELAY_CONSTRUCTOR, FAKE_RELAY_AUX, FAKE_RELAY_SIGN, FAKE_RELAY_IMPORT)
    for old, new in (*changes, FAKE_RELAY_SEARCH_KEY, FAKE_RELAY_SEARCH):
        if text.count(old) != 1:
            fail(f"{helper.relative_to(root)} changed, not found once: {old!r}")
        text = text.replace(old, new)
    if "http.Response(" not in text:
        fail(f"{helper.relative_to(root)} changed, it builds its answers in another way")
    text = text.replace("http.Response(", "_utf8Response(") + FAKE_RELAY_RESPONSE + FAKE_RELAY_KEYS
    (root / "lib/prototype/fake_relay.dart").write_text(text)


def fetch_sqlite(root: pathlib.Path) -> None:
    packages = root / ".dart_tool/package_config.json"
    if not packages.is_file():
        fail("run `flutter pub get` first")
    if f'/sqlite3-{SQLITE_VERSION}"' not in packages.read_text():
        fail(f"the app uses another sqlite3 than {SQLITE_VERSION}: update SQLITE_VERSION and SQLITE_SHA256")
    target = root / "web/sqlite3.wasm"
    if not target.parent.is_dir():
        fail("web/ is missing: run `flutter create --platforms=web .` first")
    address = f"https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-{SQLITE_VERSION}/sqlite3.wasm"
    with urllib.request.urlopen(address, timeout=60) as answer:
        data = answer.read()
    if hashlib.sha256(data).hexdigest() != SQLITE_SHA256:
        fail(f"{address} does not match the expected sha256")
    target.write_bytes(data)


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: prepare.py <checkout>")
    root = pathlib.Path(sys.argv[1]).resolve()
    source = pathlib.Path(__file__).resolve().parent
    copy_sources(source, root)
    rewrite_app(root)
    make_fake_relay(root)
    fetch_sqlite(root)
    shutil.copy(source / "index.html", root / "web/index.html")
    shutil.copy(source / "flutter_bootstrap.js", root / "web/flutter_bootstrap.js")
    print("prepare.py: the checkout builds for the web now")


if __name__ == "__main__":
    main()
