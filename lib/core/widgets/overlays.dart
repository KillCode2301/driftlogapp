import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// A sheet that rises from the bottom and stays above the keyboard.
Future<T?> showDriftSheet<T>(BuildContext context, WidgetBuilder builder) {
  final c = context.colors;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.card,
    barrierColor: Colors.black.withValues(alpha: 0.36),
    constraints: const BoxConstraints(maxWidth: 672),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      side: BorderSide(color: c.line),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 14),
              decoration: BoxDecoration(
                color: c.chip,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Flexible(child: builder(context)),
        ],
      ),
    ),
  );
}

/// Asks before doing something. True when the person goes ahead.
Future<bool> confirm(
  BuildContext context,
  String message, {
  required String action,
  bool danger = false,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 4),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
      content: Text(message, style: context.sans(15, line: 22)),
      actions: [
        TextAction(
          'Cancel',
          size: 15,
          padding: const EdgeInsets.all(12),
          onTap: () => Navigator.pop(context, false),
        ),
        TextAction(
          action,
          size: 15,
          weight: FontWeight.w500,
          color: danger ? context.colors.danger : context.colors.ink,
          padding: const EdgeInsets.all(12),
          onTap: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// One line in a menu. A null [onTap] draws a divider instead.
typedef MenuAction = ({String label, VoidCallback? onTap, bool danger});

MenuAction menuAction(
  String label,
  VoidCallback onTap, {
  bool danger = false,
}) => (label: label, onTap: onTap, danger: danger);

const MenuAction menuDivider = (label: '', onTap: null, danger: false);

/// The 3-dot menu.
class MoreMenu extends StatelessWidget {
  const MoreMenu({super.key, required this.actions});

  final List<MenuAction> actions;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 208),
      icon: const DriftIcon(DriftIcons.more),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onSelected: (run) => run(),
      itemBuilder: (context) => [
        for (final a in actions)
          if (a.onTap == null)
            PopupMenuDivider(
              height: 9,
              color: context.colors.line,
              indent: 16,
              endIndent: 16,
            )
          else
            PopupMenuItem(
              value: a.onTap,
              height: 44,
              child: Text(
                a.label,
                style: context.sans(
                  15,
                  color: a.danger ? context.colors.danger : null,
                ),
              ),
            ),
      ],
    );
  }
}

/// A small pill that rises near the bottom and fades by itself.
void showToast(BuildContext context, String message) =>
    showToastOn(Overlay.of(context, rootOverlay: true), message);

/// [long] is for news nobody asked for, which takes longer to notice.
void showToastOn(OverlayState overlay, String message, {bool long = false}) {
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) =>
        _Toast(message: message, long: long, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

/// Runs [work] and tells the person if it fails. True when it went well.
Future<bool> attempt(BuildContext context, Future<void> Function() work) async {
  try {
    await work();
    return true;
  } on JournalProblem catch (e) {
    if (context.mounted) showToast(context, e.message);
    return false;
  }
}

/// Opens a web address in the browser. Only ordinary links are followed.
Future<void> openLink(BuildContext context, String link) async {
  final uri = Uri.tryParse(link);
  final ok =
      uri != null &&
      const {'http', 'https', 'mailto'}.contains(uri.scheme) &&
      await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) showToast(context, 'This link can’t be opened');
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.long,
    required this.onDone,
  });

  final String message;
  final bool long;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _at = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.long ? 5500 : 2400),
  )..forward().whenComplete(widget.onDone);

  static final _opacity = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 12),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 68),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20),
  ]);

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Positioned(
      left: 24,
      right: 24,
      bottom: MediaQuery.viewPaddingOf(context).bottom + 96,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity.animate(_at),
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: c.card,
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x24000000),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: context
                      .sans(13, color: c.ink2)
                      .copyWith(decoration: TextDecoration.none),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
