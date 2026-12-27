import 'dart:async';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/format/ulid.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/date_picker.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/photo_image.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/features/entries/domain/markdown_editing.dart';
import 'package:driftlogapp/features/entries/presentation/format_bar.dart';
import 'package:driftlogapp/features/entries/presentation/markdown_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Writes a new entry, or changes the one with [entryId]. What's written is
/// saved a moment after each pause, so nothing is lost if the app stops.
class EntryEditorPage extends StatefulWidget {
  const EntryEditorPage({super.key, this.entryId, this.day});

  final String? entryId;

  /// The day a new entry starts on; today when null.
  final DateTime? day;

  @override
  State<EntryEditorPage> createState() => _EntryEditorPageState();
}

class _EntryEditorPageState extends State<EntryEditorPage> {
  final _title = TextEditingController();
  final _body = MarkdownController();
  final _bodyFocus = FocusNode();
  final _tagField = TextEditingController();
  Entry? _initial;

  /// The text as it was put in the field, to tell whether it was touched.
  late String _openedText;
  late DateTime _at;
  List<String> _tags = const [];
  bool _tagging = false;
  int _adding = 0;
  Timer? _autosave;
  late final AppLifecycleListener _lifecycle;

  bool get _isNew => widget.entryId == null;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _save);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initial != null) return;
    final store = context.journal;
    final now = store.now;
    final day = widget.day;
    final e =
        (_isNew ? null : store.entry(widget.entryId!)) ??
        Entry(
          id: ulid(),
          at: day == null
              ? now
              : DateTime(day.year, day.month, day.day, now.hour, now.minute),
        );
    _initial = e;
    _at = e.at;
    _title.text = e.title ?? '';
    _body.text = _openedText = editableText(e.body);
    _tags = e.tags;
    _title.addListener(_saveSoon);
    _body.addListener(_saveSoon);
  }

  @override
  void dispose() {
    _autosave?.cancel();
    _lifecycle.dispose();
    _title.dispose();
    _body.dispose();
    _bodyFocus.dispose();
    _tagField.dispose();
    super.dispose();
  }

  List<Photo> get _photos =>
      context.journal.entry(_initial!.id)?.photos ?? const [];

  bool get _isEmpty =>
      _title.text.trim().isEmpty &&
      _body.text.trim().isEmpty &&
      _tags.isEmpty &&
      _photos.isEmpty;

  bool get _changed {
    final e = _initial!;
    return _title.text.trim() != (e.title ?? '') ||
        _body.text != _openedText ||
        _at != e.at ||
        _tags.join('\n') != e.tags.join('\n') ||
        _photos.map((p) => p.id).join() != e.photos.map((p) => p.id).join();
  }

  void _saveSoon() {
    // Moving the cursor counts as a change to the field, but not to the entry.
    if (!_changed && context.journal.entry(_initial!.id) == null) return;
    _autosave?.cancel();
    _autosave = Timer(const Duration(milliseconds: 1500), _save);
  }

  /// Saves what's written so far. An empty new entry isn't saved unless
  /// [evenEmpty], for a photo that needs an entry to sit on.
  void _save({bool evenEmpty = false}) {
    _autosave?.cancel();
    final store = context.journal;
    final e = _initial!;
    if (_isNew && store.entry(e.id) == null && _isEmpty && !evenEmpty) return;
    if (!_isNew && !_changed && store.entry(e.id)?.body == e.body) return;
    final title = _title.text.trim();
    store.saveEntry(
      e.copyWith(
        at: _at,
        title: () => title.isEmpty ? null : title,
        // Text nobody touched keeps its exact Markdown.
        body: _body.text == _openedText ? e.body : storedText(_body.text),
        tags: _tags,
      ),
    );
  }

  void _discardNew() {
    _autosave?.cancel();
    final store = context.journal;
    if (store.entry(_initial!.id) != null) store.moveToTrash(_initial!.id);
  }

  void _done() {
    _addTag(_tagField.text);
    if (_isNew && _isEmpty) {
      _discardNew();
      return context.pop();
    }
    _save();
    if (_isNew) {
      context.pushReplacement(Routes.entry(_initial!.id));
    } else {
      context.pop();
    }
  }

  Future<void> _cancel() async {
    if (_changed && !(_isNew && _isEmpty)) {
      final yes = await confirm(
        context,
        _isNew ? 'Discard this entry?' : 'Undo the changes you made just now?',
        action: _isNew ? 'Discard' : 'Undo changes',
        danger: true,
      );
      if (!yes || !mounted) return;
    }
    _autosave?.cancel();
    if (_isNew) {
      _discardNew();
    } else {
      context.journal.revertEntry(_initial!);
    }
    Navigator.of(context).pop();
  }

  void _addTag(String raw) {
    _tagField.clear();
    if (cleanTagName(raw).isEmpty) return;
    setState(() => _tags = uniqueTags([..._tags, raw]));
    _saveSoon();
  }

  Future<void> _addPhotos() async {
    final store = context.journal;
    final List<XFile> picked;
    try {
      picked = await ImagePicker().pickMultiImage();
    } on PlatformException {
      if (mounted) showToast(context, 'Couldn’t open your photos');
      return;
    }
    if (picked.isEmpty || !mounted) return;
    _save(evenEmpty: true);
    setState(() => _adding = picked.length);
    var failed = 0;
    for (final file in picked) {
      try {
        await store.addPhoto(_initial!.id, await file.readAsBytes());
      } on Object {
        failed++;
      }
      if (!mounted) return;
      setState(() => _adding--);
    }
    if (failed > 0) {
      showToast(
        context,
        'Couldn’t read ${plural(failed, 'picture', 'pictures')}',
      );
    }
  }

  void _removePhoto(Photo photo) {
    if (inlinePhotoIds(_body.text).contains(photo.id)) {
      _body.text = removeInlinePhoto(_body.text, photo.id);
    }
    context.journal.removePhoto(_initial!.id, photo.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final day = friendlyDay(dayOf(_at), store.today);
    final hint = c.faint.withValues(alpha: 0.8);
    final serifBody = context.serif(17, line: 28, color: c.ink2);
    final padding = MediaQuery.paddingOf(context);
    InputDecoration bare(String hintText, TextStyle style) => InputDecoration(
      isCollapsed: true,
      border: InputBorder.none,
      counterText: '',
      hintText: hintText,
      hintStyle: style.copyWith(color: hint),
    );
    final titleStyle = context.serif(24, line: 32, weight: FontWeight.w500);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _cancel();
      },
      child: StatusBarStyle(
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.fromLTRB(
                    sideInset(context, 12),
                    8,
                    sideInset(context, 12),
                    0,
                  ),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextAction(
                            'Cancel',
                            size: 15,
                            padding: const EdgeInsets.all(11),
                            onTap: _cancel,
                          ),
                          TextAction(
                            'Done',
                            size: 15,
                            color: c.ink,
                            weight: FontWeight.w500,
                            padding: const EdgeInsets.all(11),
                            onTap: _done,
                          ),
                        ],
                      ),
                      FormatBar(controller: _body, focus: _bodyFocus),
                    ],
                  ),
                ),
                Expanded(
                  child: Rise(
                    // Not a ListView: the tag field must exist to take the
                    // focus, however long the entry is.
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        sideInset(context, 24),
                        12,
                        sideInset(context, 24),
                        48,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _DateChip(
                              label: '$day · ${clockTime(_at)}',
                              onTap: () async {
                                final picked = await pickDate(
                                  context,
                                  title: 'Date and time',
                                  now: store.now,
                                  value: _at,
                                  withTime: true,
                                );
                                if (picked?.value case final at?) {
                                  setState(() => _at = at);
                                  _saveSoon();
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                          Semantics(
                            label: 'Title',
                            child: TextField(
                              key: const Key('title'),
                              controller: _title,
                              maxLength: 200,
                              maxLines: null,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.sentences,
                              onSubmitted: (_) => _bodyFocus.requestFocus(),
                              style: titleStyle,
                              decoration: bare(
                                'Title, if you want one',
                                titleStyle,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Semantics(
                            label: 'Entry text',
                            child: TextField(
                              key: const Key('body'),
                              controller: _body,
                              focusNode: _bodyFocus,
                              minLines: 9,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              textCapitalization: TextCapitalization.sentences,
                              inputFormatters: const [ListContinuation()],
                              style: serifBody,
                              decoration: bare(
                                'What happened today?',
                                serifBody,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _PhotoTray(
                            photos: _photos,
                            adding: _adding,
                            onAdd: _addPhotos,
                            onRemove: _removePhoto,
                            onPlace: (p) => _body.draft = insertBlock(
                              _body.draft,
                              inlinePhoto(p.id, p.caption),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _tagRow(context, store),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    sideInset(context, 12),
                    4,
                    sideInset(context, 24),
                    4 + padding.bottom,
                  ),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      IconAction(
                        icon: DriftIcons.tag,
                        label: 'Add tag',
                        onTap: () => setState(() => _tagging = true),
                      ),
                      const Spacer(),
                      ListenableBuilder(
                        listenable: _body,
                        builder: (context, _) => Text(
                          plural(wordCount(_body.text), 'word', 'words'),
                          style: context.sans(12, color: c.faint),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tagRow(BuildContext context, JournalStore store) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final t in _tags)
              Container(
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  color: c.tag,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(t, style: context.sans(13, color: c.ink2)),
                    ),
                    Press(
                      label: 'Remove tag $t',
                      onTap: () {
                        setState(
                          () => _tags = [
                            for (final x in _tags)
                              if (x != t) x,
                          ],
                        );
                        _saveSoon();
                      },
                      child: SizedBox.square(
                        dimension: 36,
                        child: Center(
                          child: DriftIcon(
                            DriftIcons.close,
                            size: 14,
                            color: c.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_tagging)
              SizedBox(
                width: 180,
                child: DriftField(
                  key: const Key('tag'),
                  controller: _tagField,
                  autofocus: true,
                  label: 'Tag name',
                  hint: 'Tag name',
                  maxLength: 40,
                  action: TextInputAction.done,
                  onChanged: (v) {
                    if (v.endsWith(',')) {
                      _addTag(v.substring(0, v.length - 1));
                    }
                  },
                  onSubmitted: (v) {
                    _addTag(v);
                    setState(() => _tagging = false);
                  },
                ),
              )
            else
              Press(
                onTap: () => setState(() => _tagging = true),
                child: _Dashed(
                  child: Text(
                    'Add tag',
                    style: context.sans(13, color: c.faint),
                  ),
                ),
              ),
          ],
        ),
        if (_tagging)
          ListenableBuilder(
            listenable: _tagField,
            builder: (context, _) {
              final typed = tagKey(_tagField.text);
              final matches = [
                for (final t in store.tags)
                  if (tagKey(t.name).contains(typed) &&
                      !_tags.any((x) => tagKey(x) == tagKey(t.name)))
                    t.name,
              ];
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final name in matches.take(6))
                      TagChip(name, onTap: () => _addTag(name)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
        decoration: BoxDecoration(
          color: c.card,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DriftIcon(DriftIcons.calendar, size: 16, color: c.muted),
            const SizedBox(width: 8),
            Flexible(child: Text(label, style: context.sans(13))),
          ],
        ),
      ),
    );
  }
}

/// A pill with a dashed edge, for adding something.
class _Dashed extends StatelessWidget {
  const _Dashed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedEdge(context.colors.chip),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: child,
      ),
    );
  }
}

class _DashedEdge extends CustomPainter {
  const _DashedEdge(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = color;
    for (final m in edge.computeMetrics()) {
      for (var at = 0.0; at < m.length; at += 7) {
        canvas.drawPath(m.extractPath(at, at + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdge oldDelegate) => oldDelegate.color != color;
}

/// The entry's photos: add one, place it in the text, or take it off.
class _PhotoTray extends StatelessWidget {
  const _PhotoTray({
    required this.photos,
    required this.adding,
    required this.onAdd,
    required this.onRemove,
    required this.onPlace,
  });

  final List<Photo> photos;

  /// Pictures still being made ready.
  final int adding;
  final VoidCallback onAdd;
  final ValueChanged<Photo> onRemove;
  final ValueChanged<Photo> onPlace;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shade = Colors.black.withValues(alpha: 0.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photos.isNotEmpty)
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.only(bottom: 12),
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final p = photos[i];
                return ClipRRect(
                  key: ValueKey(p.id),
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 100,
                    child: Stack(
                      children: [
                        Positioned.fill(child: PhotoImage(p)),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Press(
                            label: 'Remove photo',
                            onTap: () => onRemove(p),
                            child: Container(
                              width: 28,
                              height: 28,
                              margin: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: shade,
                                shape: BoxShape.circle,
                              ),
                              child: const DriftIcon(
                                DriftIcons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Press(
                            // Its place in the text needs the id the server
                            // gives it.
                            onTap: p.uploading ? null : () => onPlace(p),
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: shade,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                p.uploading ? 'Uploading' : 'Put in text',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: context.sans(11, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        Press(
          onTap: adding > 0 ? null : onAdd,
          child: _Dashed(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DriftIcon(DriftIcons.photo, size: 16, color: c.faint),
                const SizedBox(width: 8),
                Text(
                  adding > 0
                      ? 'Adding ${plural(adding, 'photo', 'photos')}…'
                      : 'Add photos',
                  style: context.sans(13, color: c.faint),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
