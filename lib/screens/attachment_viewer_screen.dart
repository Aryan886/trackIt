import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/entry_enums.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class AttachmentViewerScreen extends StatefulWidget {
  const AttachmentViewerScreen({super.key, required this.attachments});

  final List<Attachment> attachments;

  @override
  State<AttachmentViewerScreen> createState() => _AttachmentViewerScreenState();
}

class _AttachmentViewerScreenState extends State<AttachmentViewerScreen> {
  late final _pages = _availablePages();

  Future<List<Attachment>> _availablePages() async {
    final available = <Attachment>[];
    for (final page in widget.attachments) {
      if (await page.file.exists()) available.add(page);
    }
    return available;
  }

  int _index = 0;
  bool _zoomed = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return FutureBuilder<List<Attachment>>(
      future: _pages,
      builder: (context, snapshot) {
        final pages = snapshot.data ?? [];
        if (pages.isEmpty) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: snapshot.connectionState != ConnectionState.done
                  ? const CircularProgressIndicator()
                  : EmptyState(
                      icon: Icons.broken_image_outlined,
                      title: snapshot.hasError
                          ? strings.unreadableAttachment
                          : strings.noAttachments,
                    ),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(strings.attachmentPosition(_index + 1, pages.length)),
          ),
          body: PageView.builder(
            physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
            itemCount: pages.length,
            onPageChanged: (index) => setState(() {
              _index = index;
              _zoomed = false;
            }),
            itemBuilder: (_, index) {
              final page = pages[index];
              return switch (page.fileType) {
                AttachmentFileType.image => _ZoomableImage(
                  key: ValueKey(page.id),
                  file: page.file,
                  onZoomChanged: (zoomed) => setState(() => _zoomed = zoomed),
                ),
                AttachmentFileType.pdf => _PdfPages(
                  key: ValueKey(page.id),
                  path: page.file.path,
                ),
              };
            },
          ),
        );
      },
    );
  }
}

Widget _unreadable(BuildContext context) =>
    Center(child: Text(AppLocalizations.of(context).unreadableAttachment));

/// A photo that pinch-zooms up to 5×. Tells the viewer when it goes in or
/// out of zoom.
class _ZoomableImage extends StatefulWidget {
  const _ZoomableImage({
    super.key,
    required this.file,
    required this.onZoomChanged,
  });

  final File file;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.canvasSoft,
      child: InteractiveViewer(
        transformationController: _transform,
        maxScale: 5,
        onInteractionEnd: (_) =>
            widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.01),
        child: Center(
          child: Image.file(
            widget.file,
            errorBuilder: (_, error, stack) {
              debugPrint('Cannot display ${widget.file.path}: $error\n$stack');
              return _unreadable(context);
            },
          ),
        ),
      ),
    );
  }
}

/// A PDF's pages, one screen each, scrolled up and down. Vertical so a
/// sideways swipe still moves to the next attachment.
class _PdfPages extends StatefulWidget {
  const _PdfPages({super.key, required this.path});

  final String path;

  @override
  State<_PdfPages> createState() => _PdfPagesState();
}

class _PdfPagesState extends State<_PdfPages> {
  late final _document = PdfDocument.openFile(widget.path);
  late final _controller = PdfController(document: _document);

  @override
  void dispose() {
    _controller.dispose();
    // pdfx doesn't close the document itself; a file that failed to open
    // has nothing to close.
    _document.then(
      (document) => document.close(),
      onError: (Object error) => debugPrint("Failed to open PDF: $error"),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PdfView(
      controller: _controller,
      scrollDirection: Axis.vertical,
      backgroundDecoration: const BoxDecoration(color: AppColors.canvasSoft),
      builders: PdfViewBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        errorBuilder: (_, _) => _unreadable(context),
      ),
    );
  }
}
