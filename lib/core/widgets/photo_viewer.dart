import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/photo_image.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A photo in the viewer. [onOpen] adds an "Open entry" link under it.
typedef ViewerPhoto = ({Photo photo, String? note, VoidCallback? onOpen});

/// Opens photos full screen. Swipe sideways to move between them, and down to
/// close.
Future<void> showPhotoViewer(
  BuildContext context,
  List<ViewerPhoto> photos, {
  int start = 0,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => _PhotoViewer(photos: photos, start: start),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.photos, required this.start});

  final List<ViewerPhoto> photos;
  final int start;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final _pages = PageController(initialPage: widget.start);
  late int _at = widget.start;
  double _drag = 0;
  bool _dragging = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final now = photos[_at];
    final safe = MediaQuery.viewPaddingOf(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: Colors.black.withValues(alpha: (1 - _drag / 400).clamp(0.35, 1)),
        child: GestureDetector(
          onVerticalDragStart: (_) => _dragging = true,
          onVerticalDragUpdate: (d) => setState(
            () => _drag = (_drag + d.delta.dy).clamp(0, double.infinity),
          ),
          onVerticalDragEnd: (d) {
            _dragging = false;
            if (_drag > 110 || (d.primaryVelocity ?? 0) > 900) {
              Navigator.pop(context);
            } else {
              setState(() => _drag = 0);
            }
          },
          child: Stack(
            children: [
              AnimatedContainer(
                duration: Duration(milliseconds: _dragging ? 0 : 200),
                transform: Matrix4.translationValues(0, _drag, 0),
                child: PageView.builder(
                  controller: _pages,
                  itemCount: photos.length,
                  onPageChanged: (i) => setState(() => _at = i),
                  itemBuilder: (_, i) => Center(
                    child: AspectRatio(
                      aspectRatio: photos[i].photo.aspectRatio,
                      child: PhotoImage(photos[i].photo, full: true),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _Shade(
                  top: true,
                  padding: EdgeInsets.fromLTRB(24, safe.top + 8, 8, 24),
                  child: Row(
                    children: [
                      if (photos.length > 1)
                        Text(
                          '${_at + 1} of ${photos.length}',
                          style: context.sans(
                            13,
                            color: Colors.white.withValues(alpha: 0.8),
                            tabular: true,
                          ),
                        ),
                      const Spacer(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: IconAction(
                          icon: DriftIcons.close,
                          label: 'Close',
                          color: Colors.white,
                          onTap: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _Shade(
                  top: false,
                  padding: EdgeInsets.fromLTRB(24, 40, 24, safe.bottom + 24),
                  child: Column(
                    children: [
                      if (now.photo.caption != null)
                        Text(
                          now.photo.caption!,
                          textAlign: TextAlign.center,
                          style: context.sans(
                            14,
                            line: 20,
                            color: Colors.white,
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (now.note != null)
                            Text(
                              '${now.note}${now.onOpen == null ? '' : ' · '}',
                              style: context.sans(
                                13,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          if (now.onOpen != null)
                            TextAction(
                              'Open entry',
                              color: Colors.white,
                              onTap: () {
                                Navigator.pop(context);
                                now.onOpen!();
                              },
                            ),
                        ],
                      ),
                      if (photos.length > 1 && photos.length <= 12)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: PageDots(
                            count: photos.length,
                            at: _at,
                            color: Colors.white,
                            rest: Colors.white.withValues(alpha: 0.4),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shade extends StatelessWidget {
  const _Shade({required this.top, required this.padding, required this.child});

  final bool top;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [Colors.black.withValues(alpha: 0.65), Colors.transparent],
        ),
      ),
      child: child,
    );
  }
}

/// Page dots; the current one stretches into a dash.
class PageDots extends StatelessWidget {
  const PageDots({
    super.key,
    required this.count,
    required this.at,
    required this.color,
    required this.rest,
  });

  final int count;
  final int at;
  final Color color;
  final Color rest;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == at ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == at ? color : rest,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
        ],
      ),
    );
  }
}
