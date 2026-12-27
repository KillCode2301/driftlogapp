import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The web app's line icons, drawn in a 24-unit box with a 1.6 stroke.
enum DriftIcons {
  pen('<path d="M4 20h4L19 9l-4-4L4 16v4z"/><path d="M14 6l4 4"/>'),
  back('<path d="M15 5l-7 7 7 7"/>'),
  forward('<path d="M9 5l7 7-7 7"/>'),
  more(
    '<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/>'
    '<circle cx="19" cy="12" r="1"/>',
  ),
  calendar(
    '<rect x="4" y="5" width="16" height="15" rx="2"/>'
    '<path d="M4 10h16M9 3v4M15 3v4"/>',
  ),
  tag('<path d="M3 12V4h8l9 9-8 8-9-9z"/><circle cx="7.5" cy="8" r="1"/>'),
  photo(
    '<rect x="3" y="5" width="18" height="14" rx="2"/>'
    '<circle cx="9" cy="10" r="1.5"/><path d="M21 16l-5-5-9 8"/>',
  ),
  close('<path d="M6 6l12 12M18 6L6 18"/>'),
  plug('<path d="M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0V8zM12 17v4"/>'),
  search('<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.2-4.2"/>'),
  trash(
    '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 12a2 2 0 0 0 2 2h6a2 2 0 0 0 '
    '2-2l1-12M9 7V4h6v3"/>',
  ),
  history('<path d="M3 12a9 9 0 1 0 3-6.7L3 8M3 3v5h5M12 7v5l3 2"/>'),
  chart('<path d="M5 20V13M12 20V5M19 20v-9M3 20h18"/>'),
  link(
    '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1"/>'
    '<path d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
  ),
  constellation(
    '<path d="M6.6 7.4l3.6 3.2M13.8 11.2l3.4-4M13.2 13.6l2.4 3.4"/>'
    '<circle cx="5" cy="6" r="2"/><circle cx="12" cy="12" r="2.4"/>'
    '<circle cx="18.6" cy="5.6" r="1.8"/><circle cx="17" cy="18.6" r="2"/>',
  ),
  check('<path d="M5 12.5l4.5 4.5L19 7.5" stroke-width="2"/>'),
  bold(
    '<path stroke-width="2.2" d="M7 5h6a3.5 3.5 0 0 1 0 7H7zM7 12h7a3.5 3.5 0 '
    '0 1 0 7H7z"/>',
  ),
  italic('<path d="M15 5h-4M15 19h-4M16 5l-6 14"/>'),
  heading('<path d="M6 5v14M16 5v14M6 12h10"/>'),
  bullets(
    '<path d="M10 6h10M10 12h10M10 18h10"/><circle cx="5" cy="6" r="1"/>'
    '<circle cx="5" cy="12" r="1"/><circle cx="5" cy="18" r="1"/>',
  ),
  numbers(
    '<path d="M10 6h10M10 12h10M10 18h10"/><path stroke-width="1.4" d="M4 5l1.5'
    '-1v5M4 13.5c0-1 .8-1.5 1.5-1.5s1.5.5 1.5 1.3c0 1.2-3 2-3 3.7h3"/>',
  ),
  quote('<path d="M5 5v14"/><path d="M10 8h9M10 12h9M10 16h6"/>'),
  play('<path fill="#000" d="M8 6l9 6-9 6z"/>'),
  pause('<path stroke-width="3" d="M9 7v10M15 7v10"/>');

  const DriftIcons(this._shapes);

  final String _shapes;

  String get _svg =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
      'fill="none" stroke="#000" stroke-width="1.6" stroke-linecap="round" '
      'stroke-linejoin="round">$_shapes</svg>';
}

class DriftIcon extends StatelessWidget {
  const DriftIcon(this.icon, {super.key, this.size = 22, this.color});

  final DriftIcons icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      icon._svg,
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(
        color ?? context.colors.ink,
        BlendMode.srcIn,
      ),
    );
  }
}

/// The Driftlog mark, "Log lines": two ruled lines and a third that turns into
/// a wave.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="20 20 60 60" '
      'fill="none" stroke="#000" stroke-width="7" stroke-linecap="round" '
      'stroke-linejoin="round"><path d="M28 34 H72"/><path d="M28 50 H60"/>'
      '<path d="M28 66 C35 60 42 60 50 66 S65 72 72 66"/></svg>',
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(context.colors.ink, BlendMode.srcIn),
    );
  }
}
