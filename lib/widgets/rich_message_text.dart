import 'package:flutter/material.dart';

/// رندر سبک HTML برای پیام مدیریت — بدون وابستگی خارجی.
/// پشتیبانی: b, strong, i, em, u, s, br, p, div, ul, ol, li, h3, h4,
/// blockquote, span[style="color:..."], a[href] (فقط رنگ‌آمیزی).
class RichMessageText extends StatelessWidget {
  final String html;
  final TextStyle baseStyle;

  const RichMessageText({
    super.key,
    required this.html,
    required this.baseStyle,
  });

  @override
  Widget build(BuildContext context) {
    return SelectableText.rich(
      TextSpan(children: parseRichSpans(html, baseStyle)),
      textAlign: TextAlign.right,
      textDirection: TextDirection.rtl,
      style: baseStyle,
    );
  }
}

List<InlineSpan> parseRichSpans(String html, TextStyle base) {
  final out = <InlineSpan>[];
  final buf = StringBuffer();
  final stack = <TextStyle>[base];

  void flush() {
    if (buf.isEmpty) return;
    out.add(TextSpan(text: buf.toString(), style: stack.last));
    buf.clear();
  }

  void newline() {
    flush();
    out.add(TextSpan(text: '\n', style: stack.last));
  }

  final re = RegExp(r'<[^>]*>');
  var i = 0;
  for (final m in re.allMatches(html)) {
    if (m.start > i) buf.write(_decode(html.substring(i, m.start)));
    i = m.end;
    final tag = m.group(0)!;
    final closing = tag.startsWith('</');
    final name = RegExp(r'^</?\s*([a-zA-Z0-9]+)')
            .firstMatch(tag)
            ?.group(1)
            ?.toLowerCase() ??
        '';

    switch (name) {
      case 'br':
        newline();
        break;
      case 'p':
      case 'div':
      case 'li':
      case 'h3':
      case 'h4':
      case 'blockquote':
        if (closing) {
          newline();
        } else if (name == 'li') {
          flush();
          buf.write('• ');
        }
        break;
      case 'b':
      case 'strong':
      case 'i':
      case 'em':
      case 'u':
      case 's':
      case 'span':
      case 'a':
        flush();
        if (closing) {
          if (stack.length > 1) stack.removeLast();
        } else {
          stack.add(_applyTag(stack.last, name, tag));
        }
        break;
      default:
        break;
    }
  }
  if (i < html.length) buf.write(_decode(html.substring(i)));
  flush();
  return out;
}

TextStyle _applyTag(TextStyle s, String name, String rawTag) {
  switch (name) {
    case 'b':
    case 'strong':
      return s.copyWith(fontWeight: FontWeight.bold);
    case 'i':
    case 'em':
      return s.copyWith(fontStyle: FontStyle.italic);
    case 'u':
      return s.copyWith(decoration: TextDecoration.underline);
    case 's':
      return s.copyWith(decoration: TextDecoration.lineThrough);
    case 'a':
      return s.copyWith(
        color: const Color(0xFF4FB3FF),
        decoration: TextDecoration.underline,
      );
    case 'span':
      final m = RegExp(r'color\s*:\s*([#a-zA-Z0-9(),.\s]+)').firstMatch(rawTag);
      final c = _parseColor(m?.group(1));
      return c == null ? s : s.copyWith(color: c);
    default:
      return s;
  }
}

Color? _parseColor(String? v) {
  if (v == null) return null;
  final t = v.trim().toLowerCase();
  if (t.startsWith('#')) {
    var hex = t.substring(1);
    if (hex.length == 3) {
      hex = hex.split('').map((c) => '$c$c').join();
    }
    if (hex.length == 6) {
      final n = int.tryParse(hex, radix: 16);
      if (n != null) return Color(0xFF000000 | n);
    }
    return null;
  }
  const named = {
    'red': Color(0xFFFF5252),
    'green': Color(0xFF00FF66),
    'blue': Color(0xFF4FB3FF),
    'yellow': Color(0xFFFFD54F),
    'orange': Color(0xFFFFA726),
    'white': Colors.white,
    'black': Colors.black,
    'gray': Colors.grey,
    'grey': Colors.grey,
  };
  return named[t];
}

String _decode(String s) => s
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'");
