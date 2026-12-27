/// The full TrackIt schema, as in SPEC.md "Data model".
///
/// Bump [schemaVersion] on any change. Until the release APK a bump wipes the
/// database (see `openAppDatabase`); from release on, every change is a migration.
const schemaVersion = 2;

const schemaStatements = <String>[
  // Pick lists
  '''
CREATE TABLE sites (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  location TEXT,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL,
  created_at INTEGER NOT NULL
)''',
  '''
CREATE TABLE materials (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  default_unit TEXT NOT NULL,
  unit_options TEXT NOT NULL,
  spec_options TEXT NOT NULL,
  is_builtin INTEGER NOT NULL,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
)''',
  '''
CREATE TABLE trades (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  is_builtin INTEGER NOT NULL,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
)''',
  '''
CREATE TABLE contractors (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  trade_id TEXT REFERENCES trades(id),
  phone TEXT,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
)''',
  '''
CREATE TABLE vendors (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  phone TEXT,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
)''',
  // Entries: every one has site_id + log_date ('YYYY-MM-DD', local date)
  '''
CREATE TABLE material_logs (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  type TEXT NOT NULL,
  material_id TEXT NOT NULL REFERENCES materials(id),
  quantity REAL NOT NULL,
  unit TEXT NOT NULL,
  spec TEXT,
  vendor_id TEXT REFERENCES vendors(id),
  remarks TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)''',
  '''
CREATE TABLE labour_counts (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  trade_id TEXT NOT NULL REFERENCES trades(id),
  count INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (site_id, log_date, trade_id)
)''',
  '''
CREATE TABLE work_notes (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (site_id, log_date)
)''',
  '''
CREATE TABLE quotations (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  material_id TEXT NOT NULL REFERENCES materials(id),
  quantity REAL NOT NULL,
  unit TEXT NOT NULL,
  spec TEXT,
  vendor_id TEXT REFERENCES vendors(id),
  rate_paise INTEGER,
  gst_included INTEGER,
  rate_filled_at INTEGER,
  remarks TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)''',
  '''
CREATE TABLE contractor_bills (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  contractor_id TEXT REFERENCES contractors(id),
  trade_id TEXT REFERENCES trades(id),
  bill_no TEXT,
  bill_date TEXT,
  amount_paise INTEGER,
  notes TEXT,
  source TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)''',
  '''
CREATE TABLE payments (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  payee_type TEXT NOT NULL,
  contractor_id TEXT REFERENCES contractors(id),
  vendor_id TEXT REFERENCES vendors(id),
  payee_name TEXT,
  amount_paise INTEGER NOT NULL,
  mode TEXT NOT NULL,
  notes TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)''',
  // Photos and PDFs for material entries, work notes and bills
  '''
CREATE TABLE attachments (
  id TEXT PRIMARY KEY,
  owner_type TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  page_order INTEGER NOT NULL,
  file_path TEXT NOT NULL,
  file_type TEXT NOT NULL,
  size_bytes INTEGER NOT NULL,
  added_at INTEGER NOT NULL
)''',
  'CREATE INDEX idx_material_logs_site_date ON material_logs(site_id, log_date)',
  'CREATE INDEX idx_labour_site_date ON labour_counts(site_id, log_date)',
  'CREATE INDEX idx_quotations_site_date ON quotations(site_id, log_date)',
  'CREATE INDEX idx_quotations_pending ON quotations(rate_paise) WHERE rate_paise IS NULL',
  'CREATE INDEX idx_bills_site_date ON contractor_bills(site_id, log_date)',
  'CREATE INDEX idx_payments_site_date ON payments(site_id, log_date)',
  'CREATE INDEX idx_attachments_owner ON attachments(owner_type, owner_id)',
];
