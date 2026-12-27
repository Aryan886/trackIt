final _spaces = RegExp(r'\s+');

/// [name] as it should be stored: trimmed, inner runs of spaces made one.
String tidyName(String name) => name.trim().replaceAll(_spaces, ' ');

/// The key duplicate pick-list names are compared on, ignoring case and
/// spacing: "Shivaji Nagar" and "shivaji  nagar" share one key.
String nameKey(String name) => tidyName(name).toLowerCase();
