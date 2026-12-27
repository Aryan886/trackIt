import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/trades_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/trade.dart';
import '../widgets/pick_list_form.dart';
import 'pick_list_screen.dart';

/// Manage > Trades: add, rename, archive, reorder.
class TradesScreen extends StatelessWidget {
  const TradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PickListScreen<Trade>(
      provider: tradesProvider,
      title: l10n.manageTrades,
      addLabel: l10n.addTrade,
      emptyMessage: l10n.tradesEmpty,
      editor: (trade) => TradeEditScreen(trade: trade),
    );
  }
}

/// Add a trade ([trade] null) or edit one.
class TradeEditScreen extends ConsumerWidget {
  const TradeEditScreen({super.key, this.trade});

  final Trade? trade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(tradesProvider.notifier);
    final trade = this.trade;
    return PickListEditScreen<Trade>(
      provider: tradesProvider,
      item: trade,
      title: trade == null ? l10n.addTrade : l10n.editTrade,
      form: PickListForm(
        nameLabel: l10n.tradeNameLabel,
        nameTaken: l10n.tradeNameTaken,
        initialName: trade?.name ?? '',
        onSave: (name) async {
          await (trade == null ? notifier.add(name: name) : notifier.edit(trade.id, name: name));
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }
}
