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

  /// Snackbar after saving an entry onto a day other than today, which the Log page does not show.
  ///
  /// In en, this message translates to:
  /// **'Saved to {date}'**
  String savedToDate(String date);

  /// Snackbar action that opens Overview on the day an entry was saved to.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get savedToDateView;

  /// Plain line at the top of the Log page saying which day it shows.
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String todayLine(String date);

  /// Dialog title when the engineer picks a date after today.
  ///
  /// In en, this message translates to:
  /// **'Log a future date?'**
  String get futureDateTitle;

  /// Dialog body for the future-date confirm.
  ///
  /// In en, this message translates to:
  /// **'{date} hasn\'t happened yet. Entries will be saved on that date.'**
  String futureDateMessage(String date);

  /// Confirms picking a future date.
  ///
  /// In en, this message translates to:
  /// **'Use this date'**
  String get futureDateConfirm;

  /// Prompt in the daily work note.
  ///
  /// In en, this message translates to:
  /// **'What work was done?'**
  String get workNoteHint;

  /// Explains moving a work note.
  ///
  /// In en, this message translates to:
  /// **'If a note already exists there, your text and photos will be added to it.'**
  String get mergeWorkHint;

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

  /// Snackbar action that brings a deleted entry back.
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

  /// Button on an entry's view sheet that opens it for editing.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Label on a material entry's view sheet: received, used or returned.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get viewType;

  /// Label on an entry's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Size / grade'**
  String get viewSize;

  /// Label on an entry's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Remarks'**
  String get viewRemarks;

  /// Label on an entry's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get viewNotes;

  /// Label on a quotation's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get viewRate;

  /// Label on an entry's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get viewAmount;

  /// Label on a bill's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Contractor'**
  String get viewContractor;

  /// Label on a bill's view sheet.
  ///
  /// In en, this message translates to:
  /// **'Trade'**
  String get viewTrade;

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

  /// No description provided for @billNumber.
  ///
  /// In en, this message translates to:
  /// **'Bill number'**
  String get billNumber;

  /// No description provided for @clearBillDate.
  ///
  /// In en, this message translates to:
  /// **'Clear bill date'**
  String get clearBillDate;

  /// No description provided for @billDate.
  ///
  /// In en, this message translates to:
  /// **'Bill date'**
  String get billDate;

  /// No description provided for @billAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get billAmount;

  /// No description provided for @billNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get billNotes;

  /// No description provided for @billContractor.
  ///
  /// In en, this message translates to:
  /// **'Contractor (optional)'**
  String get billContractor;

  /// No description provided for @billAmountError.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero with up to two decimal places.'**
  String get billAmountError;

  /// No description provided for @labourQuotationType.
  ///
  /// In en, this message translates to:
  /// **'Type A · Labour contractor'**
  String get labourQuotationType;

  /// No description provided for @materialQuotationType.
  ///
  /// In en, this message translates to:
  /// **'Type B · Materials'**
  String get materialQuotationType;

  /// No description provided for @perUnit.
  ///
  /// In en, this message translates to:
  /// **'Per unit'**
  String get perUnit;

  /// No description provided for @perDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get perDay;

  /// No description provided for @lumpSum.
  ///
  /// In en, this message translates to:
  /// **'Lump sum'**
  String get lumpSum;

  /// No description provided for @workDescription.
  ///
  /// In en, this message translates to:
  /// **'Work description'**
  String get workDescription;

  /// No description provided for @pricingMethod.
  ///
  /// In en, this message translates to:
  /// **'Pricing method'**
  String get pricingMethod;

  /// No description provided for @noContractorYet.
  ///
  /// In en, this message translates to:
  /// **'No contractor yet'**
  String get noContractorYet;

  /// No description provided for @quotationItem.
  ///
  /// In en, this message translates to:
  /// **'Category / material'**
  String get quotationItem;

  /// No description provided for @quotationParty.
  ///
  /// In en, this message translates to:
  /// **'Contractor / vendor'**
  String get quotationParty;

  /// No description provided for @workCategoryTaken.
  ///
  /// In en, this message translates to:
  /// **'A work category named {name} already exists.'**
  String workCategoryTaken(String name);

  /// No description provided for @workCategories.
  ///
  /// In en, this message translates to:
  /// **'Work categories'**
  String get workCategories;

  /// No description provided for @addWorkCategory.
  ///
  /// In en, this message translates to:
  /// **'Add work category'**
  String get addWorkCategory;

  /// No description provided for @editWorkCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit work category'**
  String get editWorkCategory;

  /// No description provided for @workCategory.
  ///
  /// In en, this message translates to:
  /// **'Work category'**
  String get workCategory;

  /// No description provided for @workCategoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add a work category for contractor quotations.'**
  String get workCategoriesEmpty;

  /// No description provided for @documentKind.
  ///
  /// In en, this message translates to:
  /// **'Save shared files as'**
  String get documentKind;

  /// No description provided for @quotationType.
  ///
  /// In en, this message translates to:
  /// **'Quotation type'**
  String get quotationType;

  /// No description provided for @changeQuotationType.
  ///
  /// In en, this message translates to:
  /// **'Change quotation type?'**
  String get changeQuotationType;

  /// No description provided for @typeChangeWarning.
  ///
  /// In en, this message translates to:
  /// **'This clears the category, pricing, work or material details and contractor or vendor. Site, date, remarks and attachments will stay.'**
  String get typeChangeWarning;

  /// No description provided for @changeType.
  ///
  /// In en, this message translates to:
  /// **'Change type'**
  String get changeType;

  /// No description provided for @anotherContractor.
  ///
  /// In en, this message translates to:
  /// **'Save + add another contractor'**
  String get anotherContractor;

  /// No description provided for @labourQuoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Quote saved. Add the next contractor.'**
  String get labourQuoteSaved;

  /// No description provided for @rateNeedsContractor.
  ///
  /// In en, this message translates to:
  /// **'Select a contractor to enter a price.'**
  String get rateNeedsContractor;

  /// No description provided for @savePendingQuote.
  ///
  /// In en, this message translates to:
  /// **'Save as pending'**
  String get savePendingQuote;

  /// No description provided for @dayUnit.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get dayUnit;

  /// No description provided for @billShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the document. Share images or PDFs and try again.'**
  String get billShareFailed;

  /// No description provided for @billNeedsSite.
  ///
  /// In en, this message translates to:
  /// **'Your shared document is ready. Add a site to review it.'**
  String get billNeedsSite;

  /// Number of files on a bill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String billPages(int count);

  /// Add grid button: new contractor bill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get addBill;

  /// No description provided for @scanPayment.
  ///
  /// In en, this message translates to:
  /// **'Read GPay screenshot'**
  String get scanPayment;

  /// No description provided for @replaceReceipt.
  ///
  /// In en, this message translates to:
  /// **'Replace screenshot'**
  String get replaceReceipt;

  /// No description provided for @oneReceipt.
  ///
  /// In en, this message translates to:
  /// **'For a payment, share one screenshot at a time.'**
  String get oneReceipt;

  /// No description provided for @proofBackup.
  ///
  /// In en, this message translates to:
  /// **'Backups include saved payment screenshots.'**
  String get proofBackup;

  /// No description provided for @upiId.
  ///
  /// In en, this message translates to:
  /// **'UPI transaction ID (optional)'**
  String get upiId;

  /// No description provided for @readingReceipt.
  ///
  /// In en, this message translates to:
  /// **'Reading on this phone…'**
  String get readingReceipt;

  /// No description provided for @receiptFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the screenshot. Enter the details manually.'**
  String get receiptFailed;

  /// No description provided for @receiptReview.
  ///
  /// In en, this message translates to:
  /// **'Check the amount and date. Some details were missing or unclear.'**
  String get receiptReview;

  /// No description provided for @receiptFailedStatus.
  ///
  /// In en, this message translates to:
  /// **'This payment may have failed or been reversed.'**
  String get receiptFailedStatus;

  /// No description provided for @receiptPending.
  ///
  /// In en, this message translates to:
  /// **'This payment may still be pending.'**
  String get receiptPending;

  /// No description provided for @receiptIncoming.
  ///
  /// In en, this message translates to:
  /// **'This looks like money received.'**
  String get receiptIncoming;

  /// No description provided for @receiptUnknown.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t confirm the payment status.'**
  String get receiptUnknown;

  /// No description provided for @confirmPayment.
  ///
  /// In en, this message translates to:
  /// **'Count this as money paid?'**
  String get confirmPayment;

  /// No description provided for @paymentCounts.
  ///
  /// In en, this message translates to:
  /// **'Saving adds this payment to the site total.'**
  String get paymentCounts;

  /// No description provided for @duplicatePayment.
  ///
  /// In en, this message translates to:
  /// **'UPI transaction ID already used'**
  String get duplicatePayment;

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get saveAnyway;

  /// No description provided for @receiptConflict.
  ///
  /// In en, this message translates to:
  /// **'Choose a value'**
  String get receiptConflict;

  /// No description provided for @receiptCurrent.
  ///
  /// In en, this message translates to:
  /// **'Your entry'**
  String get receiptCurrent;

  /// No description provided for @receiptSuggested.
  ///
  /// In en, this message translates to:
  /// **'Screenshot'**
  String get receiptSuggested;

  /// No description provided for @proofSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save with the screenshot. Remove it to retry without proof, or try again.'**
  String get proofSaveError;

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

  /// No description provided for @makeDefaultUnit.
  ///
  /// In en, this message translates to:
  /// **'Make this the default unit'**
  String get makeDefaultUnit;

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

  /// Title of the screen with a big button per material, opened from the add grid.
  ///
  /// In en, this message translates to:
  /// **'Pick a material'**
  String get materialGridTitle;

  /// Last button on the material grid: adds a material to the list, then logs it.
  ///
  /// In en, this message translates to:
  /// **'New material'**
  String get newMaterial;

  /// Material entry type: delivered to site.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get materialTypeReceived;

  /// Material entry type: consumed on site.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get materialTypeUsed;

  /// Material entry type: sent back to the supplier.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get materialTypeReturned;

  /// Label of a material entry's quantity field.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// Shown under the quantity field when it is blank, zero, negative or not a number.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity above 0'**
  String get quantityError;

  /// Label above a material entry's unit chips.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// Label of a material entry's size, grade or item name field.
  ///
  /// In en, this message translates to:
  /// **'Size / grade (optional)'**
  String get specLabel;

  /// Label above the supplier chips on a received or returned entry.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplierLabel;

  /// Supplier chip meaning no supplier is recorded.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get supplierNone;

  /// Label of a material entry's remarks field.
  ///
  /// In en, this message translates to:
  /// **'Remarks (optional)'**
  String get remarksLabel;

  /// Hint inside the remarks field.
  ///
  /// In en, this message translates to:
  /// **'Vehicle number, notes'**
  String get remarksHint;

  /// Label above a material entry's photo strip.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photosLabel;

  /// Button that opens the camera / gallery / files choice.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// Photo source: take a photo now.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get photoCamera;

  /// Photo source: pick from the phone's photos.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get photoGallery;

  /// Photo source: pick an image or PDF file.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get photoFiles;

  /// Tooltip on the button that drops a picked photo before saving.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// Snackbar when the camera permission was refused.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Turn it on in the phone\'s Settings.'**
  String get cameraDenied;

  /// Snackbar when the entry saved but attaching its photos failed.
  ///
  /// In en, this message translates to:
  /// **'Entry saved, but the photos couldn\'t be added. Open the entry to add them again.'**
  String get photosFailed;

  /// Saves the entry and goes back to the material grid for the next one.
  ///
  /// In en, this message translates to:
  /// **'Save + add another'**
  String get saveAndAddAnother;

  /// Snackbar after Save + add another.
  ///
  /// In en, this message translates to:
  /// **'{material} saved'**
  String materialSaved(String material);

  /// Title of the screen that edits a saved material entry.
  ///
  /// In en, this message translates to:
  /// **'Edit material entry'**
  String get editMaterialEntry;

  /// Label of the date field on an entry's edit screen.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// Label of the site field on an entry's edit screen.
  ///
  /// In en, this message translates to:
  /// **'Site'**
  String get siteLabel;

  /// Label of the material field on an entry's edit screen.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get materialLabel;

  /// Snackbar after deleting an entry; offers Undo.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get entryDeleted;

  /// Snackbar when deleting an entry failed; the entry is shown again.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete. Try again.'**
  String get deleteFailed;

  /// Day page row title for a material entry.
  ///
  /// In en, this message translates to:
  /// **'{material} · {quantity} {unit}'**
  String materialRowTitle(String material, String quantity, String unit);

  /// Screen-reader label for the photo count on an entry row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String photoCount(int count);

  /// Label above the day's material totals on the day page.
  ///
  /// In en, this message translates to:
  /// **'Day total'**
  String get dayTotal;

  /// One line of the day's material totals.
  ///
  /// In en, this message translates to:
  /// **'{material} · {type} · {quantity} {unit}'**
  String materialTotalLine(
    String material,
    String type,
    String quantity,
    String unit,
  );

  /// Label above a quotation's vendor chips.
  ///
  /// In en, this message translates to:
  /// **'Vendor'**
  String get vendorLabel;

  /// Label of a quotation's rate field.
  ///
  /// In en, this message translates to:
  /// **'Rate per {unit} (₹)'**
  String rateLabel(String unit);

  /// Helper under the disabled rate field until a vendor is picked.
  ///
  /// In en, this message translates to:
  /// **'Pick a vendor first'**
  String get rateNeedsVendor;

  /// Shown under the rate field when Save is tapped without a valid rate on the add sheet.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate above 0, or tap Skip'**
  String get rateError;

  /// Shown under the rate field when a rate is required (Pending fill-in sheet).
  ///
  /// In en, this message translates to:
  /// **'Enter a rate above 0'**
  String get rateRequired;

  /// Shown when a rate is saved without a vendor on the Pending fill-in sheet.
  ///
  /// In en, this message translates to:
  /// **'Pick a vendor'**
  String get vendorRequired;

  /// Large button beside the rate: saves the quotation without a rate, as pending.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipRate;

  /// Switch on a quotation: the rate already includes GST.
  ///
  /// In en, this message translates to:
  /// **'Rate includes GST'**
  String get gstIncluded;

  /// Shown on a quotation row when its rate includes GST.
  ///
  /// In en, this message translates to:
  /// **'incl. GST'**
  String get gstIncludedShort;

  /// Saves the quotation and reopens the sheet for the same need, for the next vendor's quote.
  ///
  /// In en, this message translates to:
  /// **'Save + add another vendor'**
  String get saveAndAddAnotherVendor;

  /// Snackbar after Save + add another vendor.
  ///
  /// In en, this message translates to:
  /// **'Quote saved. Add the next vendor\'s.'**
  String get quotationSaved;

  /// Title of the screen that edits a saved quotation.
  ///
  /// In en, this message translates to:
  /// **'Edit quotation'**
  String get editQuotation;

  /// Tag on a quotation that has no rate yet.
  ///
  /// In en, this message translates to:
  /// **'Rate pending'**
  String get ratePending;

  /// A quotation's rate per unit on its row.
  ///
  /// In en, this message translates to:
  /// **'{rate}/{unit}'**
  String ratePerUnit(String rate, String unit);

  /// Shown on a pending quotation that has no vendor.
  ///
  /// In en, this message translates to:
  /// **'No vendor yet'**
  String get noVendorYet;

  /// Title of the Pending tab.
  ///
  /// In en, this message translates to:
  /// **'Pending quotations'**
  String get pendingTitle;

  /// Empty state of the Pending tab.
  ///
  /// In en, this message translates to:
  /// **'No pending quotations'**
  String get pendingEmpty;

  /// No description provided for @pendingHint.
  ///
  /// In en, this message translates to:
  /// **'Choose Skip when adding a quotation to fill in the rate here later.'**
  String get pendingHint;

  /// Screen-reader label for the Pending tab's badge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pending quotation} other{{count} pending quotations}}'**
  String pendingBadge(int count);

  /// Tag beside an archived site's name on the Pending tab.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedTag;

  /// Title of the Pending tab's sheet that adds a quotation's rate.
  ///
  /// In en, this message translates to:
  /// **'Fill in rate'**
  String get fillRateTitle;

  /// Snackbar after a pending quotation's rate is filled.
  ///
  /// In en, this message translates to:
  /// **'Rate saved'**
  String get rateFilled;

  /// Second line of a pending quotation row: its log date, then vendor and size.
  ///
  /// In en, this message translates to:
  /// **'{date} · {details}'**
  String pendingRowDate(String date, String details);

  /// Label of a payment's payee field.
  ///
  /// In en, this message translates to:
  /// **'Paid to'**
  String get payeeLabel;

  /// Hint inside the payee field: it searches contractors and vendors and takes a typed name.
  ///
  /// In en, this message translates to:
  /// **'Contractor, vendor or any name'**
  String get payeeHint;

  /// Shown under the payee field when it is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter who was paid'**
  String get payeeRequired;

  /// Shown under the payee field when the typed name matches both a contractor and a vendor.
  ///
  /// In en, this message translates to:
  /// **'A contractor and a vendor share this name. Pick one from the list.'**
  String get payeeAmbiguous;

  /// Marks a payee suggestion or payment row as a contractor.
  ///
  /// In en, this message translates to:
  /// **'Contractor'**
  String get payeeContractor;

  /// Marks a payee suggestion or payment row as a vendor.
  ///
  /// In en, this message translates to:
  /// **'Vendor'**
  String get payeeVendor;

  /// Marks a payee suggestion that is a name typed on an earlier payment.
  ///
  /// In en, this message translates to:
  /// **'Used before'**
  String get payeeEarlier;

  /// Label of a payment's amount field.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get amountLabel;

  /// Shown under the amount field when it is blank, zero or not a number.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above 0'**
  String get amountError;

  /// Label above a payment's mode chips.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get modeLabel;

  /// Payment mode chip.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get modeCash;

  /// Payment mode chip.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get modeUpi;

  /// Payment mode chip.
  ///
  /// In en, this message translates to:
  /// **'Cheque'**
  String get modeCheque;

  /// Payment mode chip.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get modeBank;

  /// Label of a payment's notes field.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get paymentNotesLabel;

  /// Hint inside a payment's notes field.
  ///
  /// In en, this message translates to:
  /// **'Cheque or UTR number'**
  String get paymentNotesHint;

  /// Title of the screen that edits a saved payment.
  ///
  /// In en, this message translates to:
  /// **'Edit payment'**
  String get editPayment;

  /// Day page row title for a payment.
  ///
  /// In en, this message translates to:
  /// **'{payee} · {amount}'**
  String paymentRowTitle(String payee, String amount);

  /// App bar title of the Overview tab.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewTitle;

  /// Overview date range: today only.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rangeToday;

  /// Overview date range: Monday to Sunday of this week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get rangeThisWeek;

  /// Overview date range: the whole calendar month.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get rangeThisMonth;

  /// Overview date range option that opens a start and end date picker.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get rangeCustom;

  /// Overview range button when a custom range is picked.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String rangeCustomLabel(String start, String end);

  /// Title of the Overview's date range picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get rangeFilterLabel;

  /// Overview site filter option showing every site.
  ///
  /// In en, this message translates to:
  /// **'All sites'**
  String get allSites;

  /// Title of the Overview's site picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Site'**
  String get siteFilterLabel;

  /// Overview kind filter option showing every kind of entry.
  ///
  /// In en, this message translates to:
  /// **'All kinds'**
  String get allKinds;

  /// Title of the Overview's kind picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Kind of entry'**
  String get kindFilterLabel;

  /// Header of the Overview's collapsible totals card.
  ///
  /// In en, this message translates to:
  /// **'Totals'**
  String get overviewTotals;

  /// Left column of one Overview material total: the material and its type.
  ///
  /// In en, this message translates to:
  /// **'{material} · {type}'**
  String materialTotalName(String material, String type);

  /// Right column of one Overview material total.
  ///
  /// In en, this message translates to:
  /// **'{quantity} {unit}'**
  String quantityWithUnit(String quantity, String unit);

  /// Right column of one trade's Overview total.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 worker-day} other{{days} worker-days}}'**
  String workerDays(int days);

  /// Left column of the Overview bill total; the sum sits on the right.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill} other{{count} bills}}'**
  String billCount(int count);

  /// Warns that the bill sum leaves out bills with no amount entered.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill has no amount} other{{count} bills have no amount}}'**
  String billsWithoutAmount(int count);

  /// Left column of the Overview's line summing every payment.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get totalPaid;

  /// Collapsed Overview totals: how many different materials moved in the range.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 material} other{{count} materials}}'**
  String summaryMaterials(int count);

  /// Collapsed Overview totals: all worker-days in the range.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 worker-day} other{{days} worker-days}}'**
  String summaryWorkerDays(int days);

  /// Collapsed Overview totals: sum of bill amounts.
  ///
  /// In en, this message translates to:
  /// **'{amount} billed'**
  String summaryBilled(String amount);

  /// Collapsed Overview totals: sum of payments.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid'**
  String summaryPaid(String amount);

  /// Export report: Export report
  ///
  /// In en, this message translates to:
  /// **'Export report'**
  String get exportTitle;

  /// Export report: PDF
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get exportPdf;

  /// Export report: Excel
  ///
  /// In en, this message translates to:
  /// **'Excel'**
  String get exportExcel;

  /// Export report: Include bill images
  ///
  /// In en, this message translates to:
  /// **'Include bill images'**
  String get exportBills;

  /// Export report: Include work photos
  ///
  /// In en, this message translates to:
  /// **'Include work photos'**
  String get exportWork;

  /// Export report: Generate report
  ///
  /// In en, this message translates to:
  /// **'Generate report'**
  String get exportGenerate;

  /// Export report: Report ready
  ///
  /// In en, this message translates to:
  /// **'Report ready'**
  String get exportReady;

  /// Export report: Share
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get exportShare;

  /// Export report: Save to device
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get exportSave;

  /// Export report: Report saved
  ///
  /// In en, this message translates to:
  /// **'Report saved'**
  String get exportSaved;

  /// Export report: Couldn’t generate the report. Check free space and try again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t generate the report. Check free space and try again.'**
  String get exportFailed;

  /// Export report: Couldn’t share the report. Try saving it to your device.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t share the report. Try saving it to your device.'**
  String get exportShareFailed;

  /// Export report: Over 50 MB. Some apps may refuse this file. Try a shorter date range or save it to your device.
  ///
  /// In en, this message translates to:
  /// **'Over 50 MB. Some apps may refuse this file. Try a shorter date range or save it to your device.'**
  String get exportLarge;

  /// Export report: Missing attachments skipped: {count}
  ///
  /// In en, this message translates to:
  /// **'Missing attachments skipped: {count}'**
  String exportMissing(int count);

  /// Export report: Storage is low
  ///
  /// In en, this message translates to:
  /// **'Storage is low'**
  String get exportLow;

  /// Export report: This report may need {needed} of free space. Only {free} is available.
  ///
  /// In en, this message translates to:
  /// **'This report may need {needed} of free space. Only {free} is available.'**
  String exportSpace(String needed, String free);

  /// Export report: Generate anyway
  ///
  /// In en, this message translates to:
  /// **'Generate anyway'**
  String get exportContinue;

  /// Export report: Generated on
  ///
  /// In en, this message translates to:
  /// **'Generated on'**
  String get exportGenerated;

  /// Export report: Attachments
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get exportFiles;

  /// Export report: Worker-days
  ///
  /// In en, this message translates to:
  /// **'Worker-days'**
  String get exportWorkers;

  /// Export report: GST
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get exportGst;

  /// Export report: Excluded
  ///
  /// In en, this message translates to:
  /// **'Excluded'**
  String get exportExcluded;

  /// Export report: Included
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get exportIncluded;

  /// Export report: Excel lists bill filenames without embedding images.
  ///
  /// In en, this message translates to:
  /// **'Excel lists bill filenames without embedding images.'**
  String get exportNoImages;

  /// Manage backup and restore: storageUsed
  ///
  /// In en, this message translates to:
  /// **'Storage used'**
  String get storageUsed;

  /// Manage backup and restore: lastBackup
  ///
  /// In en, this message translates to:
  /// **'Last backup'**
  String get lastBackup;

  /// Manage backup and restore: backupNever
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get backupNever;

  /// Manage backup and restore: backup
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get backup;

  /// Manage backup and restore: restore
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// Manage backup and restore: replaceAll
  ///
  /// In en, this message translates to:
  /// **'Replace all data'**
  String get replaceAll;

  /// Manage backup and restore: restoreWarning
  ///
  /// In en, this message translates to:
  /// **'Restore from this backup? This will permanently replace all sites, entries, photos and PDFs on this phone.'**
  String get restoreWarning;

  /// Manage backup and restore: backupFailed
  ///
  /// In en, this message translates to:
  /// **'Couldn’t back up. Check free space and try again.'**
  String get backupFailed;

  /// Manage backup and restore: restoreFailed
  ///
  /// In en, this message translates to:
  /// **'Couldn’t restore. Check the TrackIt ZIP, app version and free space.'**
  String get restoreFailed;

  /// Manage backup and restore: restoreDone
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get restoreDone;

  /// Manage backup and restore: storageUnknown
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get storageUnknown;

  /// Manage backup and restore: backupSpace
  ///
  /// In en, this message translates to:
  /// **'The backup may need {needed} of free space. Only {free} is available.'**
  String backupSpace(String needed, String free);

  /// Overview message when no entry matches the filters.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged for these filters.'**
  String get overviewEmpty;

  /// No description provided for @overviewHint.
  ///
  /// In en, this message translates to:
  /// **'Try a wider date range or select all sites and entry types.'**
  String get overviewHint;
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
