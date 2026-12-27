import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../data/work_notes_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/local_date.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/photo_strip.dart';
import '../widgets/undo_delete.dart';

Future<void> openWorkDone(BuildContext context, Site site, LocalDate date) async {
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
  final delete = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => WorkDoneScreen(site: site, date: date, note: note),
    ),
  );
  if (delete != true || note == null) return;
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
  late final Future<List<Attachment>> _saved = widget.note == null
      ? Future.value(const [])
      : ref
            .read(attachmentRepositoryProvider.future)
            .then((repository) => repository.list(AttachmentOwner.workNote, widget.note!.id));
  final _picked = <String>[];
  final _removed = <String>{};
  bool _saving = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date != null && mounted) setState(() => _date = date);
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
        editingId: widget.note?.id,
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
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final sites = ref.watch(sitesProvider).value ?? [widget.site];
    final hasPhotos = _picked.isNotEmpty || (widget.note?.photoCount ?? 0) > _removed.length;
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
                if (widget.note != null) ...[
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
                ] else
                  Text('${widget.site.name} · ${formatLogDate(context, _date)}'),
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
