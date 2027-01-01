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
  String savedToDate(String date) {
    return 'Saved to $date';
  }

  @override
  String get savedToDateView => 'View';

  @override
  String todayLine(String date) {
    return 'Today · $date';
  }

  @override
  String get futureDateTitle => 'Log a future date?';

  @override
  String futureDateMessage(String date) {
    return '$date hasn\'t happened yet. Entries will be saved on that date.';
  }

  @override
  String get futureDateConfirm => 'Use this date';

  @override
  String get workNoteHint => 'What work was done?';

  @override
  String get mergeWorkHint =>
      'If a note already exists there, your text and photos will be added to it.';

  @override
  String get kindWorkDone => 'Work done';

  @override
  String invalidLabourCount(String trade) {
    return 'Enter a whole number of 0 or more for $trade.';
  }

  @override
  String labourCount(String trade, int count) {
    return '$trade $count';
  }

  @override
  String moveLabour(String trade) {
    return 'Move $trade';
  }

  @override
  String get labourCleared => 'Labour counts cleared.';

  @override
  String get undo => 'Undo';

  @override
  String get move => 'Move';

  @override
  String get mergeLabourHint =>
      'If this trade already has a count there, the counts will be added.';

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
  String get edit => 'Edit';

  @override
  String get viewType => 'Type';

  @override
  String get viewSize => 'Size / grade';

  @override
  String get viewRemarks => 'Remarks';

  @override
  String get viewNotes => 'Notes';

  @override
  String get viewRate => 'Rate';

  @override
  String get viewAmount => 'Amount';

  @override
  String get viewContractor => 'Contractor';

  @override
  String get viewTrade => 'Trade';

  @override
  String get editLabour => 'Edit labour';

  @override
  String get addWorkDone => 'Work done';

  @override
  String get editWorkDone => 'Edit work done';

  @override
  String get addQuotation => 'Quotation';

  @override
  String get billNumber => 'Bill number';

  @override
  String get clearBillDate => 'Clear bill date';

  @override
  String get billDate => 'Bill date';

  @override
  String get billAmount => 'Amount (₹)';

  @override
  String get billNotes => 'Notes';

  @override
  String get billContractor => 'Contractor (optional)';

  @override
  String get billAmountError =>
      'Enter an amount above zero with up to two decimal places.';

  @override
  String get labourQuotationType => 'Type A · Labour contractor';

  @override
  String get materialQuotationType => 'Type B · Materials';

  @override
  String get perUnit => 'Per unit';

  @override
  String get perDay => 'Per day';

  @override
  String get lumpSum => 'Lump sum';

  @override
  String get workDescription => 'Work description';

  @override
  String get pricingMethod => 'Pricing method';

  @override
  String get noContractorYet => 'No contractor yet';

  @override
  String get quotationItem => 'Category / material';

  @override
  String get quotationParty => 'Contractor / vendor';

  @override
  String workCategoryTaken(String name) {
    return 'A work category named $name already exists.';
  }

  @override
  String get workCategories => 'Work categories';

  @override
  String get addWorkCategory => 'Add work category';

  @override
  String get editWorkCategory => 'Edit work category';

  @override
  String get workCategory => 'Work category';

  @override
  String get workCategoriesEmpty =>
      'Add a work category for contractor quotations.';

  @override
  String get documentKind => 'Save shared files as';

  @override
  String get quotationType => 'Quotation type';

  @override
  String get changeQuotationType => 'Change quotation type?';

  @override
  String get typeChangeWarning =>
      'This clears the category, pricing, work or material details and contractor or vendor. Site, date, remarks and attachments will stay.';

  @override
  String get changeType => 'Change type';

  @override
  String get anotherContractor => 'Save + add another contractor';

  @override
  String get labourQuoteSaved => 'Quote saved. Add the next contractor.';

  @override
  String get rateNeedsContractor => 'Select a contractor to enter a price.';

  @override
  String get savePendingQuote => 'Save as pending';

  @override
  String get dayUnit => 'day';

  @override
  String get billShareFailed =>
      'Couldn’t open the document. Share images or PDFs and try again.';

  @override
  String get billNeedsSite =>
      'Your shared document is ready. Add a site to review it.';

  @override
  String billPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get addBill => 'Bill';

  @override
  String get scanPayment => 'Read GPay screenshot';

  @override
  String get replaceReceipt => 'Replace screenshot';

  @override
  String get oneReceipt => 'For a payment, share one screenshot at a time.';

  @override
  String get proofBackup => 'Backups include saved payment screenshots.';

  @override
  String get upiId => 'UPI transaction ID (optional)';

  @override
  String get readingReceipt => 'Reading on this phone…';

  @override
  String get receiptFailed =>
      'Couldn’t read the screenshot. Enter the details manually.';

  @override
  String get receiptReview =>
      'Check the amount and date. Some details were missing or unclear.';

  @override
  String get receiptFailedStatus =>
      'This payment may have failed or been reversed.';

  @override
  String get receiptPending => 'This payment may still be pending.';

  @override
  String get receiptIncoming => 'This looks like money received.';

  @override
  String get receiptUnknown => 'Couldn’t confirm the payment status.';

  @override
  String get confirmPayment => 'Count this as money paid?';

  @override
  String get paymentCounts => 'Saving adds this payment to the site total.';

  @override
  String get duplicatePayment => 'UPI transaction ID already used';

  @override
  String get saveAnyway => 'Save anyway';

  @override
  String get receiptConflict => 'Choose a value';

  @override
  String get receiptCurrent => 'Your entry';

  @override
  String get receiptSuggested => 'Screenshot';

  @override
  String get proofSaveError =>
      'Couldn’t save with the screenshot. Remove it to retry without proof, or try again.';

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
  String get manageMaterials => 'Materials';

  @override
  String get addMaterialItem => 'Add material';

  @override
  String get editMaterial => 'Edit material';

  @override
  String get materialsEmpty =>
      'No active materials. Add one to log deliveries.';

  @override
  String get materialNameLabel => 'Material name';

  @override
  String materialNameTaken(String name) {
    return 'There\'s already a material called $name';
  }

  @override
  String get unitsLabel => 'Units';

  @override
  String get unitsHelp => 'Tap a unit to make it the default.';

  @override
  String get makeDefaultUnit => 'Make this the default unit';

  @override
  String get addUnitLabel => 'Add a unit';

  @override
  String get unitsRequired => 'Add at least one unit';

  @override
  String get sizesLabel => 'Size / grade chips';

  @override
  String get addSizeLabel => 'Add a size or grade';

  @override
  String get addChip => 'Add';

  @override
  String materialSummary(String unit) {
    return 'Default: $unit';
  }

  @override
  String materialSummaryWithSizes(String unit, String sizes) {
    return 'Default: $unit · $sizes';
  }

  @override
  String get manageTrades => 'Trades';

  @override
  String get addTrade => 'Add trade';

  @override
  String get editTrade => 'Edit trade';

  @override
  String get tradesEmpty => 'No active trades. Add one to count labour.';

  @override
  String get tradeNameLabel => 'Trade name';

  @override
  String tradeNameTaken(String name) {
    return 'There\'s already a trade called $name';
  }

  @override
  String get manageContractors => 'Contractors';

  @override
  String get addContractor => 'Add contractor';

  @override
  String get editContractor => 'Edit contractor';

  @override
  String get contractorsEmpty =>
      'No active contractors. Add one to attach their bills.';

  @override
  String get contractorNameLabel => 'Contractor name';

  @override
  String contractorNameTaken(String name) {
    return 'There\'s already a contractor called $name';
  }

  @override
  String get tradeLabel => 'Trade (optional)';

  @override
  String get noTrade => 'No trade';

  @override
  String get manageVendors => 'Vendors';

  @override
  String get addVendor => 'Add vendor';

  @override
  String get editVendor => 'Edit vendor';

  @override
  String get vendorsEmpty =>
      'No active vendors. Add one to pick as a supplier.';

  @override
  String get vendorNameLabel => 'Vendor name';

  @override
  String vendorNameTaken(String name) {
    return 'There\'s already a vendor called $name';
  }

  @override
  String contractorSummary(String trade, String phone) {
    return '$trade · $phone';
  }

  @override
  String get phoneLabel => 'Phone (optional)';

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

  @override
  String get materialGridTitle => 'Pick a material';

  @override
  String get newMaterial => 'New material';

  @override
  String get materialTypeReceived => 'Received';

  @override
  String get materialTypeUsed => 'Used';

  @override
  String get materialTypeReturned => 'Returned';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get quantityError => 'Enter a quantity above 0';

  @override
  String get unitLabel => 'Unit';

  @override
  String get specLabel => 'Size / grade (optional)';

  @override
  String get supplierLabel => 'Supplier';

  @override
  String get supplierNone => 'None';

  @override
  String get remarksLabel => 'Remarks (optional)';

  @override
  String get remarksHint => 'Vehicle number, notes';

  @override
  String get photosLabel => 'Photos';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get photoCamera => 'Camera';

  @override
  String get photoGallery => 'Gallery';

  @override
  String get photoFiles => 'Files';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get cameraDenied =>
      'Camera access is off. Turn it on in the phone\'s Settings.';

  @override
  String get photosFailed =>
      'Entry saved, but the photos couldn\'t be added. Open the entry to add them again.';

  @override
  String get saveAndAddAnother => 'Save + add another';

  @override
  String materialSaved(String material) {
    return '$material saved';
  }

  @override
  String get editMaterialEntry => 'Edit material entry';

  @override
  String get dateLabel => 'Date';

  @override
  String get siteLabel => 'Site';

  @override
  String get materialLabel => 'Material';

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String get deleteFailed => 'Couldn\'t delete. Try again.';

  @override
  String materialRowTitle(String material, String quantity, String unit) {
    return '$material · $quantity $unit';
  }

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get dayTotal => 'Day total';

  @override
  String materialTotalLine(
    String material,
    String type,
    String quantity,
    String unit,
  ) {
    return '$material · $type · $quantity $unit';
  }

  @override
  String get vendorLabel => 'Vendor';

  @override
  String rateLabel(String unit) {
    return 'Rate per $unit (₹)';
  }

  @override
  String get rateNeedsVendor => 'Pick a vendor first';

  @override
  String get rateError => 'Enter a rate above 0, or tap Skip';

  @override
  String get rateRequired => 'Enter a rate above 0';

  @override
  String get vendorRequired => 'Pick a vendor';

  @override
  String get skipRate => 'Skip';

  @override
  String get gstIncluded => 'Rate includes GST';

  @override
  String get gstIncludedShort => 'incl. GST';

  @override
  String get saveAndAddAnotherVendor => 'Save + add another vendor';

  @override
  String get quotationSaved => 'Quote saved. Add the next vendor\'s.';

  @override
  String get editQuotation => 'Edit quotation';

  @override
  String get ratePending => 'Rate pending';

  @override
  String ratePerUnit(String rate, String unit) {
    return '$rate/$unit';
  }

  @override
  String get noVendorYet => 'No vendor yet';

  @override
  String get pendingTitle => 'Pending quotations';

  @override
  String get pendingEmpty => 'No pending quotations';

  @override
  String get pendingHint =>
      'Choose Skip when adding a quotation to fill in the rate here later.';

  @override
  String pendingBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending quotations',
      one: '1 pending quotation',
    );
    return '$_temp0';
  }

  @override
  String get archivedTag => 'Archived';

  @override
  String get fillRateTitle => 'Fill in rate';

  @override
  String get rateFilled => 'Rate saved';

  @override
  String pendingRowDate(String date, String details) {
    return '$date · $details';
  }

  @override
  String get payeeLabel => 'Paid to';

  @override
  String get payeeHint => 'Contractor, vendor or any name';

  @override
  String get payeeRequired => 'Enter who was paid';

  @override
  String get payeeAmbiguous =>
      'A contractor and a vendor share this name. Pick one from the list.';

  @override
  String get payeeContractor => 'Contractor';

  @override
  String get payeeVendor => 'Vendor';

  @override
  String get payeeEarlier => 'Used before';

  @override
  String get amountLabel => 'Amount (₹)';

  @override
  String get amountError => 'Enter an amount above 0';

  @override
  String get modeLabel => 'Mode';

  @override
  String get modeCash => 'Cash';

  @override
  String get modeUpi => 'UPI';

  @override
  String get modeCheque => 'Cheque';

  @override
  String get modeBank => 'Bank transfer';

  @override
  String get paymentNotesLabel => 'Notes (optional)';

  @override
  String get paymentNotesHint => 'Cheque or UTR number';

  @override
  String get editPayment => 'Edit payment';

  @override
  String paymentRowTitle(String payee, String amount) {
    return '$payee · $amount';
  }

  @override
  String get overviewTitle => 'Overview';

  @override
  String get rangeToday => 'Today';

  @override
  String get rangeThisWeek => 'This week';

  @override
  String get rangeThisMonth => 'This month';

  @override
  String get rangeCustom => 'Custom';

  @override
  String rangeCustomLabel(String start, String end) {
    return '$start – $end';
  }

  @override
  String get rangeFilterLabel => 'Date range';

  @override
  String get allSites => 'All sites';

  @override
  String get siteFilterLabel => 'Site';

  @override
  String get allKinds => 'All kinds';

  @override
  String get kindFilterLabel => 'Kind of entry';

  @override
  String get overviewTotals => 'Totals';

  @override
  String materialTotalName(String material, String type) {
    return '$material · $type';
  }

  @override
  String quantityWithUnit(String quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String workerDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days worker-days',
      one: '1 worker-day',
    );
    return '$_temp0';
  }

  @override
  String billCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '1 bill',
    );
    return '$_temp0';
  }

  @override
  String billsWithoutAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills have no amount',
      one: '1 bill has no amount',
    );
    return '$_temp0';
  }

  @override
  String get totalPaid => 'Total paid';

  @override
  String summaryMaterials(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count materials',
      one: '1 material',
    );
    return '$_temp0';
  }

  @override
  String summaryWorkerDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days worker-days',
      one: '1 worker-day',
    );
    return '$_temp0';
  }

  @override
  String summaryBilled(String amount) {
    return '$amount billed';
  }

  @override
  String summaryPaid(String amount) {
    return '$amount paid';
  }

  @override
  String get exportTitle => 'Export report';

  @override
  String get exportPdf => 'PDF';

  @override
  String get exportExcel => 'Excel';

  @override
  String get exportBills => 'Include bill images';

  @override
  String get exportWork => 'Include work photos';

  @override
  String get exportGenerate => 'Generate report';

  @override
  String get exportReady => 'Report ready';

  @override
  String get exportShare => 'Share';

  @override
  String get exportSave => 'Save to device';

  @override
  String get exportSaved => 'Report saved';

  @override
  String get exportFailed =>
      'Couldn’t generate the report. Check free space and try again.';

  @override
  String get exportShareFailed =>
      'Couldn’t share the report. Try saving it to your device.';

  @override
  String get exportLarge =>
      'Over 50 MB. Some apps may refuse this file. Try a shorter date range or save it to your device.';

  @override
  String exportMissing(int count) {
    return 'Missing attachments skipped: $count';
  }

  @override
  String get exportLow => 'Storage is low';

  @override
  String exportSpace(String needed, String free) {
    return 'This report may need $needed of free space. Only $free is available.';
  }

  @override
  String get exportContinue => 'Generate anyway';

  @override
  String get exportGenerated => 'Generated on';

  @override
  String get exportFiles => 'Attachments';

  @override
  String get exportWorkers => 'Worker-days';

  @override
  String get exportGst => 'GST';

  @override
  String get exportExcluded => 'Excluded';

  @override
  String get exportIncluded => 'Included';

  @override
  String get exportNoImages =>
      'Excel lists bill filenames without embedding images.';

  @override
  String get storageUsed => 'Storage used';

  @override
  String get lastBackup => 'Last backup';

  @override
  String get backupNever => 'Never';

  @override
  String get backup => 'Back up';

  @override
  String get restore => 'Restore';

  @override
  String get replaceAll => 'Replace all data';

  @override
  String get restoreWarning =>
      'Restore from this backup? This will permanently replace all sites, entries, photos and PDFs on this phone.';

  @override
  String get backupFailed =>
      'Couldn’t back up. Check free space and try again.';

  @override
  String get restoreFailed =>
      'Couldn’t restore. Check the TrackIt ZIP, app version and free space.';

  @override
  String get restoreDone => 'Backup restored';

  @override
  String get storageUnknown => 'Unavailable';

  @override
  String backupSpace(String needed, String free) {
    return 'The backup may need $needed of free space. Only $free is available.';
  }

  @override
  String get overviewEmpty => 'Nothing logged for these filters.';

  @override
  String get overviewHint =>
      'Try a wider date range or select all sites and entry types.';
}
