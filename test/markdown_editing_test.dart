import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/features/posts/domain/markdown_editing.dart';

TextEditingValue _value(String text, [int start = 0, int? end]) =>
    TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: start, extentOffset: end ?? start),
    );

void main() {
  group('wrapSelection', () {
    test('wraps selected text and keeps it selected', () {
      final result = wrapSelection(_value('hello world', 6, 11), '**');

      expect(result.text, 'hello **world**');
      expect(result.selection.start, 8);
      expect(result.selection.end, 13);
    });

    test('inserts markers at the cursor when nothing is selected', () {
      final result = wrapSelection(_value('hello', 5), '*');

      expect(result.text, 'hello**');
      expect(result.selection.isCollapsed, isTrue);
      expect(result.selection.start, 6);
    });
  });

  group('toggleHeading', () {
    test('adds a heading to the current line', () {
      final result = toggleHeading(_value('Title', 2), 1);

      expect(result.text, '# Title');
      expect(result.selection.start, 7);
    });

    test('removes the heading when pressed again', () {
      final result = toggleHeading(toggleHeading(_value('Title'), 1), 1);

      expect(result.text, 'Title');
    });

    test('changes an existing heading level', () {
      final result = toggleHeading(_value('# Title'), 2);

      expect(result.text, '## Title');
    });

    test('applies to every selected line', () {
      final result = toggleHeading(_value('One\nTwo', 0, 7), 1);

      expect(result.text, '# One\n# Two');
    });
  });

  group('lists and quotes', () {
    test('toggles a bullet list', () {
      final added = toggleBulletList(_value('One\nTwo', 0, 7));
      expect(added.text, '- One\n- Two');

      expect(toggleBulletList(added).text, 'One\nTwo');
    });

    test('numbers selected lines and removes numbering again', () {
      final added = toggleNumberedList(_value('One\nTwo', 0, 7));
      expect(added.text, '1. One\n2. Two');

      expect(toggleNumberedList(added).text, 'One\nTwo');
    });

    test('toggles a blockquote', () {
      final added = toggleBlockquote(_value('Quoted'));
      expect(added.text, '> Quoted');

      expect(toggleBlockquote(added).text, 'Quoted');
    });
  });

  group('blocks', () {
    test('wraps the selection in a fenced code block', () {
      final result = insertCodeBlock(_value('final x = 1;', 0, 12));

      expect(result.text, '```\nfinal x = 1;\n```');
      expect(result.selection.start, 4);
      expect(result.selection.end, 16);
    });

    test('inserts an empty code block with the cursor inside', () {
      final result = insertCodeBlock(_value(''));

      expect(result.text, '```\n\n```');
      expect(result.selection.isCollapsed, isTrue);
      expect(result.selection.start, 4);
    });

    test('inserts a link and selects the URL placeholder', () {
      final result = insertLink(_value('docs', 0, 4));

      expect(result.text, '[docs](https://)');
      expect(
        result.text.substring(result.selection.start, result.selection.end),
        'https://',
      );
    });
  });
}
