import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/local_date.dart';
import '../services/attachment_storage.dart';
import '../services/backup_service.dart';
import '../services/export_service.dart';
import '../services/pickers.dart';
import 'attachment_repository.dart';
import 'bills_repository.dart';
import 'contractors_repository.dart';
import 'day_repository.dart';
import 'labour_repository.dart';
import 'last_used.dart';
import 'material_logs_repository.dart';
import 'materials_repository.dart';
import 'payments_repository.dart';
import 'quotations_repository.dart';
import 'sites_repository.dart';
import 'trades_repository.dart';
import 'vendors_repository.dart';
import 'work_notes_repository.dart';

final shareCacheProvider = Provider<String?>((ref) => null);

final sharedFilesProvider = Provider<Stream<List<SharedFile>>>(
  (ref) => FlutterSharingIntent.instance.sharedFiles,
);

final billsRepositoryProvider = Provider<BillsRepository>(
  (ref) => BillsRepository(ref.watch(databaseProvider)),
);

final workNotesRepositoryProvider = Provider<WorkNotesRepository>(
  (ref) => WorkNotesRepository(ref.watch(databaseProvider)),
);

/// The open database. `main` overrides this with the real one; tests
/// override it with an in-memory ffi database.
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

/// Last-used site, material type and payment mode.
final lastUsedProvider = Provider<LastUsed>(
  (ref) => throw UnimplementedError('lastUsedProvider must be overridden'),
);

/// The wall clock. Tests override it to move time by hand.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today's local date. The app calls [Today.refresh] when it comes back to
/// the foreground, so a phone left open overnight moves on to the new day.
final todayProvider = NotifierProvider<Today, LocalDate>(Today.new);

class Today extends Notifier<LocalDate> {
  @override
  LocalDate build() => LocalDate.fromDateTime(ref.watch(clockProvider)());

  void refresh() {
    final now = LocalDate.fromDateTime(ref.read(clockProvider)());
    if (now != state) state = now;
  }
}

final sitesRepositoryProvider = Provider<SitesRepository>(
  (ref) => SitesRepository(ref.watch(databaseProvider)),
);

final materialsRepositoryProvider = Provider<MaterialsRepository>(
  (ref) => MaterialsRepository(ref.watch(databaseProvider)),
);

final tradesRepositoryProvider = Provider<TradesRepository>(
  (ref) => TradesRepository(ref.watch(databaseProvider)),
);

final vendorsRepositoryProvider = Provider<VendorsRepository>(
  (ref) => VendorsRepository(ref.watch(databaseProvider)),
);

final contractorsRepositoryProvider = Provider<ContractorsRepository>(
  (ref) => ContractorsRepository(ref.watch(databaseProvider)),
);

final labourRepositoryProvider = Provider<LabourRepository>(
  (ref) => LabourRepository(ref.watch(databaseProvider)),
);

final materialLogsRepositoryProvider = Provider<MaterialLogsRepository>(
  (ref) => MaterialLogsRepository(ref.watch(databaseProvider)),
);

final quotationsRepositoryProvider = Provider<QuotationsRepository>(
  (ref) => QuotationsRepository(ref.watch(databaseProvider), clock: ref.watch(clockProvider)),
);

final paymentsRepositoryProvider = Provider<PaymentsRepository>(
  (ref) => PaymentsRepository(ref.watch(databaseProvider), clock: ref.watch(clockProvider)),
);

/// Where entry photos come from. Tests override it with fakes.
final photoPickersProvider = Provider<PhotoPickers>((ref) => const PhotoPickers());
final exportServiceProvider = Provider<ExportService>((ref) => ExportService());
final backupServiceProvider = Provider<BackupService>(
  (ref) => throw UnimplementedError('backupServiceProvider must be overridden'),
);

final dayRepositoryProvider = Provider<DayRepository>(
  (ref) => DayRepository(ref.watch(databaseProvider)),
);

final attachmentRepositoryProvider = FutureProvider<AttachmentRepository>((
  ref,
) async {
  final database = ref.watch(databaseProvider);
  final directory = await getApplicationDocumentsDirectory();
  final repository = AttachmentRepository(
    database,
    AttachmentStorage(directory),
  );
  await repository.recoverDeletes();
  return repository;
});
