import 'package:flutter/widgets.dart';

// ============================================================
// ✍️ MARKDOWN EDITING HELPERS
// ============================================================
// Pure TextEditingValue transforms used by the editor toolbar. Keeping them
// separate from the widget makes them easy to unit-test.

/// Wraps the current selection with [marker] (e.g. `**` for bold).
///
/// With no selection the markers are inserted at the cursor and the cursor is
/// placed between them. With a selection the selected text stays selected.
TextEditingValue wrapSelection(TextEditingValue value, String marker) {
  final text = value.text;
  final selection = value.selection;
  final start = selection.isValid ? selection.start : text.length;
  final end = selection.isValid ? selection.end : text.length;
  final selected = text.substring(start, end);

  return TextEditingValue(
    text: text.replaceRange(start, end, '$marker$selected$marker'),
    selection: TextSelection(
      baseOffset: start + marker.length,
      extentOffset: start + marker.length + selected.length,
    ),
  );
}

/// Applies a Markdown heading of [level] (1-6) to every selected line.
/// Pressing the same level again removes the heading.
TextEditingValue toggleHeading(TextEditingValue value, int level) {
  assert(level >= 1 && level <= 6);
  return applyLinePrefix(
    value,
    '${'#' * level} ',
    existingPrefix: RegExp(r'^#{1,6}\s+'),
  );
}

/// Adds or removes a bullet list marker on the selected lines.
TextEditingValue toggleBulletList(TextEditingValue value) {
  return applyLinePrefix(value, '- ', existingPrefix: RegExp(r'^[-*+]\s+'));
}

/// Adds or removes a blockquote marker on the selected lines.
TextEditingValue toggleBlockquote(TextEditingValue value) {
  return applyLinePrefix(value, '> ', existingPrefix: RegExp(r'^>\s?'));
}

/// Adds or removes numbered list markers on the selected lines.
TextEditingValue toggleNumberedList(TextEditingValue value) {
  final range = _blockRange(value);
  final text = value.text;
  final lines = text.substring(range.start, range.end).split('\n');
  final ordered = RegExp(r'^\d+\.\s+');
  final allNumbered = lines.every((line) => ordered.hasMatch(line));

  String updated;
  if (allNumbered) {
    updated = lines.map((line) => line.replaceFirst(ordered, '')).join('\n');
  } else {
    var number = 1;
    updated = lines
        .map((line) => '${number++}. ${line.replaceFirst(ordered, '')}')
        .join('\n');
  }

  return _replaceBlock(
    value,
    range.start,
    range.end,
    updated,
    keepSelection: value.selection.isValid && !value.selection.isCollapsed,
  );
}

/// Wraps the selection in a fenced code block. With no selection an empty
/// fenced block is inserted and the cursor is placed inside it.
TextEditingValue insertCodeBlock(TextEditingValue value) {
  final text = value.text;
  final selection = value.selection;
  final start = selection.isValid ? selection.start : text.length;
  final end = selection.isValid ? selection.end : text.length;
  final selected = text.substring(start, end);
  final block = '```\n$selected\n```';

  return TextEditingValue(
    text: text.replaceRange(start, end, block),
    selection: TextSelection(
      baseOffset: start + 4,
      extentOffset: start + 4 + selected.length,
    ),
  );
}

/// Inserts a Markdown link and selects the URL placeholder so it can be typed
/// over immediately.
TextEditingValue insertLink(TextEditingValue value) {
  final text = value.text;
  final selection = value.selection;
  final start = selection.isValid ? selection.start : text.length;
  final end = selection.isValid ? selection.end : text.length;
  final selected = text.substring(start, end);
  final label = selected.isEmpty ? 'link text' : selected;
  const url = 'https://';

  final urlStart = start + label.length + 3; // "[label]("
  return TextEditingValue(
    text: text.replaceRange(start, end, '[$label]($url)'),
    selection: TextSelection(
      baseOffset: urlStart,
      extentOffset: urlStart + url.length,
    ),
  );
}

/// Prefixes every selected line with [prefix], or removes an existing
/// [existingPrefix] plus [prefix] when every line already has it.
TextEditingValue applyLinePrefix(
  TextEditingValue value,
  String prefix, {
  RegExp? existingPrefix,
}) {
  final range = _blockRange(value);
  final text = value.text;
  final lines = text.substring(range.start, range.end).split('\n');

  final cleaned = lines.map((line) {
    if (existingPrefix != null && existingPrefix.hasMatch(line)) {
      return line.replaceFirst(existingPrefix, '');
    }
    return line;
  }).toList();

  // Toggle off when every line already has the exact target prefix.
  final allPrefixed = lines.every((line) => line.startsWith(prefix));
  final updated = allPrefixed
      ? lines.map((line) => line.substring(prefix.length)).join('\n')
      : cleaned.map((line) => '$prefix$line').join('\n');

  return _replaceBlock(
    value,
    range.start,
    range.end,
    updated,
    keepSelection: value.selection.isValid && !value.selection.isCollapsed,
  );
}

({int start, int end}) _blockRange(TextEditingValue value) {
  final text = value.text;
  final selection = value.selection;
  if (!selection.isValid) {
    return (start: text.length, end: text.length);
  }

  final lineStart = selection.start > 0
      ? text.lastIndexOf('\n', selection.start - 1) + 1
      : 0;
  var lineEnd = text.indexOf('\n', selection.end);
  if (lineEnd == -1) lineEnd = text.length;

  return (start: lineStart, end: lineEnd);
}

TextEditingValue _replaceBlock(
  TextEditingValue value,
  int start,
  int end,
  String replacement, {
  required bool keepSelection,
}) {
  final text = value.text.replaceRange(start, end, replacement);
  return TextEditingValue(
    text: text,
    selection: keepSelection
        ? TextSelection(
            baseOffset: start,
            extentOffset: start + replacement.length,
          )
        : TextSelection.collapsed(offset: start + replacement.length),
  );
}

/// Inserts a YouTube link on its own line (shown as a video in the post)
/// and selects the video-id placeholder.
TextEditingValue insertYouTube(TextEditingValue value) {
  final text = value.text;
  final selection = value.selection;
  final start = selection.isValid ? selection.start : text.length;
  final end = selection.isValid ? selection.end : text.length;
  const prefix = 'https://youtu.be/';
  const placeholder = 'VIDEO_ID';
  final before = start == 0 || text[start - 1] == '\n' ? '' : '\n';
  final after = end < text.length && text[end] == '\n' ? '' : '\n';
  final insert = '$before$prefix$placeholder$after';
  final idStart = start + before.length + prefix.length;
  return TextEditingValue(
    text: text.replaceRange(start, end, insert),
    selection: TextSelection(
      baseOffset: idStart,
      extentOffset: idStart + placeholder.length,
    ),
  );
}
