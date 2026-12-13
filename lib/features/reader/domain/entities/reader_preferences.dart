import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_config.dart';

enum ReadingTheme { original, night }

enum ScrollMode { continuous, paged }

@immutable
class ReaderPreferences {
  const ReaderPreferences({
    this.theme = ReadingTheme.original,
    this.scrollMode = ScrollMode.continuous,
    this.pageSpacing = ReaderConfig.defaultPageSpacing,
  });

  final ReadingTheme theme;
  final ScrollMode scrollMode;
  final double pageSpacing;

  ReaderPreferences copyWith({
    ReadingTheme? theme,
    ScrollMode? scrollMode,
    double? pageSpacing,
  }) => ReaderPreferences(
    theme: theme ?? this.theme,
    scrollMode: scrollMode ?? this.scrollMode,
    pageSpacing: pageSpacing ?? this.pageSpacing,
  );

  @override
  bool operator ==(Object other) =>
      other is ReaderPreferences &&
      other.theme == theme &&
      other.scrollMode == scrollMode &&
      other.pageSpacing == pageSpacing;

  @override
  int get hashCode => Object.hash(theme, scrollMode, pageSpacing);
}
