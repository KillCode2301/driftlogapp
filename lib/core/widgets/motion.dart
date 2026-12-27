import 'dart:async';

import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:material_ui/material_ui.dart';

const driftCurve = Cubic(0.2, 0.7, 0.2, 1);

/// Fades its child in while it rises a little, once, after [delay]. Shows it
/// at once when the device asks for less motion.
class Rise extends StatefulWidget {
  const Rise({
    super.key,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 320),
    this.offset = 8,
    required this.child,
  });

  final Duration delay;
  final Duration duration;
  final double offset;
  final Widget child;

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _at = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _eased = CurvedAnimation(
    parent: _at,
    curve: driftCurve,
  );
  Timer? _wait;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_at.isCompleted || _at.isAnimating || _wait != null) return;
    if (context.reduceMotion) {
      _at.value = 1;
    } else if (widget.delay == Duration.zero) {
      _at.forward();
    } else {
      _wait = Timer(widget.delay, _at.forward);
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _eased,
      child: AnimatedBuilder(
        animation: _eased,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, widget.offset * (1 - _eased.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
