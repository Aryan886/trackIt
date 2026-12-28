import 'package:shared_preferences/shared_preferences.dart';

import '../models/entry_enums.dart';

/// Last-used values the entry screens preselect, so a normal day needs no taps.
class LastUsed {
  LastUsed(this._prefs);

  final SharedPreferences _prefs;

  static const _siteKey = 'last_site_id';
  static const _backupKey = 'last_backup';

  DateTime? get lastBackup {
    final time = _prefs.getInt(_backupKey);
    return time == null ? null : DateTime.fromMillisecondsSinceEpoch(time);
  }

  Future<void> setLastBackup(DateTime date) async {
    if (!await _prefs.setInt(_backupKey, date.millisecondsSinceEpoch)) {
      throw StateError('Could not save last backup date');
    }
  }
  static const _materialTypeKey = 'last_material_type';
  static const _paymentModeKey = 'last_payment_mode';
  static const _gstIncludedKey = 'last_gst_included';

  String? get siteId => _prefs.getString(_siteKey);
  Future<void> setSiteId(String id) => _prefs.setString(_siteKey, id);

  MaterialLogType? get materialType =>
      MaterialLogType.values.asNameMap()[_prefs.getString(_materialTypeKey)];
  Future<void> setMaterialType(MaterialLogType type) =>
      _prefs.setString(_materialTypeKey, type.name);

  PaymentMode? get paymentMode =>
      PaymentMode.values.asNameMap()[_prefs.getString(_paymentModeKey)];
  Future<void> setPaymentMode(PaymentMode mode) => _prefs.setString(_paymentModeKey, mode.name);

  /// Whether the last quotation rate included GST; false the first time.
  bool get gstIncluded => _prefs.getBool(_gstIncludedKey) ?? false;
  Future<void> setGstIncluded(bool included) => _prefs.setBool(_gstIncludedKey, included);
}
