import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The app's own two-tone icon set (guide v1.2): a thin line in the text
/// color over a soft fill in the accent color. 24×24 grid.
enum NoorIcons {
  home,
  books,
  exam,
  tutor,
  user,
  parent,
  bell,
  search,
  download,
  lock,
  calendar,
  flame,
  star,
  wallet,
  devices,
  phone,
  camera,
  mic,
  check,
  alert,
  mapPin,
  target,
  logout,
  help,
  file,

  /// Half-filled circle: light / dark look.
  theme,

  /// Points to the right: "back" in a right-to-left layout.
  back,

  /// Points to the left: "open" / "next" in a right-to-left layout.
  forward,
}

/// (fill shapes, line shapes) as SVG markup.
const Map<NoorIcons, (String, String)> _shapes = {
  NoorIcons.home: (
    '<path d="M5 10.5 L12 4.5 L19 10.5 V19.5 H5 Z"/>',
    '<path d="M3.5 11.5 L12 4 L20.5 11.5 M5.5 10 V20 H18.5 V10 M10 20 V14.5 H14 V20"/>',
  ),
  NoorIcons.books: (
    '<rect x="4" y="4" width="5" height="16" rx="1"/>',
    '<rect x="4" y="4" width="5" height="16" rx="1"/><rect x="9" y="4" width="5" height="16" rx="1"/>'
        '<path d="M15 5.2 L19.2 4.2 L22 18.8 L17.8 19.8 Z M4 8 H14"/>',
  ),
  NoorIcons.exam: (
    '<rect x="5" y="4.5" width="14" height="16" rx="2.5"/>',
    '<rect x="5" y="4.5" width="14" height="16" rx="2.5"/><path d="M9 3 H15 V6 H9 Z M8.7 12.8 L11 15 L15.5 10.5"/>',
  ),
  NoorIcons.tutor: (
    '<path d="M4 6.5 A2.5 2.5 0 0 1 6.5 4 H17.5 A2.5 2.5 0 0 1 20 6.5 V14 A2.5 2.5 0 0 1 17.5 16.5 H10 L6 20 V16.5 A2.5 2.5 0 0 1 4 14 Z"/>',
    '<path d="M4 6.5 A2.5 2.5 0 0 1 6.5 4 H17.5 A2.5 2.5 0 0 1 20 6.5 V14 A2.5 2.5 0 0 1 17.5 16.5 H10 L6 20 V16.5 A2.5 2.5 0 0 1 4 14 Z'
        ' M8.5 10.2 V10.4 M10.8 8.6 V12 M13.2 7.6 V13 M15.5 9.2 V11.4"/>',
  ),
  NoorIcons.user: (
    '<circle cx="12" cy="8.5" r="4"/>',
    '<circle cx="12" cy="8.5" r="4"/><path d="M4.5 20.5 C5.5 15.5 18.5 15.5 19.5 20.5"/>',
  ),
  NoorIcons.parent: (
    '<circle cx="9" cy="8.5" r="3.5"/>',
    '<circle cx="9" cy="8.5" r="3.5"/><path d="M3 19.5 C3.8 15.5 14.2 15.5 15 19.5 M15.5 5.5 A3 3 0 0 1 15.5 11.5 M17.5 15 C19.5 15.5 20.7 17 21 19.5"/>',
  ),
  NoorIcons.bell: (
    '<path d="M6 16.5 V11 a6 6 0 0 1 12 0 V16.5 Z"/>',
    '<path d="M6 16.5 V11 a6 6 0 0 1 12 0 V16.5 L19.5 18 H4.5 Z M10 20.5 a2 2 0 0 0 4 0"/>',
  ),
  NoorIcons.search: (
    '<circle cx="11" cy="11" r="6.5"/>',
    '<circle cx="11" cy="11" r="6.5"/><path d="M16 16 L20.5 20.5"/>',
  ),
  NoorIcons.download: (
    '<path d="M4.5 15 V18.5 A1.5 1.5 0 0 0 6 20 H18 A1.5 1.5 0 0 0 19.5 18.5 V15 Z"/>',
    '<path d="M12 4 V14.5 M7.5 10 L12 14.5 L16.5 10 M4.5 15 V18.5 A1.5 1.5 0 0 0 6 20 H18 A1.5 1.5 0 0 0 19.5 18.5 V15"/>',
  ),
  NoorIcons.lock: (
    '<rect x="5" y="10.5" width="14" height="10" rx="2.5"/>',
    '<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8.5 10.5 V7.5 a3.5 3.5 0 0 1 7 0 V10.5 M12 14.5 V16.5"/>',
  ),
  NoorIcons.calendar: (
    '<rect x="4" y="5.5" width="16" height="15" rx="2.5"/>',
    '<rect x="4" y="5.5" width="16" height="15" rx="2.5"/><path d="M4 10 H20 M8.5 3.5 V7 M15.5 3.5 V7"/>',
  ),
  NoorIcons.flame: (
    '<path d="M12 21 C8 21 6 18.5 6 15.5 C6 12 9 10 9.5 6.5 C11.5 8 12.5 9.5 12.5 11.5 C13.5 10.5 14 9.5 14 8.5 C16.5 10.5 18 13 18 15.5 C18 18.5 16 21 12 21 Z"/>',
    '<path d="M12 21 C8 21 6 18.5 6 15.5 C6 12 9 10 9.5 6.5 C11.5 8 12.5 9.5 12.5 11.5 C13.5 10.5 14 9.5 14 8.5 C16.5 10.5 18 13 18 15.5 C18 18.5 16 21 12 21 Z"/>',
  ),
  NoorIcons.star: (
    '<path d="M12 3.6 L14.5 8.9 L20.3 9.6 L16 13.6 L17.1 19.4 L12 16.6 L6.9 19.4 L8 13.6 L3.7 9.6 L9.5 8.9 Z"/>',
    '<path d="M12 3.6 L14.5 8.9 L20.3 9.6 L16 13.6 L17.1 19.4 L12 16.6 L6.9 19.4 L8 13.6 L3.7 9.6 L9.5 8.9 Z"/>',
  ),
  NoorIcons.wallet: (
    '<rect x="3.5" y="6.5" width="17" height="13" rx="2.5"/>',
    '<rect x="3.5" y="6.5" width="17" height="13" rx="2.5"/><path d="M6 6.5 L15.5 3.8 L16.5 6.5 M15 11.5 H20.5 V15 H15 a1.75 1.75 0 0 1 0 -3.5 Z"/>',
  ),
  NoorIcons.devices: (
    '<rect x="13.5" y="9" width="7" height="11.5" rx="1.5"/>',
    '<path d="M11 17.5 H3.5 V6 A1.5 1.5 0 0 1 5 4.5 H17 A1.5 1.5 0 0 1 18.5 6 V9 M2 17.5 H11"/><rect x="13.5" y="9" width="7" height="11.5" rx="1.5"/>',
  ),
  NoorIcons.phone: (
    '<rect x="7" y="3" width="10" height="18" rx="2.5"/>',
    '<rect x="7" y="3" width="10" height="18" rx="2.5"/><path d="M11 18 H13"/>',
  ),
  NoorIcons.camera: (
    '<path d="M3.5 8.5 A2 2 0 0 1 5.5 6.5 H8 L9.5 4.5 H14.5 L16 6.5 H18.5 A2 2 0 0 1 20.5 8.5 V17.5 A2 2 0 0 1 18.5 19.5 H5.5 A2 2 0 0 1 3.5 17.5 Z"/>',
    '<path d="M3.5 8.5 A2 2 0 0 1 5.5 6.5 H8 L9.5 4.5 H14.5 L16 6.5 H18.5 A2 2 0 0 1 20.5 8.5 V17.5 A2 2 0 0 1 18.5 19.5 H5.5 A2 2 0 0 1 3.5 17.5 Z"/>'
        '<circle cx="12" cy="12.8" r="3.5"/>',
  ),
  NoorIcons.mic: (
    '<rect x="9" y="3" width="6" height="11" rx="3"/>',
    '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11 a6.5 6.5 0 0 0 13 0 M12 17.5 V21"/>',
  ),
  NoorIcons.check: (
    '<circle cx="12" cy="12" r="9"/>',
    '<circle cx="12" cy="12" r="9"/><path d="M8 12.3 L10.8 15 L16 9.5"/>',
  ),
  NoorIcons.alert: (
    '<circle cx="12" cy="12" r="9"/>',
    '<circle cx="12" cy="12" r="9"/><path d="M12 7.5 V13 M12 16.3 V16.5"/>',
  ),
  NoorIcons.mapPin: (
    '<path d="M12 21 C12 21 5 14.5 5 9.5 a7 7 0 0 1 14 0 C19 14.5 12 21 12 21 Z"/>',
    '<path d="M12 21 C12 21 5 14.5 5 9.5 a7 7 0 0 1 14 0 C19 14.5 12 21 12 21 Z"/><circle cx="12" cy="9.5" r="2.5"/>',
  ),
  NoorIcons.target: (
    '<circle cx="12" cy="12" r="8.5"/>',
    '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1.5"/>',
  ),
  NoorIcons.logout: (
    '',
    '<path d="M14 4.5 H7 A1.5 1.5 0 0 0 5.5 6 V18 A1.5 1.5 0 0 0 7 19.5 H14 M10.5 12 H20 M16.5 8.5 L20 12 L16.5 15.5"/>',
  ),
  NoorIcons.help: (
    '<circle cx="12" cy="12" r="9"/>',
    '<circle cx="12" cy="12" r="9"/><path d="M9.6 9.5 a2.5 2.5 0 1 1 3.4 2.3 C12.3 12.1 12 12.6 12 13.5 M12 16.5 V16.6"/>',
  ),
  NoorIcons.file: (
    '<path d="M6 3.5 H14 L18.5 8 V20.5 H6 Z"/>',
    '<path d="M6 3.5 H14 L18.5 8 V20.5 H6 Z M14 3.5 V8 H18.5 M9 13 H15 M9 16.5 H13"/>',
  ),
  NoorIcons.theme: (
    '<path d="M12 3 A9 9 0 0 1 12 21 Z"/>',
    '<circle cx="12" cy="12" r="9"/><path d="M12 3 V21"/>',
  ),
  NoorIcons.back: ('', '<path d="M9.5 6 L15.5 12 L9.5 18"/>'),
  NoorIcons.forward: ('', '<path d="M14.5 6 L8.5 12 L14.5 18"/>'),
};

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
String _alpha(Color c) => (((c.toARGB32() >> 24) & 0xFF) / 255).toStringAsFixed(3);

class NoorIcon extends StatelessWidget {
  const NoorIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.accent,
    this.fillOpacity = 0.45,
    this.strokeWidth = 1.6,
    this.semanticLabel,
  });

  final NoorIcons icon;
  final double size;

  /// Line color. Defaults to the surrounding icon/text color.
  final Color? color;

  /// Fill color. Defaults to the theme's accent.
  final Color? accent;
  final double fillOpacity;
  final double strokeWidth;

  /// Leave null for decorative icons next to a text label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final line = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    final fill = accent ?? Theme.of(context).colorScheme.primary;
    final (fillShapes, lineShapes) = _shapes[icon]!;
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
        '${fillShapes.isEmpty ? '' : '<g fill="${_hex(fill)}" fill-opacity="${fillOpacity.toStringAsFixed(2)}" stroke="none">$fillShapes</g>'}'
        '<g fill="none" stroke="${_hex(line)}" stroke-opacity="${_alpha(line)}" stroke-width="$strokeWidth" '
        'stroke-linecap="round" stroke-linejoin="round">$lineShapes</g></svg>';
    final picture = SvgPicture.string(svg, width: size, height: size, excludeFromSemantics: true);
    if (semanticLabel == null) return ExcludeSemantics(child: picture);
    return Semantics(label: semanticLabel, image: true, child: picture);
  }
}
