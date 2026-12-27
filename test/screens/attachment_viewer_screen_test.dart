import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/l10n/generated/app_localizations.dart';
import 'package:trackit/models/attachment.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/screens/attachment_viewer_screen.dart';

class _Photo extends Fake implements File {
  _Photo(this.path, this.available);

  @override
  final String path;
  final bool available;

  @override
  Future<bool> exists() async => available;

  @override
  Future<int> length() async => 0;
}

void main() {
  Future<AppLocalizations> open(
    WidgetTester tester,
    List<bool> available,
  ) async {
    final pages = [
      for (var index = 0; index < available.length; index++)
        Attachment(
          id: '$index',
          filePath: '$index.jpg',
          file: _Photo('$index.jpg', available[index]),
          fileType: AttachmentFileType.image,
          sizeBytes: 1,
          pageOrder: index,
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AttachmentViewerScreen(attachments: pages),
      ),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(Scaffold)));
  }

  testWidgets('swipes past a missing file', (tester) async {
    final strings = await open(tester, [true, false, true]);
    expect(find.text(strings.attachmentPosition(1, 2)), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-600, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text(strings.attachmentPosition(2, 2)), findsOneWidget);
  });

  testWidgets('shows an empty state when every file is gone', (tester) async {
    final strings = await open(tester, [false]);
    expect(find.text(strings.noAttachments), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
  });
}
