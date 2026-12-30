import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/contractors_state.dart';
import '../data/trades_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/contractor.dart';
import '../models/pick_list_item.dart';
import '../models/trade.dart';
import '../widgets/phone_field.dart';
import '../widgets/pick_list_form.dart';
import 'pick_list_screen.dart';

/// Manage > Contractors: add, edit, archive, reorder. Each row shows the
/// contractor's trade and phone.
class ContractorsScreen extends ConsumerWidget {
  const ContractorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tradeNames = {
      for (final trade in ref.watch(tradesProvider).value ?? const []) trade.id: trade.name,
    };
    return PickListScreen<Contractor>(
      provider: contractorsProvider,
      title: l10n.manageContractors,
      addLabel: l10n.addContractor,
      emptyMessage: l10n.contractorsEmpty,
      subtitleOf: (contractor) => switch ((tradeNames[contractor.tradeId], contractor.phone)) {
        (final trade?, final phone?) => l10n.contractorSummary(trade, phone),
        (final trade, final phone) => trade ?? phone,
      },
      editor: (contractor) => ContractorEditScreen(contractor: contractor),
    );
  }
}

/// Add a contractor ([contractor] null) or edit one: name, trade, phone.
class ContractorEditScreen extends ConsumerStatefulWidget {
  const ContractorEditScreen({super.key, this.contractor});

  static const tradeFieldKey = ValueKey('contractor-trade');
  static const phoneFieldKey = ValueKey('contractor-phone');

  final Contractor? contractor;

  @override
  ConsumerState<ContractorEditScreen> createState() => _ContractorEditScreenState();
}

class _ContractorEditScreenState extends ConsumerState<ContractorEditScreen> {
  late final _phone = TextEditingController(text: widget.contractor?.phone);
  late String? _tradeId = widget.contractor?.tradeId;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(String name) async {
    final notifier = ref.read(contractorsProvider.notifier);
    final contractor = widget.contractor;
    if (contractor == null) {
      final created = await notifier.add(name: name, tradeId: _tradeId, phone: _phone.text);
      if (mounted) Navigator.pop(context, created);
    } else {
      await notifier.edit(contractor.id, name: name, tradeId: _tradeId, phone: _phone.text);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contractor = widget.contractor;
    final trades = pickable(ref.watch(tradesProvider).value ?? const <Trade>[], keepId: contractor?.tradeId);
    return PickListEditScreen<Contractor>(
      provider: contractorsProvider,
      item: contractor,
      title: contractor == null ? l10n.addContractor : l10n.editContractor,
      form: PickListForm(
        nameLabel: l10n.contractorNameLabel,
        nameTaken: l10n.contractorNameTaken,
        initialName: contractor?.name ?? '',
        onSave: _save,
        fields: [
          DropdownButtonFormField<String?>(
            key: ContractorEditScreen.tradeFieldKey,
            initialValue: trades.any((t) => t.id == _tradeId) ? _tradeId : null,
            decoration: InputDecoration(labelText: l10n.tradeLabel),
            items: [
              DropdownMenuItem(value: null, child: Text(l10n.noTrade)),
              for (final trade in trades) DropdownMenuItem(value: trade.id, child: Text(trade.name)),
            ],
            onChanged: (id) => setState(() => _tradeId = id),
          ),
          PhoneField(key: ContractorEditScreen.phoneFieldKey, controller: _phone),
        ],
      ),
    );
  }
}
