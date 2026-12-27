import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The red wax seal with a small heart that closes every letter.
class Seal extends StatelessWidget {
  const Seal({super.key, this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.letterSeal, shape: BoxShape.circle),
      child: SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path '
        'd="M12 20.5s-7.3-4.5-9.3-8.9C1.2 8.4 3.2 5 6.6 5c2 0 3.6 1.1 5.4 3 '
        '1.8-1.9 3.4-3 5.4-3 3.4 0 5.4 3.4 3.9 6.6-2 4.4-9.3 8.9-9.3 '
        '8.9z"/></svg>',
        width: size * 0.44,
        height: size * 0.44,
        excludeFromSemantics: true,
        colorFilter: ColorFilter.mode(c.letterSealHeart, BlendMode.srcIn),
      ),
    );
  }
}

/// The fabric bookmark on a deep reflection, with a notched end.
class Ribbon extends StatelessWidget {
  const Ribbon({super.key, required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipPath(
      clipper: const _Notch(),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              c.deepRibbonEdge,
              c.deepRibbon,
              c.deepRibbon,
              c.deepRibbonEdge,
            ],
            stops: const [0, 0.45, 0.7, 1],
          ),
        ),
      ),
    );
  }
}

class _Notch extends CustomClipper<Path> {
  const _Notch();

  @override
  Path getClip(Size s) => Path()
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width / 2, s.height * 0.84)
    ..lineTo(0, s.height)
    ..close();

  @override
  bool shouldReclip(_Notch old) => false;
}
