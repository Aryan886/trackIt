import '../l10n/generated/app_localizations.dart';
import '../models/entry_enums.dart';
import '../models/payee.dart';

/// The chip and row word for [mode].
String paymentModeLabel(AppLocalizations l10n, PaymentMode mode) => switch (mode) {
  PaymentMode.cash => l10n.modeCash,
  PaymentMode.upi => l10n.modeUpi,
  PaymentMode.cheque => l10n.modeCheque,
  PaymentMode.bank => l10n.modeBank,
};

/// "Contractor" or "Vendor"; null for a typed name.
String? payeeKindLabel(AppLocalizations l10n, Payee payee) => switch (payee) {
  ContractorPayee() => l10n.payeeContractor,
  VendorPayee() => l10n.payeeVendor,
  NamedPayee() => null,
};
