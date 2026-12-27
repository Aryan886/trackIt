import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/sites_state.dart';
import '../models/local_date.dart';
import 'log_date_picker.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/entry_enums.dart';
import '../screens/attachment_viewer_screen.dart';
import '../theme/app_theme.dart';
import 'entry_form_parts.dart';
import 'photo_strip.dart';

/// What the engineer chose on an entry's view sheet.
enum EntryViewAction { edit, delete }

/// One labelled line of an entry's view. Lines with no value are left out.
typedef ViewLine = (String label, String? value);

/// The Date and Site lines every entry's view starts with.
List<ViewLine> placeLines(BuildContext context, ProviderContainer container, String siteId, LocalDate date) {
  final l10n = AppLocalizations.of(context);
  final sites = container.read(sitesProvider).value ?? const [];
  return [
    (l10n.dateLabel, formatLogDate(context, date)),
    (l10n.siteLabel, sites.where((site) => site.id == siteId).firstOrNull?.name),
  ];
}

/// Shows an entry read-only: [title], its [lines], the photos or pages of
/// [owner] and [ownerId] (tap for the full-screen viewer), [extra] below,
/// then Delete (when [onDelete] is offered) and Edit. Pops with the choice.
Future<EntryViewAction?> showEntryView(
  BuildContext context, {
  required String title,
  List<ViewLine> lines = const [],
  AttachmentOwner? owner,
  String? ownerId,
  Widget? extra,
  bool canDelete = true,
}) {
  return showModalBottomSheet<EntryViewAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => EntryViewSheet(
      title: title,
      lines: lines,
      owner: owner,
      ownerId: ownerId,
      extra: extra,
      canDelete: canDelete,
    ),
  );
}

class EntryViewSheet extends ConsumerWidget {
  const EntryViewSheet({
    super.key,
    required this.title,
    required this.lines,
    this.owner,
    this.ownerId,
    this.extra,
    this.canDelete = true,
  });

  static const editKey = ValueKey('entry-view-edit');
  static const deleteKey = ValueKey('entry-view-delete');

  final String title;
  final List<ViewLine> lines;
  final AttachmentOwner? owner;
  final String? ownerId;
  final Widget? extra;
  final bool canDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: formScrollPadding(context, top: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final (label, value) in lines)
            if (value != null && value.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: textTheme.labelMedium?.copyWith(color: AppColors.mute)),
                    Text(value, style: textTheme.bodyLarge),
                  ],
                ),
              ),
          if (owner != null && ownerId != null) _Pages(owner: owner!, ownerId: ownerId!),
          ?extra,
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (canDelete)
                Expanded(
                  child: OutlinedButton.icon(
                    key: deleteKey,
                    onPressed: () => Navigator.pop(context, EntryViewAction.delete),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.delete),
                  ),
                ),
              if (canDelete) const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  key: editKey,
                  onPressed: () => Navigator.pop(context, EntryViewAction.edit),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.edit),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The entry's saved photos or pages as thumbnails; none, nothing shown.
class _Pages extends ConsumerWidget {
  const _Pages({required this.owner, required this.ownerId});

  final AttachmentOwner owner;
  final String ownerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(_pagesProvider((owner, ownerId)));
    final list = pages.value ?? const <Attachment>[];
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final page in list)
            PageThumbnail(
              file: page.file,
              pdf: page.fileType == AttachmentFileType.pdf,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => AttachmentViewerScreen(attachments: list)),
              ),
            ),
        ],
      ),
    );
  }
}

final _pagesProvider = FutureProvider.autoDispose.family<List<Attachment>, (AttachmentOwner, String)>(
  (ref, key) async => (await ref.watch(attachmentRepositoryProvider.future)).list(key.$1, key.$2),
);
