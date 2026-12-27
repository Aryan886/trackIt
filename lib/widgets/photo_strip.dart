import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/entry_enums.dart';
import '../screens/attachment_viewer_screen.dart';
import '../services/pdf_thumbnail.dart';
import '../services/pickers.dart';
import '../theme/app_theme.dart';
import '../utils/file_types.dart';

Future<({BillSource source, List<String> paths})?> pickPages(BuildContext context, PhotoPickers pickers) async {
  final l10n = AppLocalizations.of(context);

  final picker = await showModalBottomSheet<(BillSource, FilesPicker)>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, label, source, pick) in [
            (Icons.photo_camera_outlined, l10n.photoCamera, BillSource.camera, pickers.camera),
            (Icons.photo_library_outlined, l10n.photoGallery, BillSource.gallery, pickers.gallery),
            (Icons.folder_outlined, l10n.photoFiles, BillSource.file, pickers.files),
          ])
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, (source, pick))),
        ],
      ),
    ),
  );
  if (picker == null) return null;
  try {
    final paths = await picker.$2();
    if (paths.isNotEmpty) return (source: picker.$1, paths: paths);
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
  return null;
}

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
  final ValueChanged<int> onRemove;
  final ValueChanged<List<String>> onAdd;
  final Key? addKey;
  final Key Function(String)? removeKey;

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
                child: PageThumbnail(
                  file: page.file,
                  pdf: page.fileType == AttachmentFileType.pdf,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => AttachmentViewerScreen(attachments: savedPages)),
                  ),
                ),
              ),
            for (final (index, path) in picked.indexed)
              _Removable(
                tooltip: l10n.removePhoto,
                onRemove: () => onRemove(index),
                child: PageThumbnail(file: File(path), pdf: attachmentFileTypeFor(path) == AttachmentFileType.pdf),
              ),
            OutlinedButton.icon(
              key: addKey,
              onPressed: () async {
                final result = await pickPages(context, ref.read(photoPickersProvider));
                if (result != null && context.mounted) onAdd(result.paths);
              },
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

final _pdfPreview = FutureProvider.autoDispose.family((ref, String path) => renderPdfThumbnail(path));

class PageThumbnail extends ConsumerWidget {
  const PageThumbnail({super.key, required this.file, required this.pdf, this.onTap, this.size = defaultSize});

  static const defaultSize = 64.0;

  final File file;
  final bool pdf;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              ? ref
                    .watch(_pdfPreview(file.path))
                    .when(
                      data: (bytes) => bytes == null
                          ? placeholder(Icons.picture_as_pdf_outlined)
                          : Image.memory(bytes, fit: BoxFit.cover),
                      loading: () => placeholder(Icons.picture_as_pdf_outlined),
                      error: (error, stack) {
                        debugPrint('PDF preview failed: $error');
                        return placeholder(Icons.picture_as_pdf_outlined);
                      },
                    )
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
