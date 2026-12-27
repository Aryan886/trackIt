import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/entry_enums.dart';

/// The word for a material entry type.
String materialTypeLabel(AppLocalizations l10n, MaterialLogType type) => switch (type) {
      MaterialLogType.received => l10n.materialTypeReceived,
      MaterialLogType.used => l10n.materialTypeUsed,
      MaterialLogType.returned => l10n.materialTypeReturned,
    };

/// The icon beside a type's word: into the site, consumed, back out.
IconData materialTypeIcon(MaterialLogType type) => switch (type) {
      MaterialLogType.received => Icons.south_west,
      MaterialLogType.used => Icons.remove,
      MaterialLogType.returned => Icons.north_east,
    };
