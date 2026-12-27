import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bills_repository.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../utils/money.dart';
import 'photo_strip.dart';

class BillRow extends ConsumerWidget {
  const BillRow({super.key, required this.bill, required this.onTap});

  final Bill bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachments = ref.watch(attachmentRepositoryProvider);
    if (attachments.hasError) debugPrint('Loading bill storage failed: ${attachments.error}');
    final storage = attachments.value?.storage;
    final path = bill.firstPath;
    final labels = AppLocalizations.of(context);
    final details = [
      if (bill.contractor != null && bill.number != null) bill.number!,
      ?bill.trade,
      if (bill.amountPaise case final amount?) formatPaise(amount),
      labels.billPages(bill.pageCount),
    ];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: storage == null || path == null
          ? const Icon(Icons.receipt_long_outlined)
          : PageThumbnail(file: storage.resolve(path), pdf: path.endsWith('.pdf')),
      title: Text(bill.contractor ?? bill.number ?? labels.addBill),
      subtitle: Text(details.join(' · ')),
      onTap: onTap,
    );
  }
}
