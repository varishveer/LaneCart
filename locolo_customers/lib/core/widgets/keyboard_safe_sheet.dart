import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Prevents bottom-sheet + keyboard = BOTTOM OVERFLOWED.
///
/// Use inside `showModalBottomSheet(isScrollControlled: true)` builders:
/// wraps [child] so height never exceeds `screenHeight - keyboardInset`.
Widget keyboardSafeSheet({
  required BuildContext context,
  required Widget child,
  double heightFraction = 0.72,
  double minHeight = 280,
}) {
  final mq = MediaQuery.of(context);
  final inset = mq.viewInsets.bottom;
  final available = math.max(0.0, mq.size.height - inset);
  final target = available * heightFraction;
  final height = math.max(minHeight, target).clamp(0.0, available);

  return Padding(
    padding: EdgeInsets.only(bottom: inset),
    child: SizedBox(
      height: height,
      child: child,
    ),
  );
}

/// Cap a free-form bottom sheet body so it scrolls instead of overflowing.
Widget keyboardSafeConstrainedScroll({
  required BuildContext context,
  required Widget child,
  EdgeInsetsGeometry margin = const EdgeInsets.fromLTRB(10, 0, 10, 10),
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(16, 14, 16, 16),
  Color? color,
  BorderRadiusGeometry? borderRadius,
  List<BoxShadow>? boxShadow,
}) {
  final mq = MediaQuery.of(context);
  final inset = mq.viewInsets.bottom;
  final maxH = math.max(240.0, mq.size.height - inset - 24);

  return Padding(
    padding: EdgeInsets.only(bottom: inset),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: borderRadius,
          boxShadow: boxShadow,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: child,
        ),
      ),
    ),
  );
}
