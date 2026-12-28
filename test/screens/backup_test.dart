import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/services/backup_service.dart';
import 'package:trackit/utils/file_size.dart';

import '../helpers/app_harness.dart';

class _Backups extends Fake implements BackupService {
  bool shared = false;
  bool restored = false;
  int released = 0;

  @override
  Future<int> storageBytes() async => 4200000;

  @override
  Future<bool> backup(Future<bool> Function(int, int) confirm) async => await confirm(8400000, 1000) && shared;

  @override
  Future<File?> pickBackup() async => File('test.zip');

  @override
  Future<void> releasePick(File zip) async => released++;

  @override
  Future<void> restore(File zip) async => restored = true;
}

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    // The modal progress spinner keeps animating behind confirmation dialogs.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('storage and date reflect only a completed share', (tester) async {
    final backups = _Backups();
    final app = await pumpApp(tester, backups: backups);
    final labels = app.l10n;
    await tap(tester, navTab(labels.navManage));
    expect(find.text(formatFileSize(4200000)), findsOneWidget);
    await tap(tester, find.text(labels.backup));
    expect(find.text(labels.exportLow), findsOneWidget);
    await tap(tester, find.text(labels.exportContinue));
    expect(app.lastUsed.lastBackup, isNull);
    backups.shared = true;
    await tap(tester, find.text(labels.backup));
    await tap(tester, find.text(labels.exportContinue));
    expect(app.lastUsed.lastBackup, app.clock.now);
    expect(find.textContaining('2026'), findsOneWidget);
  });

  testWidgets('replacement requires explicit confirmation', (tester) async {
    final backups = _Backups();
    final labels = (await pumpApp(tester, backups: backups)).l10n;
    await tap(tester, navTab(labels.navManage));
    await tap(tester, find.text(labels.restore));
    await tap(tester, find.text(labels.cancel));
    expect(backups.restored, isFalse);
    expect(backups.released, 1);
    await tap(tester, find.text(labels.restore));
    await tap(tester, find.text(labels.replaceAll));
    expect(backups.restored, isTrue);
    expect(backups.released, 2);
    expect(find.text(labels.restoreDone), findsOneWidget);
  });
}
