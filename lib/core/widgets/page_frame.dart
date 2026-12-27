import 'dart:math' as math;

import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The widest a page's column gets. On tablets and unfolded phones it sits in
/// the middle.
const maxContentWidth = 672.0;

/// The space left and right of the column, [inner] included.
double sideInset(BuildContext context, double inner) =>
    math.max(0, (MediaQuery.sizeOf(context).width - maxContentWidth) / 2) +
    inner;

void goBack(BuildContext context) =>
    context.canPop() ? context.pop() : context.go('/');

/// Status bar icons that stay readable on the page's own background.
class StatusBarStyle extends StatelessWidget {
  const StatusBarStyle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = context.colors.isDark;
    return AnnotatedRegion(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
      child: child,
    );
  }
}

/// The row at the top of every inner page: back, an optional title, actions.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    this.title,
    this.serifTitle = false,
    this.backLabel,
    this.actions = const [],
  });

  final String? title;
  final bool serifTitle;

  /// Written next to the arrow, such as "People".
  final String? backLabel;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        sideInset(context, 8),
        8,
        sideInset(context, 8),
        4,
      ),
      child: Row(
        children: [
          if (backLabel == null)
            IconAction(
              icon: DriftIcons.back,
              label: 'Back',
              onTap: () => goBack(context),
            )
          else
            Press(
              onTap: () => goBack(context),
              label: 'Back to $backLabel',
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.only(left: 10, right: 12),
                  child: Row(
                    children: [
                      DriftIcon(DriftIcons.back, size: 20, color: c.muted),
                      const SizedBox(width: 2),
                      Text(backLabel!, style: context.sans(15, color: c.muted)),
                    ],
                  ),
                ),
              ),
            ),
          if (title != null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: serifTitle
                        ? context.serif(22, weight: FontWeight.w500)
                        : context.sans(17, weight: FontWeight.w500),
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

/// A page with a header and a scrolling column.
class DriftPage extends StatelessWidget {
  const DriftPage({
    super.key,
    this.header = const PageHeader(),
    this.heading,
    this.subheading,
    this.padding = const EdgeInsets.fromLTRB(24, 0, 24, 64),
    required this.children,
  });

  final Widget header;

  /// The page's big serif title.
  final String? heading;
  final String? subheading;
  final EdgeInsets padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return StatusBarStyle(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              header,
              Expanded(
                child: Rise(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      sideInset(context, padding.left),
                      padding.top,
                      sideInset(context, padding.right),
                      padding.bottom + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: [
                      if (heading != null)
                        Semantics(
                          header: true,
                          child: Text(
                            heading!,
                            style: context.serif(
                              28,
                              line: 36,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      if (subheading != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subheading!,
                            style: context.sans(
                              13,
                              line: 20,
                              color: context.colors.faint,
                            ),
                          ),
                        ),
                      ...children,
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

/// A small capitals label, with a rule under it when it heads a list.
class CapLabel extends StatelessWidget {
  const CapLabel(this.text, {super.key, this.ruled = false, this.size = 11});

  final String text;
  final bool ruled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: ruled ? 6 : 0),
      decoration: ruled
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: context.colors.line)),
            )
          : null,
      child: Semantics(
        header: true,
        label: text,
        excludeSemantics: true,
        child: Text(text.toUpperCase(), style: context.cap(size)),
      ),
    );
  }
}

/// A row with a hairline under it, the way every list is ruled.
class RuledRow extends StatelessWidget {
  const RuledRow({
    super.key,
    required this.child,
    this.vertical = 14,
    this.last = false,
  });

  final Widget child;
  final double vertical;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: vertical),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: context.colors.line)),
            ),
      child: child,
    );
  }
}

/// A calm, centred message for a screen with nothing to show.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    required this.title,
    this.hint,
    this.action,
    this.compact = false,
  });

  final DriftIcons? icon;
  final String title;
  final String? hint;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Rise(
      child: Padding(
        padding: EdgeInsets.only(top: compact ? 40 : 112, bottom: 40),
        child: Column(
          children: [
            if (icon != null)
              Container(
                width: 56,
                height: 56,
                margin: const EdgeInsets.only(bottom: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.line),
                ),
                child: DriftIcon(icon!, color: c.muted),
              ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.serif(18, line: 26),
            ),
            if (hint != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 272),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    hint!,
                    textAlign: TextAlign.center,
                    style: context.sans(14, line: 20, color: c.faint),
                  ),
                ),
              ),
            if (action != null)
              Padding(padding: const EdgeInsets.only(top: 24), child: action),
          ],
        ),
      ),
    );
  }
}
