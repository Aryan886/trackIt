import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../models/local_date.dart';
import 'day_state.dart';
import 'overview_state.dart';

/// Reloads every screen that lists entries (day page, Pending, Overview)
/// after an entry is written. Pass a ref's or container's `invalidate`.
void refreshEntries(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(dayCountsProvider);
  invalidate(dayBillsProvider);
  invalidate(workNoteProvider);
  invalidate(dayMaterialLogsProvider);
  invalidate(dayQuotationsProvider);
  invalidate(pendingQuotationsProvider);
  invalidate(dayPaymentsProvider);
  invalidate(typedPayeeNamesProvider);
  invalidate(overviewProvider);
}

/// Reloads one day's labour, its counts and the Overview.
void refreshLabour(ProviderContainer container, String siteId, LocalDate date) {
  container.invalidate(labourCountsProvider((siteId, date)));
  container.invalidate(dayCountsProvider((siteId, date)));
  container.invalidate(overviewProvider);
}
