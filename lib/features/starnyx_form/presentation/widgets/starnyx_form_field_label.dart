import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

class StarnyxFormFieldLabel extends StatelessWidget {
  const StarnyxFormFieldLabel({required this.label, super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    // Overline, as the section labels in the Nocturne form mockup.
    final textStyle = Theme.of(context).textTheme.labelSmall;

    return Padding(
      padding: EdgeInsets.zero,
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label.toUpperCase(), style: textStyle)),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}
