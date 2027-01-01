// Made-up people and conversations for the prototype. Change them freely: they
// exist only in the in-memory relay of one browser tab.
import 'dart:convert';

import 'package:buzz/shared/relay/relay.dart';
import 'package:nostr/nostr.dart' as nostr;

import 'fake_relay.dart';

/// Fills [relay] with channels, direct messages, threads and reactions. The
/// result delivers a few more messages: call it once the app listens, so that
/// the inbox and the unread marks have something to show.
void Function() seedDemo(FakeRelay relay) => _Demo(relay).seed();

class _Demo {
  _Demo(this.relay);

  final FakeRelay relay;
  final _now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final _events = <NostrEvent>[];

  late final me = relay.keys;
  final lan = nostr.Keys.generate();
  final minh = nostr.Keys.generate();
  final khoa = nostr.Keys.generate();

  void Function() seed() {
    _people();
    _channels();
    _designReview();
    _general();
    _builds();
    _directMessages();
    relay.seed(_events);
    return _arrive;
  }

  void _arrive() {
    for (final (author, room, text, mention) in [
      (lan, 'design-review', '@Alex header B is ready to try.', true),
      (minh, 'dm-minh', 'Can you try the new build on your phone?', false),
    ]) {
      relay.deliver(
        relay.sign(
          kind: EventKind.streamMessage,
          tags: [
            ['h', room],
            if (mention) ['p', me.public],
          ],
          content: text,
          author: author,
        ),
      );
    }
  }

  void _people() {
    _profile(me, 'Alex', 'Product');
    _profile(lan, 'Lan Nguyen', 'Product design');
    _profile(minh, 'Minh Pham', 'Mobile engineer');
    _profile(khoa, 'Khoa Tran', 'QA');
    _status(lan, '🎨 Polishing the header');
    _status(minh, '🛠️ Fixing the build');
  }

  void _channels() {
    final everyone = [me, lan, minh, khoa];
    _channel('general', 'Everyone, everything', everyone);
    _channel('design-review', 'UI ideas, before they ship', everyone);
    _channel('mobile-builds', 'Builds and releases', [me, minh, khoa]);
  }

  void _designReview() {
    const room = 'design-review';
    final header = _say(
      room,
      lan,
      'Morning! The new header is ready for review. Two versions:\n'
      '- **A**: large title\n'
      '- **B**: compact bar with search',
      minutesAgo: 180,
    );
    _thread(room, header, [
      _say(
        room,
        minh,
        'B looks cleaner on small phones.',
        minutesAgo: 170,
        replyTo: header,
      ),
      _say(
        room,
        lan,
        'Agreed. I will try B with more air above the list.',
        minutesAgo: 160,
        replyTo: header,
      ),
      _say(
        room,
        me,
        '+1 for B. Can search stay visible while scrolling?',
        minutesAgo: 150,
        replyTo: header,
      ),
    ]);
    _react(header, room, '👍', [minh, khoa]);
    _react(header, room, '🎉', [me]);
    _say(
      room,
      khoa,
      'Can we try a tighter spacing on the list? Rows feel tall on my phone.',
      minutesAgo: 95,
    );
    _say(
      room,
      lan,
      '@Alex could you check the empty state when you have a minute?',
      minutesAgo: 40,
      mentions: [me],
    );
    final idea = _say(
      room,
      minh,
      '**Bold idea:** move search to the bottom bar. 👀',
      minutesAgo: 12,
    );
    _react(idea, room, '🤔', [lan]);
  }

  void _general() {
    const room = 'general';
    final welcome = _say(
      room,
      khoa,
      'Welcome to the prototype 👋 Everything here is made up, so tap around.',
      minutesAgo: 1500,
    );
    _react(welcome, room, '❤️', [lan, minh]);
    _say(
      room,
      minh,
      'Reminder: design review on Thursday at 10:00.',
      minutesAgo: 300,
    );
    _say(
      room,
      lan,
      'New icon set is ready. Feedback welcome: https://example.com/icons',
      minutesAgo: 30,
    );
  }

  void _builds() {
    const room = 'mobile-builds';
    _say(
      room,
      minh,
      'Build **1.17.0** is green ✅\n'
      '```\nflutter build apk --release\n✓ Built app-arm64-v8a-release.apk\n```',
      minutesAgo: 240,
    );
    _say(room, khoa, 'Installed it. Startup feels faster.', minutesAgo: 200);
  }

  void _directMessages() {
    _dm('dm-lan', [me, lan]);
    _say(
      'dm-lan',
      lan,
      'Do you have 5 minutes for the onboarding screens?',
      minutesAgo: 60,
    );
    _say('dm-lan', me, 'Sure, after lunch.', minutesAgo: 55);
    _say('dm-lan', lan, 'Great, sending them now 🙌', minutesAgo: 20);
    _dm('dm-minh', [me, minh]);
    _say(
      'dm-minh',
      minh,
      'The crash on the settings page is fixed.',
      minutesAgo: 360,
    );
    _say('dm-minh', me, 'Nice, thanks!', minutesAgo: 355);
  }

  void _profile(nostr.Keys who, String name, String about) => _add(
    who,
    EventKind.profile,
    content: jsonEncode({'name': name, 'display_name': name, 'about': about}),
  );

  void _status(nostr.Keys who, String text) => _add(
    who,
    EventKind.userStatus,
    content: text,
    tags: [
      ['d', 'general'],
    ],
  );

  void _channel(String id, String about, List<nostr.Keys> members) {
    _metadata(id, [
      ['name', id],
      ['about', about],
      ['t', 'stream'],
      ['public'],
    ], members);
  }

  void _dm(String id, List<nostr.Keys> members) {
    _metadata(id, [
      // The relay's name for every DM: the app then shows who is in it.
      ['name', 'DM'],
      ['t', 'dm'],
      ['private'],
      for (final member in members) ['p', member.public],
    ], members);
  }

  void _metadata(String id, List<List<String>> tags, List<nostr.Keys> members) {
    _events.add(
      relay.sign(
        kind: 39000,
        tags: [
          ['d', id],
          ...tags,
        ],
        createdAt: _now - 7 * 24 * 3600,
      ),
    );
    _events.add(
      relay.sign(
        kind: 39002,
        tags: [
          ['d', id],
          for (final member in members) ['p', member.public],
        ],
        createdAt: _now - 7 * 24 * 3600,
      ),
    );
  }

  NostrEvent _say(
    String room,
    nostr.Keys author,
    String text, {
    required int minutesAgo,
    NostrEvent? replyTo,
    List<nostr.Keys> mentions = const [],
  }) => _add(
    author,
    EventKind.streamMessage,
    content: text,
    createdAt: _now - minutesAgo * 60,
    tags: [
      ['h', room],
      if (replyTo != null) ['e', replyTo.id, '', 'reply'],
      for (final person in mentions) ['p', person.public],
    ],
  );

  /// What the relay sends along with a message that has replies.
  void _thread(String room, NostrEvent root, List<NostrEvent> replies) {
    _events.add(
      relay.sign(
        kind: EventKind.channelThreadSummary,
        tags: [
          ['h', room],
          ['e', root.id],
        ],
        content: jsonEncode({
          'reply_count': replies.length,
          'descendant_count': replies.length,
          'last_reply_at': replies.last.createdAt,
          'participants': {for (final reply in replies) reply.pubkey}.toList(),
        }),
        createdAt: replies.last.createdAt,
      ),
    );
  }

  void _react(
    NostrEvent target,
    String room,
    String emoji,
    List<nostr.Keys> by,
  ) {
    for (final who in by) {
      _add(
        who,
        EventKind.reaction,
        content: emoji,
        createdAt: target.createdAt + 60,
        tags: [
          ['h', room],
          ['e', target.id],
        ],
      );
    }
  }

  NostrEvent _add(
    nostr.Keys author,
    int kind, {
    String content = '',
    List<List<String>> tags = const [],
    int? createdAt,
  }) {
    final event = relay.sign(
      kind: kind,
      tags: tags,
      content: content,
      createdAt: createdAt ?? _now - 24 * 3600,
      author: author,
    );
    _events.add(event);
    return event;
  }
}
