import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/export_service.dart';
import '../theme/app_theme.dart';
import '../utils/file_size.dart';

class ExportResultScreen extends ConsumerStatefulWidget {
  const ExportResultScreen({super.key, required this.result});

  final ExportResult result;

  @override
  ConsumerState<ExportResultScreen> createState() => _ExportResultScreenState();
}

class _ExportResultScreenState extends ConsumerState<ExportResultScreen> {
  bool busy = false;

  Future<void> _send({required bool save}) async {
    if (busy) return;
    final result = widget.result;
    final labels = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      final service = ref.read(exportServiceProvider);
      if (save) {
        final saved = await service.save(result);
        if (mounted && saved) messenger.showSnackBar(SnackBar(content: Text(labels.exportSaved)));
      } else {
        await service.share(result);
      }
    } catch (error, stack) {
      debugPrint('Report delivery failed: $error\n$stack');
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(save ? labels.saveFailed : labels.exportShareFailed)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final result = widget.result;
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(labels.exportReady)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Icon(Icons.task_outlined, size: 48, color: AppColors.mute),
            const SizedBox(height: AppSpacing.lg),
            Text(p.basename(result.file.path), textAlign: TextAlign.center, style: text.titleMedium),
            Text(formatFileSize(result.size), textAlign: TextAlign.center, style: text.bodyLarge),
            for (final message in [
              if (result.large) labels.exportLarge,
              if (result.missing > 0) labels.exportMissing(result.missing),
            ])
              ListTile(leading: const Icon(Icons.warning_amber), title: Text(message)),
            const SizedBox(height: AppSpacing.s2xl),
            FilledButton.icon(
              onPressed: busy ? null : () => _send(save: false),
              icon: const Icon(Icons.share_outlined),
              label: Text(labels.exportShare),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => _send(save: true),
              icon: const Icon(Icons.download_outlined),
              label: Text(labels.exportSave),
            ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
