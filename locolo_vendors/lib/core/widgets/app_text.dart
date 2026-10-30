import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Renders [data] with digits, currency, and numeric punctuation in a simple
/// sans-serif font while keeping letters in the base [style] font.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    required this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String data;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final spans = AppTheme.spansWithSimpleNumbers(data, style);
    if (spans.length == 1 && spans.first is TextSpan) {
      final span = spans.first as TextSpan;
      if (span.style == style && span.text == data) {
        return Text(
          data,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        );
      }
    }

    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
