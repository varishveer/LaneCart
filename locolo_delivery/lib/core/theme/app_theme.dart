import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/app_text.dart';
import 'app_colors.dart';

abstract final class AppTheme {
  static final RegExp _numberPattern = RegExp(r'[\d₹$%.,/+\-:]+');

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryPurple,
        primary: AppColors.primaryPurple,
        surface: AppColors.white,
      ),
      scaffoldBackgroundColor: AppColors.white,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.shellBg,
      textTheme: GoogleFonts.dmSansTextTheme(base.textTheme),
    );
  }

  static TextStyle headingSerif({
    double size = 28,
    Color color = AppColors.primaryPurple,
    FontWeight weight = FontWeight.w700,
  }) {
    return GoogleFonts.playfairDisplay(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.2,
    );
  }

  static TextStyle number({
    double size = 14,
    Color color = AppColors.textDark,
    FontWeight weight = FontWeight.w700,
    double height = 1.2,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle _numberStyleFor(TextStyle baseStyle) {
    return GoogleFonts.dmSans(
      fontSize: baseStyle.fontSize,
      fontWeight: baseStyle.fontWeight ?? FontWeight.w400,
      color: baseStyle.color,
      height: baseStyle.height,
      letterSpacing: baseStyle.letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static List<InlineSpan> spansWithSimpleNumbers(
    String text,
    TextStyle baseStyle,
  ) {
    if (text.isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    final numberStyle = _numberStyleFor(baseStyle);
    final spans = <InlineSpan>[];
    var start = 0;

    for (final match in _numberPattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(
          TextSpan(text: text.substring(start, match.start), style: baseStyle),
        );
      }
      spans.add(TextSpan(text: match.group(0), style: numberStyle));
      start = match.end;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
    }

    return spans;
  }

  static Widget heading(
    String data, {
    double size = 28,
    Color color = AppColors.primaryPurple,
    FontWeight weight = FontWeight.w700,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return AppText(
      data,
      style: headingSerif(size: size, color: color, weight: weight),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  static Widget numberText(
    String data, {
    double size = 14,
    Color color = AppColors.textDark,
    FontWeight weight = FontWeight.w700,
    double height = 1.2,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return Text(
      data,
      style: number(
        size: size,
        color: color,
        weight: weight,
        height: height,
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  static TextStyle body({
    double size = 14,
    Color color = AppColors.textGray,
    FontWeight weight = FontWeight.w400,
    double height = 1.45,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }
}
