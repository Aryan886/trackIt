import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/local_date.dart';
import '../utils/dates.dart';
import 'confirm_dialog.dart';

String formatLogDate(BuildContext context, LocalDate date) =>
    formatDayDate(date, Localizations.localeOf(context).toLanguageTag());

/// The day arrows can step beyond the calendar's usual range.
Future<LocalDate?> pickLogDate(
  BuildContext context,
  LocalDate current,
  LocalDate today, {
  LocalDate? stepTo,
}) async {
  LocalDate selected;
  if (stepTo != null) {
    selected = stepTo;
  } else {
    const first = LocalDate(2000, 1, 1);
    final last = today.addDays(365);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.toDateTime(),
      firstDate: (current.isBefore(first) ? current : first).toDateTime(),
      lastDate: (current.isAfter(last) ? current : last).toDateTime(),
    );
    if (picked == null || !context.mounted) return null;
    selected = LocalDate.fromDateTime(picked);
  }
  if (selected == current) return null;
  if (!selected.isAfter(today)) return selected;

  final labels = AppLocalizations.of(context);
  final confirmed = await showConfirmDialog(
    context,
    title: labels.futureDateTitle,
    message: labels.futureDateMessage(formatLogDate(context, selected)),
    confirmLabel: labels.futureDateConfirm,
  );
  return confirmed ? selected : null;
}
