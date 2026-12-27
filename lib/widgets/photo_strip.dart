import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/entry_enums.dart';
import '../screens/attachment_viewer_screen.dart';
import '../services/pickers.dart';
import '../theme/app_theme.dart';
import '../utils/file_types.dart';

/// Saved photos (tap to view) and picked ones, each removable until the
/// entry is saved, then the Add photo button.
class PhotoStrip extends ConsumerWidget {
  const PhotoStrip({
    super.key,
    this.addKey,
    this.removeKey,
    required this.saved,
    required this.removed,
    required this.picked,
    required this.onRemoveSaved,
    required this.onRemove,
    required this.onAdd,
  });

  final Future<List<Attachment>> saved;

  /// Ids of saved photos marked for removal: hidden here.
  final Set<String> removed;
  final List<String> picked;
  final ValueChanged<String> onRemoveSaved;
  final ValueChanged<String> onRemove;
  final ValueChanged<List<String>> onAdd;
  final Key? addKey;
  final Key Function(String)? removeKey;

  Future<void> _addPhotos(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final pickers = ref.read(photoPickersProvider);
    final picker = await showModalBottomSheet<FilesPicker>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, pick) in [
              (Icons.photo_camera_outlined, l10n.photoCamera, pickers.camera),
              (Icons.photo_library_outlined, l10n.photoGallery, pickers.gallery),
              (Icons.folder_outlined, l10n.photoFiles, pickers.files),
            ])
              ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, pick)),
          ],
        ),
      ),
    );
    if (picker == null) return;
    try {
      final paths = await picker();
      if (context.mounted) onAdd(paths);
    } on CameraAccessDeniedException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.cameraDenied)));
      }
    } catch (error) {
      debugPrint('Picking photos failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.loadErrorTitle)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<List<Attachment>>(
      future: saved,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Loading photos failed: ${snapshot.error}');
          return Text(l10n.loadErrorTitle);
        }
        final savedPages = [
          for (final page in snapshot.data ?? const <Attachment>[])
            if (!removed.contains(page.id)) page,
        ];
        return Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final page in savedPages)
              _Removable(
                removeKey: removeKey?.call(page.id),
                tooltip: l10n.removePhoto,
                onRemove: () => onRemoveSaved(page.id),
                child: _Thumb(
                  file: page.file,
                  pdf: page.fileType == AttachmentFileType.pdf,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => AttachmentViewerScreen(attachments: savedPages)),
                  ),
                ),
              ),
            for (final path in picked)
              _Removable(
                tooltip: l10n.removePhoto,
                onRemove: () => onRemove(path),
                child: _Thumb(file: File(path), pdf: attachmentFileTypeFor(path) == AttachmentFileType.pdf),
              ),
            OutlinedButton.icon(
              key: addKey,
              onPressed: () => _addPhotos(context, ref),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(l10n.addPhoto),
            ),
          ],
        );
      },
    );
  }
}

/// [child] with a small remove button on its corner.
class _Removable extends StatelessWidget {
  const _Removable({required this.tooltip, required this.onRemove, required this.child, this.removeKey});

  final String tooltip;
  final VoidCallback onRemove;
  final Widget child;
  final Key? removeKey;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -AppSpacing.xs,
          right: -AppSpacing.xs,
          child: IconButton.filled(
            key: removeKey,
            tooltip: tooltip,
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.file, required this.pdf, this.onTap});

  static const size = 64.0;

  final File file;
  final bool pdf;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget placeholder(IconData icon) => ColoredBox(
      color: AppColors.canvasSoft,
      child: Center(child: Icon(icon, color: AppColors.body)),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: SizedBox.square(
          dimension: size,
          child: pdf
              ? placeholder(Icons.picture_as_pdf_outlined)
              : Image.file(
                  file,
                  fit: BoxFit.cover,
                  cacheWidth: 192,
                  errorBuilder: (_, _, _) => placeholder(Icons.image_outlined),
                ),
        ),
      ),
    );
  }
}
