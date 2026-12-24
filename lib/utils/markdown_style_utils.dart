// flutter_markdown_plus still builds its style sheet from the legacy
// in-framework ThemeData, which MaterialUiCompatibilityBridge (installed in
// MaterialApp.builder) provides.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

/// Returns a [MarkdownStyleSheet] derived from the current theme, using
/// [TextTheme.bodyMedium] (or [paragraph] if given) as the paragraph style.
MarkdownStyleSheet themedMarkdownStyleSheet(
  BuildContext context, {
  TextStyle? paragraph,
}) =>
    MarkdownStyleSheet.fromTheme(legacy.Theme.of(context))
        .copyWith(p: paragraph ?? Theme.of(context).textTheme.bodyMedium);

/// Returns a [MarkdownStyleSheet] that inherits the current theme and uses
/// [bodyMedium] as the paragraph style.
///
/// Used consistently across all fish info section displays so that
/// Firebase-stored text with Markdown formatting (e.g. **bold**, *italic*)
/// is rendered correctly.
MarkdownStyleSheet fishInfoMarkdownStyle(BuildContext context) =>
    themedMarkdownStyleSheet(context);
