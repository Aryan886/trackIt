import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:path/path.dart' as p;

import '../data/providers.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/entry_enums.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../screens/add_quotation_screen.dart';
import '../screens/bill_screen.dart';
import '../screens/payment_form.dart';
import '../utils/file_types.dart';

/// The Log tab stays mounted under every route, including first-site setup.
class ShareInListener extends ConsumerStatefulWidget {
  const ShareInListener({super.key, required this.builder});

  final Widget Function(bool pending) builder;

  @override
  ConsumerState<ShareInListener> createState() => _ShareInListenerState();
}

class _ShareInListenerState extends ConsumerState<ShareInListener> {
  late final StreamSubscription<List<SharedFile>> _subscription;
  final _pending = Queue<List<SharedFile>>();
  bool _reviewing = false;

  @override
  void initState() {
    super.initState();
    _subscription = ref
        .read(sharedFilesProvider)
        .listen((files) => setState(() => _pending.add(files)), onError: _failed);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  void _failed(Object error) {
    debugPrint('Opening shared document failed: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).billShareFailed)));
  }

  Future<void> _reviewNext() async {
    if (!mounted || _reviewing || _pending.isEmpty) return;
    final site = ref.read(activeSiteProvider).value;
    if (site == null) return;
    _reviewing = true;
    final files = _pending.removeFirst();
    final cache = ref.read(shareCacheProvider);
    final copies = <String>{};
    for (final file in files) {
      final path = file.value;
      if (file.type != SharedMediaType.IMAGE && file.type != SharedMediaType.FILE) continue;
      if (path == null || cache == null) continue;
      // Only the plugin owns <cache>/fsi/<uuid>/. Never change a sender's file.
      final folder = p.dirname(path);
      if (p.equals(p.dirname(folder), cache) && RegExp(r'^[0-9a-f-]{36}$').hasMatch(p.basename(folder))) {
        copies.add(folder);
      }
    }
    final paths = <String>[];
    try {
      for (final file in files) {
        if (file.type == SharedMediaType.TEXT || file.type == SharedMediaType.URL) continue;
        final path = file.value;
        if (path == null || path.isEmpty) throw const FormatException('Missing shared file');
        if (attachmentFileTypeFor(path) != null) {
          paths.add(path);
          continue;
        }
        final type = attachmentFileTypeFor(path, mimeType: file.mimeType);
        if (type == null || !copies.contains(p.dirname(path))) throw const FormatException('Unsupported shared file');
        final extension = type == AttachmentFileType.pdf ? 'pdf' : 'jpg';
        paths.add((await File(path).rename('$path.$extension')).path);
      }
      if (paths.isEmpty) throw const FormatException('No document pages');
      if (!mounted) return;
      final today = LocalDate.fromDateTime(ref.read(clockProvider)());
      final labels = AppLocalizations.of(context);
      final kind = await showModalBottomSheet<EntryKind>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(title: Text(labels.documentKind, style: Theme.of(context).textTheme.titleLarge)),
              if (paths.length == 1 && attachmentFileTypeFor(paths.single) == AttachmentFileType.image)
                ListTile(
                  key: const ValueKey('share-payment'),
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(labels.addPayment),
                  subtitle: Text(labels.scanPayment),
                  onTap: () => Navigator.pop(context, EntryKind.payments),
                )
              else if (paths.length > 1)
                Text(labels.oneReceipt),
              ListTile(
                key: const ValueKey('share-bill'),
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(labels.addBill),
                onTap: () => Navigator.pop(context, EntryKind.bills),
              ),
              ListTile(
                leading: const Icon(Icons.request_quote_outlined),
                title: Text(labels.addQuotation),
                onTap: () => Navigator.pop(context, EntryKind.quotations),
              ),
            ],
          ),
        ),
      );
      if (!mounted || kind == null) return;
      if (kind == EntryKind.payments) {
        await PaymentForm.showSheet(context, siteId: site.id, date: today, screenshot: paths.single);
      } else if (kind == EntryKind.bills) {
        await openBill(context, site, today, shared: paths);
      } else {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => AddQuotationScreen(siteId: site.id, date: today, shared: paths),
          ),
        );
      }
    } catch (error) {
      _failed(error);
    } finally {
      for (final folder in copies) {
        try {
          await Directory(folder).delete(recursive: true);
        } on FileSystemException catch (error) {
          debugPrint('Removing shared document copy failed: $error');
        }
      }
      if (mounted) setState(() => _reviewing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final site = ref.watch(activeSiteProvider).value;
    if (!_reviewing && _pending.isNotEmpty && site != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reviewNext());
    }
    return widget.builder(_pending.isNotEmpty);
  }
}
