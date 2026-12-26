import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Unified icon renderer supporting the 15 custom monochrome PNG category
/// icons (`assets/category_icons/*.png`, tinted at runtime and decoded at
/// display size) and the 40 ported SVG vector paths from `figma_src/ui.tsx`.
class KIcon extends StatelessWidget {
  const KIcon(
    this.name, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 1.75,
    this.duo = false,
  });

  final String name;
  final double size;
  final Color? color;
  final double strokeWidth;
  final bool duo;

  /// The 15 custom monochrome PNG category icon keys.
  static const List<String> customCategoryNames = kCustomCategoryIconKeys;

  static const Set<String> allNames = <String>{
    'plus',
    'home',
    'list',
    'chart',
    'more',
    'left',
    'right',
    'down',
    'sparkle',
    'swap',
    'search',
    'utensils',
    'car',
    'bag',
    'bolt',
    'play',
    'heart',
    'cart',
    'wallet',
    'x',
    'check',
    'lock',
    'calendar',
    'trash',
    'pencil',
    'down_left',
    'up_right',
    'inbox',
    'user',
    'tag',
    'download',
    'shield',
    'backspace',
    'bank',
    'repeat',
    'gift',
    'book',
    'plane',
    'coin',
    'sliders',
  };

  /// Exposes parsed [Path] lookup for tests to verify every icon parses cleanly.
  static Path pathFor(String name) => _KIconPaths.get(name);

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ?? IconTheme.of(context).color ?? context.kColors.ink;
    if (kAllCustomPngIconKeySet.contains(name)) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final cachePx = (size * dpr).round().clamp(16, 512);
      final fileName = kCustomIconAssetFileMap[name] ?? '$name.png';
      return ExcludeSemantics(
        child: Image.asset(
          'assets/category_icons/$fileName',
          width: size,
          height: size,
          cacheWidth: cachePx,
          cacheHeight: cachePx,
          color: resolvedColor,
          colorBlendMode: BlendMode.srcIn,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      );
    }
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _KIconPainter(
            path: _KIconPaths.get(name),
            color: resolvedColor,
            strokeWidth: strokeWidth,
            duo: duo,
          ),
        ),
      ),
    );
  }
}

class _KIconPainter extends CustomPainter {
  const _KIconPainter({
    required this.path,
    required this.color,
    required this.strokeWidth,
    required this.duo,
  });

  final Path path;
  final Color color;
  final double strokeWidth;
  final bool duo;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 24.0;
    final scaleY = size.height / 24.0;
    canvas.save();
    canvas.scale(scaleX, scaleY);

    if (duo) {
      final fillPaint = Paint()
        ..color = color.withValues(alpha: 0.16)
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, fillPaint);
    }

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, strokePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KIconPainter oldDelegate) {
    return oldDelegate.path != path ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.duo != duo;
  }
}

/// Non-preset fallback icon lookup by display name (income/legacy categories).
/// Visual lookup only — never creates or seeds categories.
const Map<String, String> kLegacyCategoryIconByName = <String, String>{
  'Travel': 'plane',
  'Entertainment': 'social',
  'Gifts': 'gift',
  'Gifts Received': 'gift',
  'Salary': 'coin',
  'Refund': 'repeat',
  'Interest': 'bank',
};

/// Resolves the rendered icon key for a category.
///
/// Precedence:
/// 1. User-selected [iconKey] always wins (when it matches one of the 15
///    custom PNG icons, a valid vector icon, or a legacy domain icon key).
/// 2. Otherwise, matches [name] against the 15 custom presets and their clear
///    equivalents without renaming user data.
/// 3. Otherwise, checks legacy non-preset names (`Travel`, `Salary`, etc.).
/// 4. Falls back to `'tag'`.
String kIconNameForCategory({String? name, String? iconKey}) {
  final trimmedKey = iconKey?.trim();
  if (trimmedKey != null && trimmedKey.isNotEmpty) {
    if (kAllCustomPngIconKeySet.contains(trimmedKey)) return trimmedKey;
    if (KIcon.allNames.contains(trimmedKey)) return trimmedKey;
    final legacy = kLegacyDomainIconKeyMap[trimmedKey];
    if (legacy != null) return legacy;
  }

  final customByName = resolveCustomCategoryIconForName(name);
  if (customByName != null) return customByName;

  if (name != null) {
    final mapped = kLegacyCategoryIconByName[name.trim()];
    if (mapped != null) return mapped;
  }
  return kDefaultCustomCategoryIconKey;
}

String _circle(num x, num y, num r) =>
    'M$x ${y}m-$r 0a$r $r 0 1 0 ${r * 2} 0a$r $r 0 1 0 -${r * 2} 0';

abstract final class _KIconPaths {
  static final Map<String, String> _raw = <String, String>{
    'plus': 'M5 12h14M12 5v14',
    'home': 'M4 10.6 12 4l8 6.6V19a1.5 1.5 0 0 1-1.5 1.5H15V15H9v5.5H5.5A1.5 1.5 0 0 1 4 19z',
    'list': 'M4 7h16M4 12h16M4 17h10',
    'chart': 'M6.5 20v-8M12 20V5M17.5 20v-5',
    'more': 'M5 12h.01M12 12h.01M19 12h.01',
    'left': 'M15 18l-6-6 6-6',
    'right': 'M9 18l6-6-6-6',
    'down': 'M6 9l6 6 6-6',
    'sparkle': 'M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9zM19 16v4M17 18h4',
    'swap': 'M16 3l4 4-4 4M20 7H4M8 21l-4-4 4-4M4 17h16',
    'search': '${_circle(11, 11, 7)}M21 21l-4.3-4.3',
    'utensils': 'M3 2v7a2 2 0 0 0 2 2h4a2 2 0 0 0 2-2V2M7 2v20M21 15V2a5 5 0 0 0-5 5v6a2 2 0 0 0 2 2h3zm0 0v7',
    'car': 'M5 17h14v-5l-2-5H7l-2 5zM7 17v3M17 17v3M5 12h14',
    'bag': 'M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4zM3 6h18M16 10a4 4 0 0 1-8 0',
    'bolt': 'M13 2 3 14h9l-1 8 10-12h-9z',
    'play': 'M6 4l14 8-14 8z',
    'heart': 'M19 14c1.5-1.5 3-3.2 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.8 0-3 .5-4.5 2-1.5-1.5-2.7-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4 3 5.5l7 7z',
    'cart':
        '${_circle(9, 21, 1)}${_circle(20, 21, 1)}M1 1h4l2.7 13.4a2 2 0 0 0 2 1.6h9.7a2 2 0 0 0 2-1.6L23 6H6',
    'wallet': 'M20 12V8H6a2 2 0 0 1 0-4h12v4M4 6v12a2 2 0 0 0 2 2h14v-4M18 12a2 2 0 0 0 0 4h4v-4z',
    'x': 'M18 6 6 18M6 6l12 12',
    'check': 'M20 6 9 17l-5-5',
    'lock': 'M5 11h14a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2zM7 11V7a5 5 0 0 1 10 0v4',
    'calendar': 'M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM16 2v4M8 2v4M3 10h18',
    'trash': 'M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6',
    'pencil': 'M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z',
    'down_left': 'M17 7 7 17M17 17H7V7',
    'up_right': 'M7 17 17 7M7 7h10v10',
    'inbox': 'M22 12h-6l-2 3h-4l-2-3H2M5.5 5h13L22 12v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-6z',
    'user': 'M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2${_circle(12, 7, 4)}',
    'tag': 'M20.6 13.4 13.4 20.6a2 2 0 0 1-2.8 0L2 12V2h10l8.6 8.6a2 2 0 0 1 0 2.8zM7 7h.01',
    'download':
        'M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M7 10l5 5 5-5M12 15V3',
    'shield': 'M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z',
    'backspace':
        'M21 4H8l-7 8 7 8h13a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2zM18 9l-6 6M12 9l6 6',
    'bank': 'M3 21h18M5 21V10M9 21V10M15 21V10M19 21V10M2 10l10-7 10 7',
    'repeat': 'M17 2l4 4-4 4M3 11V9a3 3 0 0 1 3-3h15M7 22l-4-4 4-4M21 13v2a3 3 0 0 1-3 3H3',
    'gift': 'M20 12v10H4V12M2 7h20v5H2zM12 22V7M12 7H7.5a2.5 2.5 0 0 1 0-5C11 2 12 7 12 7zM12 7h4.5a2.5 2.5 0 0 0 0-5C13 2 12 7 12 7z',
    'book': 'M4 19.5A2.5 2.5 0 0 1 6.5 17H20V2H6.5A2.5 2.5 0 0 0 4 4.5zM4 19.5V22h16v-5',
    'plane': 'M17.8 19.2 16 11l3.5-3.5a2.1 2.1 0 0 0-3-3L13 8 4.8 6.2 3 8l6 3-3 3-3-.5L2 15l4 2 2 4 1.5-1-.5-3 3-3 3 6z',
    'coin':
        '${_circle(12, 12, 9)}M12 7v10M9.5 9.5h4a1.5 1.5 0 0 1 0 3h-3a1.5 1.5 0 0 0 0 3h4',
    'sliders':
        'M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6',
  };

  static final Map<String, Path> _cache = <String, Path>{};

  static Path get(String name) {
    final key = _raw.containsKey(name) ? name : 'tag';
    return _cache.putIfAbsent(key, () => parseSvgPathData(_raw[key]!));
  }
}

/// Minimal pure-Dart SVG path parser supporting `M,m,L,l,H,h,V,v,C,c,S,s,A,a,Z,z`.
Path parseSvgPathData(String data) {
  final path = Path();
  final tokens = _tokenizeSvgPath(data);
  var i = 0;
  String? cmd;
  var curX = 0.0;
  var curY = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  double? lastCtrlX;
  double? lastCtrlY;
  String? lastCmd;

  bool hasNumber() => i < tokens.length && !_isCommand(tokens[i]);
  double nextNum() => double.parse(tokens[i++]);
  double nextFlag() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (_isCommand(tokens[i])) {
      cmd = tokens[i++];
    } else if (cmd == null) {
      throw FormatException('SVG path missing command in "$data"');
    }

    switch (cmd) {
      case 'M':
      case 'm':
        final rel = cmd == 'm';
        final x = nextNum() + (rel ? curX : 0);
        final y = nextNum() + (rel ? curY : 0);
        path.moveTo(x, y);
        curX = x;
        curY = y;
        startX = x;
        startY = y;
        lastCtrlX = null;
        lastCtrlY = null;
        lastCmd = cmd;
        cmd = rel ? 'l' : 'L';
      case 'L':
      case 'l':
        final rel = cmd == 'l';
        do {
          final x = nextNum() + (rel ? curX : 0);
          final y = nextNum() + (rel ? curY : 0);
          path.lineTo(x, y);
          curX = x;
          curY = y;
          lastCtrlX = null;
          lastCtrlY = null;
          lastCmd = cmd;
        } while (hasNumber());
      case 'H':
      case 'h':
        final rel = cmd == 'h';
        do {
          final x = nextNum() + (rel ? curX : 0);
          path.lineTo(x, curY);
          curX = x;
          lastCtrlX = null;
          lastCtrlY = null;
          lastCmd = cmd;
        } while (hasNumber());
      case 'V':
      case 'v':
        final rel = cmd == 'v';
        do {
          final y = nextNum() + (rel ? curY : 0);
          path.lineTo(curX, y);
          curY = y;
          lastCtrlX = null;
          lastCtrlY = null;
          lastCmd = cmd;
        } while (hasNumber());
      case 'C':
      case 'c':
        final rel = cmd == 'c';
        do {
          final x1 = nextNum() + (rel ? curX : 0);
          final y1 = nextNum() + (rel ? curY : 0);
          final x2 = nextNum() + (rel ? curX : 0);
          final y2 = nextNum() + (rel ? curY : 0);
          final x = nextNum() + (rel ? curX : 0);
          final y = nextNum() + (rel ? curY : 0);
          path.cubicTo(x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          lastCmd = cmd;
        } while (hasNumber());
      case 'S':
      case 's':
        final rel = cmd == 's';
        do {
          final prevCubic =
              lastCmd == 'C' ||
              lastCmd == 'c' ||
              lastCmd == 'S' ||
              lastCmd == 's';
          final x1 = prevCubic && lastCtrlX != null
              ? 2 * curX - lastCtrlX
              : curX;
          final y1 = prevCubic && lastCtrlY != null
              ? 2 * curY - lastCtrlY
              : curY;
          final x2 = nextNum() + (rel ? curX : 0);
          final y2 = nextNum() + (rel ? curY : 0);
          final x = nextNum() + (rel ? curX : 0);
          final y = nextNum() + (rel ? curY : 0);
          path.cubicTo(x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          lastCmd = cmd;
        } while (hasNumber());
      case 'A':
      case 'a':
        final rel = cmd == 'a';
        do {
          final rx = nextNum();
          final ry = nextNum();
          final xAxisRotation = nextNum();
          final largeArcFlag = nextFlag() != 0;
          final sweepFlag = nextFlag() != 0;
          final x = nextNum() + (rel ? curX : 0);
          final y = nextNum() + (rel ? curY : 0);
          _arcToPoint(
            path,
            curX,
            curY,
            rx,
            ry,
            xAxisRotation,
            largeArcFlag,
            sweepFlag,
            x,
            y,
          );
          curX = x;
          curY = y;
          lastCtrlX = null;
          lastCtrlY = null;
          lastCmd = cmd;
        } while (hasNumber());
      case 'Z':
      case 'z':
        path.close();
        curX = startX;
        curY = startY;
        lastCtrlX = null;
        lastCtrlY = null;
        lastCmd = cmd;
      default:
        throw FormatException('Unsupported SVG command "$cmd" in "$data"');
    }
  }
  return path;
}

bool _isCommand(String token) =>
    token.length == 1 && RegExp(r'[A-Za-z]').hasMatch(token);

List<String> _tokenizeSvgPath(String data) {
  final tokens = <String>[];
  final pattern = RegExp(r'[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
  for (final m in pattern.allMatches(data)) {
    tokens.add(m.group(0)!);
  }
  return tokens;
}

void _arcToPoint(
  Path path,
  double x1,
  double y1,
  double rxIn,
  double ryIn,
  double angleDeg,
  bool largeArc,
  bool sweep,
  double x2,
  double y2,
) {
  if (x1 == x2 && y1 == y2) return;
  if (rxIn == 0 || ryIn == 0) {
    path.lineTo(x2, y2);
    return;
  }
  path.arcToPoint(
    Offset(x2, y2),
    radius: Radius.elliptical(rxIn.abs(), ryIn.abs()),
    rotation: angleDeg,
    largeArc: largeArc,
    clockwise: sweep,
  );
}
