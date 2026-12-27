import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// App name in the task switcher.
  ///
  /// In en, this message translates to:
  /// **'TrackIt'**
  String get appTitle;

  /// Bottom nav tab: the day page, home.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get navLog;

  /// Bottom nav tab: entries and totals over a date range.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// Bottom nav tab: quotations still waiting for a rate.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get navPending;

  /// Bottom nav tab: sites, materials, trades, contractors, vendors, backup.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get navManage;

  /// Temporary body text on tabs that have no content yet (trial builds only).
  ///
  /// In en, this message translates to:
  /// **'This screen is still being built.'**
  String get placeholderMessage;

  /// Button that saves a form.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Button that closes a dialog without changing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Snackbar when a form could not be written to the database for a reason other than a field error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Try again.'**
  String get saveFailed;

  /// Title when the database could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your data'**
  String get loadErrorTitle;

  /// Body when the database could not be read.
  ///
  /// In en, this message translates to:
  /// **'Close TrackIt and open it again. Your entries are still on the phone.'**
  String get loadErrorMessage;

  /// Heading of the Log tab on first launch, or when every site is archived.
  ///
  /// In en, this message translates to:
  /// **'Add your first site'**
  String get firstSiteTitle;

  /// Explains why a site is needed before logging anything.
  ///
  /// In en, this message translates to:
  /// **'Every entry belongs to a site. You can add more sites later in Manage.'**
  String get firstSiteMessage;

  /// Label of the site name field.
  ///
  /// In en, this message translates to:
  /// **'Site name'**
  String get siteNameLabel;

  /// Label of the optional site address or area field.
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get siteLocationLabel;

  /// Error under a name field left blank.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get nameRequired;

  /// Tooltip on the day page's back arrow.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get previousDay;

  /// Tooltip on the day page's forward arrow.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDay;

  /// Dialog title when the engineer moves the day page onto a date after today.
  ///
  /// In en, this message translates to:
  /// **'Log a future date?'**
  String get futureDateTitle;

  /// Dialog body for the future-date confirm.
  ///
  /// In en, this message translates to:
  /// **'{date} hasn\'t happened yet. Entries will be saved on that date.'**
  String futureDateMessage(String date);

  /// Confirms moving the day page onto a future date.
  ///
  /// In en, this message translates to:
  /// **'Use this date'**
  String get futureDateConfirm;

  /// Day page section title: the day's work note.
  ///
  /// In en, this message translates to:
  /// **'Work done'**
  String get kindWorkDone;

  /// Invalid labour input.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of 0 or more for {trade}.'**
  String invalidLabourCount(String trade);

  /// A trade and its daily worker count.
  ///
  /// In en, this message translates to:
  /// **'{trade} {count}'**
  String labourCount(String trade, int count);

  /// Move one trade to another date or site.
  ///
  /// In en, this message translates to:
  /// **'Move {trade}'**
  String moveLabour(String trade);

  /// Snackbar after removing saved labour counts.
  ///
  /// In en, this message translates to:
  /// **'Labour counts cleared.'**
  String get labourCleared;

  /// Restore deleted entries.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Confirm moving an entry.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get move;

  /// Explains how moving labour combines counts.
  ///
  /// In en, this message translates to:
  /// **'If this trade already has a count there, the counts will be added.'**
  String get mergeLabourHint;

  /// Day page section title: worker counts per trade.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get kindLabour;

  /// Day page section title: material received, used, returned.
  ///
  /// In en, this message translates to:
  /// **'Materials'**
  String get kindMaterials;

  /// Day page section title: rate quotes from vendors.
  ///
  /// In en, this message translates to:
  /// **'Quotations'**
  String get kindQuotations;

  /// Day page section title: contractor bills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get kindBills;

  /// Day page section title: money paid out.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get kindPayments;

  /// Temporary body of a day page section that has entries (trial builds only, until entry rows are built).
  ///
  /// In en, this message translates to:
  /// **'Entries will be listed here.'**
  String get sectionEntriesSoon;

  /// Tooltip on the day page's + button.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get addEntry;

  /// Add grid button: new material entry.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get addMaterial;

  /// Add grid button: labour counts for the day.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get addLabour;

  /// Add grid button when the day already has labour counts.
  ///
  /// In en, this message translates to:
  /// **'Edit labour'**
  String get editLabour;

  /// Add grid button: the day's work note.
  ///
  /// In en, this message translates to:
  /// **'Work done'**
  String get addWorkDone;

  /// Add grid button when the day already has a work note.
  ///
  /// In en, this message translates to:
  /// **'Edit work done'**
  String get editWorkDone;

  /// Add grid button: new quotation.
  ///
  /// In en, this message translates to:
  /// **'Quotation'**
  String get addQuotation;

  /// Add grid button: new contractor bill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get addBill;

  /// Add grid button: new payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get addPayment;

  /// Snackbar when an add grid button has no form yet (trial builds only).
  ///
  /// In en, this message translates to:
  /// **'Not built yet. Coming in a later trial.'**
  String get comingSoon;

  /// Button that deletes a pick-list item.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Button that hides a pick-list item from pickers, keeping its entries.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// Button that brings an archived pick-list item back into pickers.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get unarchive;

  /// Header of the collapsed group of archived items at the bottom of a Manage list.
  ///
  /// In en, this message translates to:
  /// **'Archived ({count})'**
  String archivedGroup(int count);

  /// Manage tab row and screen title for the sites list.
  ///
  /// In en, this message translates to:
  /// **'Sites'**
  String get manageSites;

  /// Button and screen title for adding a site.
  ///
  /// In en, this message translates to:
  /// **'Add site'**
  String get addSite;

  /// Screen title for editing a site.
  ///
  /// In en, this message translates to:
  /// **'Edit site'**
  String get editSite;

  /// Manage > Sites when no site is active.
  ///
  /// In en, this message translates to:
  /// **'No active sites. Add one to start logging.'**
  String get sitesEmpty;

  /// Manage tab row and screen title for the materials list.
  ///
  /// In en, this message translates to:
  /// **'Materials'**
  String get manageMaterials;

  /// Button and screen title for adding a material to the Manage list.
  ///
  /// In en, this message translates to:
  /// **'Add material'**
  String get addMaterialItem;

  /// Screen title for editing a material.
  ///
  /// In en, this message translates to:
  /// **'Edit material'**
  String get editMaterial;

  /// Manage > Materials when no material is active.
  ///
  /// In en, this message translates to:
  /// **'No active materials. Add one to log deliveries.'**
  String get materialsEmpty;

  /// Name field on the material form.
  ///
  /// In en, this message translates to:
  /// **'Material name'**
  String get materialNameLabel;

  /// Error when a material name matches another material's, ignoring case and spaces. Archived materials count.
  ///
  /// In en, this message translates to:
  /// **'There\'s already a material called {name}'**
  String materialNameTaken(String name);

  /// Heading of the unit chips on the material form. The selected chip is the default unit.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get unitsLabel;

  /// Help under the unit chips on the material form.
  ///
  /// In en, this message translates to:
  /// **'Tap a unit to make it the default.'**
  String get unitsHelp;

  /// Text field for a new unit chip on the material form, e.g. 'cu ft'.
  ///
  /// In en, this message translates to:
  /// **'Add a unit'**
  String get addUnitLabel;

  /// Error when a material is saved with no units.
  ///
  /// In en, this message translates to:
  /// **'Add at least one unit'**
  String get unitsRequired;

  /// Heading of the size or grade quick-pick chips on the material form, e.g. '20 mm', 'OPC 53'.
  ///
  /// In en, this message translates to:
  /// **'Size / grade chips'**
  String get sizesLabel;

  /// Text field for a new size / grade chip on the material form.
  ///
  /// In en, this message translates to:
  /// **'Add a size or grade'**
  String get addSizeLabel;

  /// Button that adds the typed unit or size chip on the material form.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addChip;

  /// Manage > Materials row subtitle: the material's default unit.
  ///
  /// In en, this message translates to:
  /// **'Default: {unit}'**
  String materialSummary(String unit);

  /// Manage > Materials row subtitle: default unit, then the size / grade chips joined by commas.
  ///
  /// In en, this message translates to:
  /// **'Default: {unit} · {sizes}'**
  String materialSummaryWithSizes(String unit, String sizes);

  /// Manage tab row and screen title for the trades list.
  ///
  /// In en, this message translates to:
  /// **'Trades'**
  String get manageTrades;

  /// Button and screen title for adding a trade.
  ///
  /// In en, this message translates to:
  /// **'Add trade'**
  String get addTrade;

  /// Screen title for editing a trade.
  ///
  /// In en, this message translates to:
  /// **'Edit trade'**
  String get editTrade;

  /// Manage > Trades when no trade is active.
  ///
  /// In en, this message translates to:
  /// **'No active trades. Add one to count labour.'**
  String get tradesEmpty;

  /// Name field on the trade form.
  ///
  /// In en, this message translates to:
  /// **'Trade name'**
  String get tradeNameLabel;

  /// Error when a trade name matches another trade's, ignoring case and spaces. Archived trades count.
  ///
  /// In en, this message translates to:
  /// **'There\'s already a trade called {name}'**
  String tradeNameTaken(String name);

  /// Manage tab row and screen title for the contractors list.
  ///
  /// In en, this message translates to:
  /// **'Contractors'**
  String get manageContractors;

  /// Button and screen title for adding a contractor.
  ///
  /// In en, this message translates to:
  /// **'Add contractor'**
  String get addContractor;

  /// Screen title for editing a contractor.
  ///
  /// In en, this message translates to:
  /// **'Edit contractor'**
  String get editContractor;

  /// Manage > Contractors when no contractor is active.
  ///
  /// In en, this message translates to:
  /// **'No active contractors. Add one to attach their bills.'**
  String get contractorsEmpty;

  /// Name field on the contractor form.
  ///
  /// In en, this message translates to:
  /// **'Contractor name'**
  String get contractorNameLabel;

  /// Error when a contractor name matches another contractor's, ignoring case and spaces. Archived contractors count.
  ///
  /// In en, this message translates to:
  /// **'There\'s already a contractor called {name}'**
  String contractorNameTaken(String name);

  /// Trade picker on the contractor form.
  ///
  /// In en, this message translates to:
  /// **'Trade (optional)'**
  String get tradeLabel;

  /// Trade picker choice for a contractor without a trade.
  ///
  /// In en, this message translates to:
  /// **'No trade'**
  String get noTrade;

  /// Manage tab row and screen title for the vendors (suppliers) list.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get manageVendors;

  /// Button and screen title for adding a vendor.
  ///
  /// In en, this message translates to:
  /// **'Add vendor'**
  String get addVendor;

  /// Screen title for editing a vendor.
  ///
  /// In en, this message translates to:
  /// **'Edit vendor'**
  String get editVendor;

  /// Manage > Vendors when no vendor is active.
  ///
  /// In en, this message translates to:
  /// **'No active vendors. Add one to pick as a supplier.'**
  String get vendorsEmpty;

  /// Name field on the vendor form.
  ///
  /// In en, this message translates to:
  /// **'Vendor name'**
  String get vendorNameLabel;

  /// Error when a vendor name matches another vendor's, ignoring case and spaces. Archived vendors count.
  ///
  /// In en, this message translates to:
  /// **'There\'s already a vendor called {name}'**
  String vendorNameTaken(String name);

  /// Manage > Contractors row subtitle when the contractor has both a trade and a phone.
  ///
  /// In en, this message translates to:
  /// **'{trade} · {phone}'**
  String contractorSummary(String trade, String phone);

  /// Phone number field on the contractor and vendor forms.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get phoneLabel;

  /// Confirm dialog title before deleting an unused pick-list item (site, material, trade, contractor, vendor).
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteItemTitle(String name);

  /// Confirm dialog body before deleting an unused pick-list item.
  ///
  /// In en, this message translates to:
  /// **'Nothing uses it yet. This can\'t be undone.'**
  String get deleteItemMessage;

  /// Dialog title when deleting a pick-list item that entries use.
  ///
  /// In en, this message translates to:
  /// **'{name} is in use'**
  String itemInUseTitle(String name);

  /// Dialog body offering archive instead of delete for a pick-list item.
  ///
  /// In en, this message translates to:
  /// **'{name} can\'t be deleted because entries use it. Archive it to hide it from pickers. Its entries stay in the Overview and reports.'**
  String itemInUseMessage(String name);

  /// Error when a site name matches another site's, ignoring case and spaces. Archived sites count.
  ///
  /// In en, this message translates to:
  /// **'There\'s already a site called {name}'**
  String siteNameTaken(String name);

  /// Current attachment in the full-screen viewer.
  ///
  /// In en, this message translates to:
  /// **'{position} of {count}'**
  String attachmentPosition(int position, int count);

  /// No description provided for @noAttachments.
  ///
  /// In en, this message translates to:
  /// **'No attachments available'**
  String get noAttachments;

  /// No description provided for @unreadableAttachment.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this attachment'**
  String get unreadableAttachment;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
