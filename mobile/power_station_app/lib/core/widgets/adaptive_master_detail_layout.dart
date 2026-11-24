import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Responsive wrapper: single-column on phones (`width < 600dp`),
/// crisp bordered Split-View on office tablets (`width >= 600dp`).
final class AdaptiveMasterDetailLayout extends StatelessWidget {
  const AdaptiveMasterDetailLayout({
    super.key,
    required this.master,
    required this.detail,
    this.tabletBreakpoint = 600,
    this.masterFlex = 4,
    this.detailFlex = 6,
  });

  final Widget master;
  final Widget detail;
  final double tabletBreakpoint;
  final int masterFlex;
  final int detailFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < tabletBreakpoint) {
          return master;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(flex: masterFlex, child: master),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(flex: detailFlex, child: detail),
          ],
        );
      },
    );
  }
}
