import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../theme/theme.dart';
import 'community_provider.dart';

/// A community's name beside its avatar in a top-level header, where the
/// avatar alone says little.
class CommunityHeaderTitle extends StatelessWidget {
  const CommunityHeaderTitle(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: Grid.xxs),
    child: Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.textTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: navigationPrimaryForeground(context),
      ),
    ),
  );
}

/// [CommunityHeaderTitle] for a header that does not know the community.
class ActiveCommunityTitle extends ConsumerWidget {
  const ActiveCommunityTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CommunityHeaderTitle(
    ref.watch(activeCommunityProvider).unwrapPrevious().value?.name.trim() ??
        '',
  );
}
