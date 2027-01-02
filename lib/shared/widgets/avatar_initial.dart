import 'package:flutter/material.dart';

import '../theme/avatar_palette.dart';

/// The picture of someone who has none: their initial on their own colour. It
/// fills the avatar that clips it, and the letter grows with the avatar.
class AvatarInitial extends StatelessWidget {
  const AvatarInitial({required this.seed, required this.initial, super.key});

  /// Picks the colour, see [avatarColorFor].
  final String seed;
  final String initial;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: ColoredBox(
      color: avatarColorFor(seed),
      child: Center(
        // Boxes, not a LayoutBuilder: dialogs ask their content for an
        // intrinsic size.
        child: FractionallySizedBox(
          widthFactor: 0.6,
          heightFactor: 0.44,
          child: FittedBox(
            // A picture, not a word: the name beside it is what to read.
            child: ExcludeSemantics(
              child: Text(
                initial.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
