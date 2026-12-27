final _spaces = RegExp(r'\s+');

/// [name] as it should be stored: trimmed, inner runs of spaces made one.
String tidyName(String name) => name.trim().replaceAll(_spaces, ' ');

/// The key duplicate pick-list names are compared on: case and spacing ignored.
String nameKey(String name) => tidyName(name).toLowerCase();

/// Whether two pick-list names count as duplicates ("Shivaji Nagar" = "shivaji  nagar").
bool sameName(String a, String b) => nameKey(a) == nameKey(b);
