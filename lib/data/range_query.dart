import '../models/date_range.dart';

/// A WHERE clause and its arguments for rows of table alias [alias] dated
/// in [range], on [siteId] or every site when it is null.
(String, List<Object?>) rangeWhere(String alias, DateRange range, String? siteId) => (
  '$alias.log_date BETWEEN ? AND ?${siteId == null ? '' : ' AND $alias.site_id = ?'}',
  ['${range.start}', '${range.end}', ?siteId],
);
