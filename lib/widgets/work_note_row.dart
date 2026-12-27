import 'package:flutter/material.dart';

import '../data/work_notes_repository.dart';
import '../l10n/generated/app_localizations.dart';

/// A work note's text and photo count; tap to open it.
class WorkNoteRow extends StatelessWidget {
  const WorkNoteRow({super.key, required this.note, required this.onTap});

  final WorkNote note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (note.body.isNotEmpty) Text(note.body),
          if (note.photoCount > 0) Text(AppLocalizations.of(context).photoCount(note.photoCount)),
        ],
      ),
    );
  }
}
