final _spaces = RegExp(r'\s+');

/// [name] as it should be stored: trimmed, inner runs of spaces made one.
String tidyName(String name) => name.trim().replaceAll(_spaces, ' ');

/// The key duplicate pick-list names are compared on, ignoring case and
/// spacing: "Shivaji Nagar" and "shivaji  nagar" share one key.
String nameKey(String name) => tidyName(name).toLowerCase();

/// [chips] tidied, blanks dropped, and later duplicates (ignoring case and
/// spaces) removed.
List<String> tidyChips(Iterable<String> chips) {
  final seen = <String>{};
  return [
    for (final chip in chips.map(tidyName))
      if (chip.isNotEmpty && seen.add(nameKey(chip))) chip,
  ];
}

/// [text] trimmed, or null when nothing is left.
String? blankToNull(String? text) {
  final trimmed = text?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}
