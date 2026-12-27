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
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get saveFailed => 'Couldn\'t save. Try again.';

  @override
  String get loadErrorTitle => 'Couldn\'t load your data';

  @override
  String get loadErrorMessage =>
      'Close TrackIt and open it again. Your entries are still on the phone.';

  @override
  String get firstSiteTitle => 'Add your first site';

  @override
  String get firstSiteMessage =>
      'Every entry belongs to a site. You can add more sites later in Manage.';

  @override
  String get siteNameLabel => 'Site name';

  @override
  String get siteLocationLabel => 'Location (optional)';

  @override
  String get nameRequired => 'Enter a name';

  @override
  String get previousDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get futureDateTitle => 'Log a future date?';

  @override
  String futureDateMessage(String date) {
    return '$date hasn\'t happened yet. Entries will be saved on that date.';
  }

  @override
  String get futureDateConfirm => 'Use this date';

  @override
  String get kindWorkDone => 'Work done';

  @override
  String get kindLabour => 'Labour';

  @override
  String get kindMaterials => 'Materials';

  @override
  String get kindQuotations => 'Quotations';

  @override
  String get kindBills => 'Bills';

  @override
  String get kindPayments => 'Payments';

  @override
  String get sectionEntriesSoon => 'Entries will be listed here.';

  @override
  String get addEntry => 'Add entry';

  @override
  String get addMaterial => 'Material';

  @override
  String get addLabour => 'Labour';

  @override
  String get editLabour => 'Edit labour';

  @override
  String get addWorkDone => 'Work done';

  @override
  String get editWorkDone => 'Edit work done';

  @override
  String get addQuotation => 'Quotation';

  @override
  String get addBill => 'Bill';

  @override
  String get addPayment => 'Payment';

  @override
  String get comingSoon => 'Not built yet. Coming in a later trial.';

  @override
  String get delete => 'Delete';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Unarchive';

  @override
  String archivedGroup(int count) {
    return 'Archived ($count)';
  }

  @override
  String get manageSites => 'Sites';

  @override
  String get addSite => 'Add site';

  @override
  String get editSite => 'Edit site';

  @override
  String get sitesEmpty => 'No active sites. Add one to start logging.';

  @override
  String deleteItemTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteItemMessage => 'Nothing uses it yet. This can\'t be undone.';

  @override
  String itemInUseTitle(String name) {
    return '$name is in use';
  }

  @override
  String itemInUseMessage(String name) {
    return '$name can\'t be deleted because entries use it. Archive it to hide it from pickers. Its entries stay in the Overview and reports.';
  }

  @override
  String siteNameTaken(String name) {
    return 'There\'s already a site called $name';
  }

  @override
  String attachmentPosition(int position, int count) {
    return '$position of $count';
  }

  @override
  String get noAttachments => 'No attachments available';

  @override
  String get unreadableAttachment => 'Couldn\'t open this attachment';
}
