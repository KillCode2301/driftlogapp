import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/month_header.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/photo_image.dart';
import 'package:driftlogapp/core/widgets/photo_viewer.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every photo by month, newest first.
class PhotosPage extends StatelessWidget {
  const PhotosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.journal;
    final all = store.library;
    final side = sideInset(context, 16);

    void open(int start) => showPhotoViewer(context, start: start, [
      for (final p in all)
        (
          photo: p.photo,
          note: chipDay(p.entry.day, store.today.year),
          onOpen: () => context.push(Routes.entry(p.entry.id)),
        ),
    ]);

    return StatusBarStyle(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const PageHeader(title: 'Photos', serifTitle: true),
              Expanded(
                child: Rise(
                  child: CustomScrollView(
                    slivers: [
                      if (all.isEmpty)
                        const SliverToBoxAdapter(
                          child: EmptyState(
                            icon: DriftIcons.photo,
                            title: 'No photos yet',
                            hint: 'Photos you add to entries show up here.',
                          ),
                        ),
                      for (final group in groupByMonth(
                        all.indexed.toList(),
                        (p) => p.$2.entry.day,
                      )) ...[
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(side + 8, 16, side, 8),
                          sliver: SliverToBoxAdapter(
                            child: CapLabel(monthLabel(group.month), size: 12),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: side),
                          sliver: SliverGrid.builder(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 168,
                                  mainAxisSpacing: 4,
                                  crossAxisSpacing: 4,
                                ),
                            itemCount: group.items.length,
                            itemBuilder: (_, i) {
                              final (at, p) = group.items[i];
                              return Press(
                                onTap: () => open(at),
                                label:
                                    p.photo.caption ??
                                    'Photo from ${longDay(p.entry.day)}',
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: PhotoImage(p.photo),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 64 + MediaQuery.viewPaddingOf(context).bottom,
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
