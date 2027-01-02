/// The full TrackIt schema, as in SPEC.md "Data model".
///
/// Each version bump requires a matching migration in database.dart.
const schemaVersion = 4;

const createWorkCategories = '''
CREATE TABLE work_categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  is_builtin INTEGER NOT NULL,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
)''';

const legacyQuotations = '''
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
)''';

const createQuotations = '''
CREATE TABLE quotations (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  material_id TEXT REFERENCES materials(id),
  quantity REAL,
  unit TEXT,
  spec TEXT,
  vendor_id TEXT REFERENCES vendors(id),
  rate_paise INTEGER,
  gst_included INTEGER,
  rate_filled_at INTEGER,
  remarks TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  work_category_id TEXT REFERENCES work_categories(id),
  contractor_id TEXT REFERENCES contractors(id),
  description TEXT,
  pricing_method TEXT DEFAULT 'unit' CHECK (pricing_method IN ('unit', 'day', 'lumpSum')),
  CHECK ((material_id IS NULL) != (work_category_id IS NULL)),
  CHECK (material_id IS NULL OR contractor_id IS NULL),
  CHECK (work_category_id IS NULL OR vendor_id IS NULL),
  CHECK (rate_paise IS NULL OR (
    pricing_method IS NOT NULL AND
    (work_category_id IS NULL OR (
      contractor_id IS NOT NULL AND rate_paise > 0 AND
      (pricing_method = 'lumpSum' OR quantity > 0)
    )) AND
    (pricing_method = 'lumpSum' OR (quantity IS NOT NULL AND unit IS NOT NULL))
  ))
)''';

const quotationIndexes = [
  'CREATE INDEX idx_quotations_site_date ON quotations(site_id, log_date)',
  'CREATE INDEX idx_quotations_pending ON quotations(rate_paise) WHERE rate_paise IS NULL',
];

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
  createWorkCategories,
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
  createQuotations,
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
  legacyPayments,
  addPaymentId,
  paymentIdIndex,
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
  ...quotationIndexes,
  'CREATE INDEX idx_bills_site_date ON contractor_bills(site_id, log_date)',
  'CREATE INDEX idx_payments_site_date ON payments(site_id, log_date)',
  'CREATE INDEX idx_attachments_owner ON attachments(owner_type, owner_id)',
];

const legacyPayments = '''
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
)''';
const addPaymentId = 'ALTER TABLE payments ADD COLUMN upi_transaction_id TEXT';
const paymentIdIndex = 'CREATE INDEX idx_payments_upi ON payments(upi_transaction_id) WHERE upi_transaction_id IS NOT NULL';
