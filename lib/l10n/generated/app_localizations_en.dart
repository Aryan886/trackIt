// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TrackIt';

  @override
  String get navLog => 'Log';

  @override
  String get navOverview => 'Overview';

  @override
  String get navPending => 'Pending';

  @override
  String get navManage => 'Manage';

  @override
  String get placeholderMessage => 'This screen is still being built.';

  @override
  String attachmentPosition(int position, int count) {
    return '$position of $count';
  }

  @override
  String get noAttachments => 'No attachments available';

  @override
  String get unreadableAttachment => 'Couldn\'t open this attachment';
}
