import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';

String quotationType(AppLocalizations labels, Quotation quote) =>
    quote.isLabour ? labels.labourQuotationType : labels.materialQuotationType;

String? pricingLabel(AppLocalizations labels, Quotation quote) =>
    switch (quote.pricingMethod) {
      PricingMethod.unit => labels.perUnit,
      PricingMethod.day => labels.perDay,
      PricingMethod.lumpSum => labels.lumpSum,
      null => null,
    };
