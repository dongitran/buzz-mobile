import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../shared/theme/theme.dart';

/// In-flow date pill. The active date gains a glass capsule when it sticks.
class DayDivider extends StatelessWidget {
  final String label;
  final int? dayTimestamp;
  final ValueListenable<int?>? stickyDayTimestamp;
  final ValueListenable<bool>? scrollVisible;

  const DayDivider({
    super.key,
    required this.label,
    this.dayTimestamp,
    this.stickyDayTimestamp,
    this.scrollVisible,
  });

  Widget _buildOpacity(BuildContext context, {required bool isSticky}) {
    return ExcludeSemantics(
      excluding: isSticky,
      child: AnimatedOpacity(
        key: dayTimestamp == null
            ? null
            : ValueKey('channel-day-divider-opacity-$dayTimestamp'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        opacity: isSticky ? 0 : 1,
        // A heading of its own, not part of the first message under it.
        child: Semantics(
          container: true,
          headingLevel: 2,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: Divider(
                    color: context.colors.outlineVariant,
                    thickness: 0.5,
                  ),
                ),
                const SizedBox(width: Grid.xs),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: (constraints.maxWidth - Grid.xs * 2) * 0.6,
                  ),
                  // The shape the date takes again once it sticks to the top.
                  child: Container(
                    key: dayTimestamp == null
                        ? null
                        : ValueKey('day-pill-$dayTimestamp'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Grid.twelve,
                      vertical: Grid.half,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: context.colors.outlineVariant),
                      borderRadius: BorderRadius.circular(Radii.full),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Grid.xs),
                Expanded(
                  child: Divider(
                    color: context.colors.outlineVariant,
                    thickness: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeTimestamp = stickyDayTimestamp;
    final timestamp = dayTimestamp;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Grid.gutter),
      child: Center(
        child: activeTimestamp == null || timestamp == null
            ? _buildOpacity(context, isSticky: false)
            : ListenableBuilder(
                listenable: Listenable.merge([activeTimestamp, scrollVisible]),
                builder: (context, _) => _buildOpacity(
                  context,
                  isSticky:
                      activeTimestamp.value == timestamp &&
                      (scrollVisible?.value ?? true),
                ),
              ),
      ),
    );
  }
}
