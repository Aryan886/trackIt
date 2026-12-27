import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/log_sections.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../data/work_notes_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import '../widgets/entry_view_sheet.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/photo_strip.dart';
import '../widgets/undo_delete.dart';

/// Opens the day's work note for writing. With [view], a saved note shows
/// read-only first, and Edit opens it.
Future<void> openWorkDone(BuildContext context, Site site, LocalDate date, {bool view = false}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final labels = AppLocalizations.of(context);
  final provider = workNoteProvider((site.id, date));
  final hidden = container.read(hiddenEntriesProvider.notifier);
  final WorkNote? note;
  try {
    if (hidden.pendingWorkDelete != null) {
      messenger.hideCurrentSnackBar();
      await hidden.pendingWorkDelete;
    }
    note = await container.read(provider.future);
  } catch (error, stack) {
    debugPrint('Loading work note failed: $error\n$stack');
    messenger.showSnackBar(SnackBar(content: Text(labels.loadErrorTitle)));
    return;
  }
  if (!context.mounted) return;
  final viewed = view && note != null
      ? await showEntryView(
          context,
          title: labels.kindWorkDone,
          lines: [
            ...placeLines(context, container, site.id, date),
            (labels.kindWorkDone, note.body),
          ],
          owner: AttachmentOwner.workNote,
          ownerId: note.id,
        )
      : EntryViewAction.edit;
  if (viewed == null || !context.mounted) return;
  final delete = viewed == EntryViewAction.delete ||
      await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => WorkDoneScreen(site: site, date: date, note: note),
            ),
          ) ==
          true;
  if (!delete || note == null) return;
  final id = note.id;
  hidden.pendingWorkDelete = deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: labels,
    id: id,
    delete: () async {
      final attachments = await container.read(attachmentRepositoryProvider.future);
      await attachments.deleteOwner(AttachmentOwner.workNote, id);
    },
    reload: () async {
      await container.read(provider.future);
    },
  );
  try {
    await hidden.pendingWorkDelete;
  } finally {
    hidden.pendingWorkDelete = null;
  }
}

class WorkDoneScreen extends ConsumerStatefulWidget {
  const WorkDoneScreen({super.key, required this.site, required this.date, this.note});

  final Site site;
  final LocalDate date;
  final WorkNote? note;

  @override
  ConsumerState<WorkDoneScreen> createState() => _WorkDoneScreenState();
}

class _WorkDoneScreenState extends ConsumerState<WorkDoneScreen> {
  late final _body = TextEditingController(text: widget.note?.body);
  late LocalDate _date = widget.date;
  late String _siteId = widget.site.id;
  /// The note being written into: the one opened, or, while adding, the
  /// one already on the picked day.
  late WorkNote? _note = widget.note;
  late Future<List<Attachment>> _saved = _photosOf(_note);
  final _picked = <String>[];
  final _removed = <String>{};
  bool _saving = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  bool get _adding => widget.note == null;

  Future<List<Attachment>> _photosOf(WorkNote? note) => note == null
      ? Future.value(const [])
      : ref
            .read(attachmentRepositoryProvider.future)
            .then((repository) => repository.list(AttachmentOwner.workNote, note.id));

  /// Editing, a new date moves the note. Adding, it loads that day's note,
  /// if it has one; typed text stays only on a day without one.
  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date == null || !mounted) return;
    if (!_adding) return setState(() => _date = date);
    final WorkNote? found;
    try {
      found = await ref.read(workNotesRepositoryProvider).forDay(_siteId, date);
    } catch (error, stack) {
      debugPrint('Loading work note failed: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).loadErrorTitle)));
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _date = date;
      _note = found;
      if (found != null) _body.text = found.body;
      _removed.clear();
      _saved = _photosOf(found);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final repository = ref.read(workNotesRepositoryProvider);
    try {
      final attachments = _picked.isEmpty && _removed.isEmpty
          ? null
          : await ref.read(attachmentRepositoryProvider.future);
      await repository.save(
        _siteId,
        _date,
        _body.text,
        editingId: _note?.id,
        attachments: attachments,
        photos: _picked,
        removed: _removed,
      );
    } catch (error, stack) {
      debugPrint('Saving work note failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).saveFailed)));
      return;
    }
    if (!mounted) return;
    refreshEntries(ref.invalidate);
    ref.read(entrySavedProvider.notifier).saved(EntryKind.workDone, _siteId, _date);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final sites = ref.watch(sitesProvider).value ?? [widget.site];
    final hasPhotos = _picked.isNotEmpty || (_note?.photoCount ?? 0) > _removed.length;
    final canSave = !_saving && (hasPhotos || _body.text.trim().isNotEmpty);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(labels.kindWorkDone),
          actions: [
            if (widget.note != null)
              IconButton(
                tooltip: labels.delete,
                onPressed: _saving ? null : () => Navigator.pop(context, true),
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _saving,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (!_adding) ...[
                  DropdownButton<String>(
                    value: _siteId,
                    isExpanded: true,
                    items: [
                      for (final site in sites)
                        if (!site.archived || site.id == _siteId)
                          DropdownMenuItem(
                            value: site.id,
                            child: Text(site.name, overflow: TextOverflow.ellipsis),
                          ),
                    ],
                    onChanged: (id) {
                      if (id != null) setState(() => _siteId = id);
                    },
                  ),
                  TextButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(formatLogDate(context, _date)),
                  ),
                  if (_siteId != widget.site.id || _date != widget.date) Text(labels.mergeWorkHint),
                ] else ...[
                  Text(widget.site.name),
                  LogDateTile(date: _date, onTap: _pickDate),
                ],
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _body,
                  enabled: !_saving,
                  minLines: 7,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(hintText: labels.workNoteHint),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.lg),
                PhotoStrip(
                  saved: _saved,
                  picked: _picked,
                  removed: _removed,
                  onAdd: (paths) => setState(() => _picked.addAll(paths)),
                  onRemove: (index) => setState(() => _picked.removeAt(index)),
                  onRemoveSaved: (id) => setState(() => _removed.add(id)),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(onPressed: canSave ? _save : null, child: Text(labels.save)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
