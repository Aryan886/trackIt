import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/work_notes_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';
import 'photo_strip.dart';

/// A work note's first photo as a small thumbnail ("+N" when there are
/// more), beside its text; tap to open it.
class WorkNoteRow extends ConsumerWidget {
  const WorkNoteRow({super.key, required this.note, required this.onTap});

  static const thumbnailSize = 48.0;

  final WorkNote note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(attachmentRepositoryProvider).value?.storage;
    final path = note.firstPath;
    final more = note.photoCount - 1;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (note.photoCount > 0) ...[
              Semantics(
                label: AppLocalizations.of(context).photoCount(note.photoCount),
                excludeSemantics: true,
                child: Stack(
                  children: [
                    if (storage != null && path != null)
                      PageThumbnail(file: storage.resolve(path), pdf: path.endsWith('.pdf'), size: thumbnailSize)
                    else
                      const SizedBox.square(
                        dimension: thumbnailSize,
                        child: Icon(Icons.image_outlined, color: AppColors.body),
                      ),
                    if (more > 0)
                      Positioned(right: 2, bottom: 2, child: _MoreBadge(count: more)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            if (note.body.isNotEmpty) Expanded(child: Text(note.body)) else const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _MoreBadge extends StatelessWidget {
  const _MoreBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          '+$count',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.onPrimary),
        ),
      ),
    );
  }
}
