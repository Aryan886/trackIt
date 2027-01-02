# TrackIt: spec v1

As of 2026-12-28. Source doc: https://claude.ai/artifact/4uHGwsgtABPXQZmNqgiWDi
Original brief: `site_engineer_log_app_prd_starting_prompt.md` (site engineer daily logging app).

## Summary

TrackIt is an Android app that replaces a site engineer's paper diary. Every entry hangs off a **date + site** pair and is one of seven kinds: material (received / used / returned), labour count, work done note, quotation, contractor bill or payment.

Decided:

- **Separate app**, not a BillBox revamp. BillBox sorts by financial-year month for the CA; TrackIt sorts by date and site, and most of it is typed data entry.
- **Flutter, Android only**, reusing BillBox's capture, share-in, compression, storage and PDF code.
- **Offline and on-device only** for v1: one user, one phone, no login, no cloud sync.
- **Indian defaults**: rupees, Indian number grouping (1,25,000), site units such as brass and bags.
- **English UI, i18n-ready**: every string lives in ARB files from the first commit, so a language can be added later without touching screens.

## Users

- **Builder:** me. I build and ship the app; I am not the daily user.
- **v1 user:** one site engineer I know. Today they keep a **paper diary** on site; photos of challans and bills sit loose in the gallery and WhatsApp.
- **What the record is for:** mainly the engineer's own record, and a report for the **owner / builder when required**.
- **The pains it must fix (all four):**
  1. Adding up material over a period, or finding a past entry, is slow.
  2. Writing a summary for the owner takes too long.
  3. Challan and bill photos are not tied to the entry they belong to.
  4. Pending quotations get lost.
- **The bar:** logging an entry must be about as fast as writing a line in the diary.
- **Their phone:** older Android (9 to 11) with little free storage. Photo size, export memory and free space matter.
- **Later:** a Play Store release for other users, not yet decided who. v1 must not paint itself into a corner: uuid ids (sync-friendly), money in paise, pick lists referenced by id, strings in ARB files. Currency, units and number format stay hardcoded to India until that decision is made.

## Assumptions to test with the engineer

TrackIt 0.2.0 is the engineer's first trial. The owner chose to keep the defaults below for this build. No earlier trial feedback is available. Keep the paper diary alongside the app until the engineer has checked the entries and tried a backup and restore.

| Question | Assumption | Engineer feedback |
| --- | --- | --- |
| Units for dust and aggregates | Brass by default; cu ft, tonne and trip as chips. | Pending |
| Supplier and challan photo on material entries | Both optional. | Pending |
| Several vendors quoting the same need | Yes: one quotation row per vendor. | Pending |
| GST and transport on rates | An "incl. GST" switch; transport goes in remarks. | Pending |
| What happens after quotes come in | Nothing in the app: quotes are recorded and compared on the Overview; the choice is made outside. | Pending |
| Contractor bill paid / unpaid status | Not tracked. Payments are logged as separate entries, not linked to bills. | Pending |
| Labour | A whole-number count per trade per day. No names, no wages, no half days. | Pending |
| Default trades | Mason, Helper, Carpenter, Plumber, Electrician, Painter, Bar bender. | Pending |
| Work done | One note per date + site, with optional photos. | Pending |
| Payment proof | One optional screenshot stored locally. | Confirmed |
| Export format | Both PDF and Excel offered. | Pending |
| Other users / live data | No: one phone, shared by export. | Pending |
| Scale | Under 10 sites at once, under 30 entries a day (set before labour, work notes and payments were added; recheck). | Pending |
| Send bills to the CA via BillBox | Not built in v1. Android's share sheet already sends a bill's file to BillBox. | Pending |
| Backup | Manual only; I remind the engineer myself. | Pending |

## Edge cases and missing fields

### Units by material

Each material has a default unit, and the entry screen shows a few unit chips so the engineer can override it without typing. Built-in materials remember the last unit used on a new log. For custom materials, add or choose a unit directly on the log. Saving keeps a newly used unit as a choice. Only selecting **Make this the default unit** changes the default from the log. Manage allows replacing even the sole unit, provided a unit remains when saving. Earlier logs keep their recorded units.

| Material | Default unit | Other unit chips | Size / grade field |
| --- | --- | --- | --- |
| Dust | brass | cu ft, tonne, trip | none |
| Coarse Aggregates | brass | cu ft, tonne, trip | 10 mm, 20 mm, 40 mm |
| Cement | bags | tonne | brand, OPC 43 / 53, PPC |
| Bricks | nos | trip | type (red, fly ash, AAC block) |
| Steel | kg | tonne, nos | bar diameter (8, 10, 12, 16, 20 mm) |
| Door | nos | none | size, e.g. 7 ft x 3 ft |
| Ply / Laminate Sheet | sheets | sq ft | thickness (6, 12, 18 mm), 8 x 4 ft |
| Lipping Patti | running ft | nos | width |
| Plumbing Items | nos | m, ft | item name, e.g. "1/2 in CPVC elbow" |

- **Size / grade** is one optional free-text field with quick-pick chips per material, not a fixed list. Plumbing items are too varied for a list, so there the field is the item name.
- **Seeded chips.** A material's unit chips include its default unit (Dust: brass, cu ft, tonne, trip), so a new default never drops a chip. Its size chips are only the table's concrete values; the words that describe the field (brand, type, size, width, item name) are not chips. So Cement gets OPC 43, OPC 53, PPC; Bricks Red, Fly ash, AAC block; Steel 8, 10, 12, 16, 20 mm; Door 7 ft x 3 ft; Ply / Laminate Sheet 6 mm, 12 mm, 18 mm, 8 x 4 ft; Dust, Lipping Patti and Plumbing Items none.
- **Editing a material** in Manage changes its name, default unit, unit chips and size chips, built-in or not. The default unit is always one of its unit chips.
- Quantity takes decimals (2.5 brass) and uses a number pad. Zero or negative quantities are rejected.
- A truck **trip** has no fixed volume, so trip is a unit of its own, not converted to brass.

### Material entries

- Every material entry has a **type**: received (delivered to site), used (consumed) or returned (sent back to the supplier). The add sheet shows the three as chips; the last-used type is preselected.
- **No stock figure.** The app never computes received − used; units and site estimates are too loose for a number the engineer would trust. The Overview shows totals per type side by side.
- Optional fields: supplier (vendor pick list, shown for received and returned only), photos (challan plus the material), remarks. Vehicle number goes in remarks.
- **Several photos** per entry, not one.
- **Same material twice in a day** (two cement deliveries) = two separate entries. The overview shows daily totals.
- **Day page rows** (S5): one two-line row per entry. A leading type tag (icon + word: Received, Used, Returned), the material with its quantity and unit as the title, size · supplier · remarks below, and a photo count at the end when it has photos. Under the rows, a "Day total" block with one line per material, type and unit, shown only when some group has two or more entries.
- **Unit default** (S5): only saving a new entry makes its unit the material's default; correcting an old entry's unit does not.
- **Save + add another** (S5) saves and returns to the material grid for the next material.
- **+ New material** (S5) opens the Manage material form; once saved, the entry sheet opens for the new material.
- **Supplier** (S5) lists active vendors plus None and "+ New vendor", which opens the vendor form and picks the new vendor.
- **Photos** (S5) come from camera, gallery or files (a PDF challan is allowed), through the attachments core.
- **Delete with Undo** (S5): the entry is hidden at once and deleted (row and files) only when the snackbar closes; Undo shows it again. If the app is killed in those seconds, the entry survives.
- **Edit** (S5) changes every field, the date and site included. Materials have no merge rule, so a move is a plain update; existing photos keep their file path. Saved photos can be removed there too; removals and new photos apply on Save.

### Labour

- One row per **trade per date + site**: "Mason 4, Helper 6".
- The add sheet lists every active trade with a − / + stepper and a number field; trades at 0 are not saved. Opening it again on the same day edits the existing counts instead of adding duplicates.
- Counts are whole numbers above zero.
- Trades are a pick list (Manage tab) shared with contractors and bills, so "Mason" means the same thing everywhere.

### Work done

- **One note per date + site**, free text, e.g. "Slab casting 2nd floor done, curing started".
- Opening it again the same day edits the same note; it is written to through the day.
- A note needs text, progress photos, or both. Photos are stored like other attachments.

### Quotations

- Choose one type, then one category per quotation. Type A uses a labour contractor and a work category. Type B uses the existing materials and vendors. Existing quotations migrate to Type B.
- **Work categories** start with RCC, Tiling, Electrical, Plumbing, Masonry, Painting and Carpentry. Add one during entry or maintain the list in Manage. These categories are independent of daily labour trades.
- **Type A** supports a work description, per-unit pricing, a daily rate or a lump sum. Daily work uses the number of days. A lump sum uses the entered amount directly. Add or select a contractor before pricing.
- **Type B** uses quantity, material unit, size, vendor and rate per unit. The chosen unit does not change the material default. A priced quotation requires a vendor.
- **Both types** support remarks, optional ordered photos and PDFs, and an inclusive GST switch that remembers the previous choice. Prices must be positive. Amounts are calculated when displayed or exported.
- **Pending** means the price is missing. Skip drops a typed price. Quote files can be saved pending before quantity or pricing is known. Pending groups both types by site, oldest first, including archived sites. Labour and incomplete quotations open the full editor. Complete material details allow fast vendor and rate entry.
- **Repeat entry** keeps the same need, site and date for another contractor or vendor, clearing the party, rate and attachments. Overview lists each quote individually.
- **Editing** allows changing type after confirmation. Retain date, site, remarks and files. Clear the incompatible details. Removing a rate clears GST and its timestamp. Adding a rate stamps the time without changing the original log date. Delete supports Undo.

### Contractor bills

- **Bill date vs log date.** A bill dated 18 Dec may be received on 26 Dec. Store both: the log date (when it was recorded) and an optional bill date.
- **Multi-page bills.** One bill can be three photos or a PDF plus a photo. A bill holds several attachments in order.
- **Fields:** contractor from a pick list, trade (prefilled from the contractor, editable), bill number, amount, notes. All optional except at least one attachment.
- **Paid / unpaid status** is not tracked on the bill. Money paid is a separate payment entry.
- **Duplicate imports.** The same WhatsApp image shared twice creates two bills. v1 allows it; the bill list shows thumbnails so a duplicate is easy to spot and delete.
- **Share-in from WhatsApp** offers Bill, Quotation or (for one image) Payment once an active site exists. Bills follow the contractor bill flow. Quotations follow type and category selection. Each share keeps its images and PDFs in order, defaults to today and the active site, and waits for an explicit save. Separate shares queue in memory. Closing the app can discard an unsaved share.

### Payments

- A payment is money the engineer gave out: **payee, amount, mode, notes**.
- **Payee** is a contractor or vendor from the pick lists, or a typed name ("Tea stall", "JCB operator") for anyone else. A typed name does not create a pick-list item.
- **Mode** chips: cash, UPI, cheque, bank transfer; last used is preselected. A cheque or UTR number goes in notes.
- **Amount** is required and above zero.
- **Not linked to bills.** The Overview totals payments per payee for the chosen range; it does not compute a balance against bills.
- Share one English GPay image or select it from the gallery. Offline ML Kit suggests the amount in INR, local date and optional UPI transaction ID. Choose the payee manually. Review conflicts before replacing typed values. Failed, pending, incoming or unclear receipts require confirmation. A confirmed save counts as a regular outgoing payment.
- Keep one removable payment screenshot by default. Backups include proofs. Reports remain unchanged. Schema v4 stores the optional UPI ID as text and warns on matches across sites. Cancel to edit or clear it, or save anyway.
- **Payee search** (S10) suggests active contractors and vendors (each labelled Contractor or Vendor) and the distinct typed names of earlier payments on any site. There is no "+ New contractor / vendor" in the field; regulars are added in Manage.
- **A typed name that matches** a contractor or vendor, ignoring case and spaces, saves as that contractor or vendor, so per-payee totals are not split. If it matches both a contractor and a vendor, Save asks the engineer to pick one from the suggestions.
- **Mode** (S10): cash the first time. Only saving a new payment makes its mode the last used; editing an old one does not.
- **Day page rows** (S10): payee and amount as the title, payee kind (Contractor, Vendor or nothing for a typed name) · mode · notes below. Under the rows, a "Day total" line when the day has two or more payments.

### Sites, materials, trades, contractors and vendors

- **Rename** is safe: entries point to an id, so a rename shows everywhere.
- **Finished sites** are archived: hidden from the picker, still in the overview and exports.
- **Delete** is allowed only when nothing uses the item; otherwise the app offers archive. Built-in materials and trades follow the same rule; the seed runs only when the database is created, so a deleted built-in does not come back. A trade a contractor points at counts as used.
- **Duplicates** are blocked ignoring case and spaces ("Shivaji Nagar" = "shivaji  nagar").
- **First launch** has no sites, so the Log tab opens the Add site form before anything else. The same form shows whenever no site is active (every site archived).
- **Archived items** sit in a collapsed "Archived" group at the bottom of their Manage list and can be unarchived.
- **Reorder** uses a drag handle at the end of each row; tapping the row opens its edit form (rename, archive, delete).
- **Contractors** have an optional trade from the trades pick list and an optional phone; vendors have an optional phone.

### Dates

- Date defaults to today; past dates are allowed for catching up. A future date asks once to confirm: one confirm each time the engineer moves onto a future date; cancel keeps the previous date.
- The Log page always shows today; other days are seen in Overview. Every add form has its own date button, defaulting to today, that opens a calendar. **Save + add another** keeps the picked date; a fresh tap on + starts on today again.
- Saving an entry onto another day shows "Saved to Thu, 24 Dec" with **View**, which opens Overview on that day for that site.
- In Labour and in a new Work done note, picking a date loads that day's counts or note. Editing a saved note and changing its date moves it, merging as below.
- The last-used site is remembered, so a normal day needs zero taps on the selectors. If it has been archived, the first active site (by sort order) is picked instead.
- Dates are stored as local calendar dates (2026-12-26), so an entry at 11:58 pm never slips to the next day.

### Offline, storage and data loss

- Everything is on the phone, so it works with no network. Sharing an export needs network only for WhatsApp to send it.
- **A lost or broken phone loses everything.** v1 has a manual backup (one ZIP of the database and files, shared to WhatsApp or Drive) and a restore. Manage shows the date of the last backup; there is no automatic reminder.
- Manage records the date on this phone when Android reports a share target was chosen. This cannot verify delivery. Restore requires confirmation. Schema v3 accepts validated v2 and v3 backups. Restoring v2 seeds work categories and keeps existing quotations as materials.
- Photos are compressed as in BillBox (long edge 1600 px, JPEG ~75).
- **Low storage.** Before an export or backup the app estimates the output size and warns if free space is under twice that. Manage shows how much space TrackIt's files use.
- **Old Android.** minSdk 28 (Android 9). Export builds the PDF one image at a time so a large report does not run an old phone out of memory.

### Editing and mistakes

- Every entry can be edited or deleted. Delete shows a snackbar with Undo instead of a confirm dialog.
- Moving an entry to another date or site is an edit of those two fields. Moving a labour count or work note onto a day that already has one merges into it: labour counts for the same trade are added, work note text is appended.

## Screen flow

Four bottom tabs; the Log tab is home. A normal day is: open app, tap +, pick a kind, enter, save.

```
Bottom bar:  Log (home)            Overview            Pending              Manage
             |- Day page           |- Entry detail     |- Fill in rate      |- Sites
             '- + Add grid         |- Export report                         |- Materials
                |- Material        |  '- Share / Save                       |- Trades
                |- Labour          '                                        |- Contractors
                |- Work done                                                |- Vendors
                |- Quotation                                                '- Backup and restore
                |- Contractor bill  <-- WhatsApp also supports quotations
                '- Payment
```

### Screens

1. **Log (home): today's page.** A plain "Today · Sun, 27 Dec" line and a big site selector (defaults to last used) pinned at the top; there is no date selector. Below them, one scrolling page with a section per kind in this order: Work done, Labour, Materials, Quotations, Bills, Payments. Each section header shows a count. Sections start collapsed and open or close on a tap of the header; an opened section stays open until the app restarts. Saving an entry for today opens its section. Empty sections stay one line and do not open. Tapping an entry opens its view sheet (Screen 10).
2. **Add grid.** The "+" button opens a sheet of six large buttons: Material, Labour, Work done, Quotation, Bill, Payment. Labour and Work done read "Edit" when that day already has one.
3. **Add material.** A grid of large material buttons (built-in first, then custom, then "+ New material"). Tapping one opens a sheet: type chips (received / used / returned), quantity on a number pad, unit chips with the default picked, size / grade chips, supplier (received and returned only), remarks and photos. Buttons: **Save** and **Save + add another**.
4. **Labour.** Every active trade as a row with − / + and a number field, prefilled with that day's counts. One **Save**.
5. **Work done.** A large text field with that day's note, plus a photo strip. **Save**.
6. **Add quotation.** Choose Labour contractor or Materials, choose a category, then enter details or capture a file for later pricing.
7. **Add contractor bill.** Opens the Camera / Gallery / Files sheet from BillBox first. After picking, a form: contractor (pick list), trade, amount, bill number, bill date, notes. Several pages can be added before saving.
8. **Add payment.** Payee field that searches contractors and vendors and accepts a typed name, amount on a number pad, mode chips, notes. **Save**.
9. **Overview.** Filter bar: date range (Today, This week, This month, Custom), site (one or all), kind (all or one). Results grouped by date, newest first. Totals for the range:
   - materials per material, type and unit;
   - labour as worker-days per trade;
   - sum of bill amounts;
   - payments per payee, plus the total.

   Tap an entry to open it.

   Decided in S11:
   - **Starting filters:** This month, all sites, all kinds. They stay as set while the app runs and reset on each launch.
   - **Ranges** are whole calendar periods, ends inclusive: This week is Monday to Sunday, This month the 1st to the last day, so future-dated entries in the period show. Custom picks a start and end date.
   - **Site filter** lists active sites, then archived ones tagged "Archived".
   - **Layout:** a date header per date, newest first; under it a site subheader per site (sites in sort order), hidden when one site is picked; then that site's entries in day-page kind order, with the day page's rows.

   Decided in S11b (redesign):
   - **Filter bar** is one line: compact buttons, and the row scrolls sideways if they still do not fit. Long site names are cut with "…".
   - **Day card:** each date is one card in the theme's card style (hairline border, card radius) with the date in a soft-canvas header strip. Site subheaders and their entries sit inside, with a thin divider between sites.
   - **Kind subheaders** carry a small grey icon before the label, the same on Log and Overview. No per-kind colours.
   - **Labour** is one row of chips, "Mason 2", "Helper 2", "Carpenter 1", in trade order. The whole row is one tap target that opens the day's labour sheet; the rows have no Move icon (Move lives in that sheet, labelled "Move").
   - **Work note rows** show the first photo as a 48 px rounded thumbnail beside the text, with a "+N" badge when there are more photos. Material rows keep the camera icon and count.
   - These rows (labour chips, work note thumbnail, kind icons) are shared with the Log page; the Log page keeps its collapsible sections and does not get the day card.
   - **Totals card** sits under the filter bar and can be collapsed. It shows only the kinds the filter allows: materials per material, type and unit (material order, then received, used, returned); labour worker-days per trade (trade order); the bill amount sum plus "N bills have no amount" when some do; payments per payee, largest first, then the overall total. Typed payee names group ignoring case and spaces; contractors and vendors group by id. Quotations and work notes have no totals: quotes are compared by reading their rows.
   - **Totals card** (S11b) starts collapsed on every visit, showing one line with one figure per kind the filter allows: "6 materials · 10 worker-days · ₹1,20,000 billed · ₹80,000 paid" (materials count distinct materials). Expanded, each kind's lines show as two columns: the name on the left and the bold figure on the right.
   - **Tapping an entry** opens the same view sheet as the Log page (Screen 10). Entries waiting on Undo are hidden from the rows and the totals.
   - **No matches:** an empty-state message and no Totals card; the filter bar stays.
10. **Entry view, then edit.** Tapping an entry on Log or Overview opens a read-only bottom sheet: every field, photo and page thumbnails (tap for BillBox's full-screen viewer), and **Edit** and **Delete** (with Undo) buttons. Edit opens the edit screen: all fields editable, delete with Undo. Labour opens one sheet for the whole day, every trade with its count and a labelled Move action; Edit opens the Labour screen. Labour rows on Log and Overview have no Move icon. Pending rows still open the fill-rate sheet directly.
11. **Export report.** Opened from Overview with its current filters. Choose PDF or Excel, with two switches: include bill images and include work photos (both off by default). Then generate.
12. **Share / Save.** BillBox's result screen: file size, **Share** (WhatsApp, email) and **Save to device**.
13. **Pending.** Every quotation without a rate, grouped by site, oldest first, with a badge count on the tab. Tapping opens the appropriate editor for the type and missing details.
14. **Manage.** Lists of sites, materials (with default unit and size chips), trades, contractors and vendors. Each supports add, rename, archive and reorder. At the bottom: storage used, last backup date, Backup and restore.

## Data model

Twelve SQLite tables: five pick lists, six entry tables, and one attachments table shared by material entries, work notes and bills. There is no exports table: a report is generated from the current filters and not stored.

```sql
-- Pick lists
CREATE TABLE sites (
  id TEXT PRIMARY KEY,          -- uuid
  name TEXT NOT NULL,
  location TEXT,                -- optional address or area
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL,
  created_at INTEGER NOT NULL   -- epoch ms
);

CREATE TABLE materials (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  default_unit TEXT NOT NULL,   -- 'brass', 'bags', 'kg', ...
  unit_options TEXT NOT NULL,   -- JSON list of unit chips
  spec_options TEXT NOT NULL,   -- JSON list of size / grade chips
  is_builtin INTEGER NOT NULL,  -- the 9 PRD materials = 1
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
);

CREATE TABLE trades (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,           -- 'Mason', 'Helper', ...
  is_builtin INTEGER NOT NULL,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
);

CREATE TABLE contractors (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  trade_id TEXT REFERENCES trades(id),
  phone TEXT,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL   -- added in S3 (schema version 2)
);

CREATE TABLE vendors (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  phone TEXT,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL   -- added in S3 (schema version 2)
);

-- Entries: every one has site_id + log_date
CREATE TABLE material_logs (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,       -- 'YYYY-MM-DD', local date
  type TEXT NOT NULL,           -- 'received' | 'used' | 'returned'
  material_id TEXT NOT NULL REFERENCES materials(id),
  quantity REAL NOT NULL,       -- > 0
  unit TEXT NOT NULL,
  spec TEXT,                    -- size / grade / item name
  vendor_id TEXT REFERENCES vendors(id),  -- supplier; NULL for 'used'
  remarks TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE labour_counts (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  trade_id TEXT NOT NULL REFERENCES trades(id),
  count INTEGER NOT NULL,       -- > 0
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (site_id, log_date, trade_id)
);

CREATE TABLE work_notes (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (site_id, log_date)
);

CREATE TABLE work_categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  is_builtin INTEGER NOT NULL,
  archived INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL
);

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
);

CREATE TABLE contractor_bills (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  contractor_id TEXT REFERENCES contractors(id),
  trade_id TEXT REFERENCES trades(id),    -- prefilled from contractor
  bill_no TEXT,
  bill_date TEXT,               -- date printed on the bill
  amount_paise INTEGER,         -- rupees x 100, NULL = not entered
  notes TEXT,
  source TEXT NOT NULL,         -- 'camera' | 'gallery' | 'file' | 'share'
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE payments (
  id TEXT PRIMARY KEY,
  site_id TEXT NOT NULL REFERENCES sites(id),
  log_date TEXT NOT NULL,
  payee_type TEXT NOT NULL,     -- 'contractor' | 'vendor' | 'other'
  contractor_id TEXT REFERENCES contractors(id),  -- set when payee_type = 'contractor'
  vendor_id TEXT REFERENCES vendors(id),          -- set when payee_type = 'vendor'
  payee_name TEXT,              -- set when payee_type = 'other'
  amount_paise INTEGER NOT NULL, -- > 0
  mode TEXT NOT NULL,           -- 'cash' | 'upi' | 'cheque' | 'bank'
  notes TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  upi_transaction_id TEXT
);

-- Photos and PDFs, including payment proof
CREATE TABLE attachments (
  id TEXT PRIMARY KEY,
  owner_type TEXT NOT NULL,     -- 'material_log' | 'work_note' | 'contractor_bill' | 'quotation' | 'payment'
  owner_id TEXT NOT NULL,
  page_order INTEGER NOT NULL,  -- 0, 1, 2 within the owner
  file_path TEXT NOT NULL,      -- relative: files/YYYY-MM/<uuid>.jpg|.pdf
  file_type TEXT NOT NULL,      -- 'image' | 'pdf'
  size_bytes INTEGER NOT NULL,
  added_at INTEGER NOT NULL
);

CREATE INDEX idx_material_logs_site_date ON material_logs(site_id, log_date);
CREATE INDEX idx_labour_site_date ON labour_counts(site_id, log_date);
CREATE INDEX idx_quotations_site_date ON quotations(site_id, log_date);
CREATE INDEX idx_quotations_pending ON quotations(rate_paise) WHERE rate_paise IS NULL;
CREATE INDEX idx_bills_site_date ON contractor_bills(site_id, log_date);
CREATE INDEX idx_payments_upi ON payments(upi_transaction_id) WHERE upi_transaction_id IS NOT NULL;
CREATE INDEX idx_payments_site_date ON payments(site_id, log_date);
CREATE INDEX idx_attachments_owner ON attachments(owner_type, owner_id);
```

Rules the code follows:

- **Money is whole paise** (Rs 1,250.50 = 125050), never a double, so totals never drift.
- **Dates are text** in `YYYY-MM-DD` form. They sort correctly as strings and carry no time zone.
- **Quotation status is derived**: `rate_paise IS NULL` = pending. Amount is quantity times rate, or the entered total for a lump sum.
- **Pick lists are referenced by id**, so renaming a site, material or trade changes it everywhere. Archived items stay valid for old entries.
- **One labour row per trade per day, one work note per day**, enforced by `UNIQUE`. The repository upserts instead of inserting.
- **Payee columns match `payee_type`**: exactly one of `contractor_id`, `vendor_id`, `payee_name` is set. The repository checks this, since SQLite cannot.
- **Deleting an entry** deletes its attachment rows and files in one go. The file rule from BillBox applies: file first, database second, undo the file if the database fails.
- **Units are stored on each entry**, not looked up from the material, so changing a material's default unit never rewrites history.
- One `attachments` table keeps material photos, work photos and bill pages the same in code; the viewer and export need only one query.
- **Every pick list has `sort_order`**, so all six Manage lists reorder the same way. Contractors and vendors gain the column in S3, which bumps `schemaVersion` to 2.
- **Schema versions.** Version 3 adds work categories and keeps existing quotations as materials. Every change requires a transactional migration. Upgrading from v1 preserves data and orders contractors and vendors by insertion. Downgrades and missing steps fail without clearing the diary.

## Export

v1 exports one PDF report or one Excel file from whatever the Overview is showing, and sends it through Android's share sheet. CSV is left out: Excel opens `.xlsx` directly and keeps the rupee sign and Indian digit grouping, which CSV often garbles. The kind filter decides which sections appear, so the engineer can leave payments out of a report for the owner.

| Part | PDF report | Excel (.xlsx) |
| --- | --- | --- |
| Header | Site name(s), date range, generated on | Same, in the first rows of each sheet |
| Work done | Per site and date: the note text | Sheet "Work done": date, site, note |
| Labour | Table per site: date, then one column per trade; total worker-days per trade | Sheet "Labour", one row per trade per day |
| Materials | Table per site: date, type, material, size, qty, unit, supplier, remarks; totals per material, type and unit | Sheet "Materials", one row per entry |
| Quotations | Table with date, site, type, category, party, pricing method, qty, unit, rate, amount and GST, pending rows marked "Rate pending" | Sheet "Quotations", rate and amount blank when pending |
| Contractor bills | Table: date, contractor, trade, bill no, amount; total amount | Sheet "Bills", plus the file name of each attachment |
| Payments | Table: date, payee, mode, amount, notes; total per payee and overall | Sheet "Payments", one row per payment |
| Images | Optional, two switches: bill pages and work photos, one image per PDF page after the tables, captioned with date, site and contractor or "Work done" | Not embedded |
| File name | `SiteLog_<Site>_2026-12-01_to_2026-12-26.pdf` | Same name, `.xlsx` |

- **Totals add only like units and like types**: 12 brass received and 300 cu ft received of dust stay as two lines, and received is never netted against used.
- **Bill pages**: Include bill images renders every page of each attached PDF in order, alongside the bill photos.
- **Big reports**: images are compressed again to about 1200 px for the PDF and drawn one at a time. The result screen shows the size and warns above 50 MB; the free-space check runs first.
- **Missing file**: an attachment whose file is gone is skipped and the result screen says how many, as BillBox does.
- **Excel with images** as a ZIP (xlsx + image folder) is a later option.

## Reuse from BillBox

| BillBox file | Used for | Change needed |
| --- | --- | --- |
| `services/pickers.dart` | Camera, gallery, files for bills, material and work photos | None |
| `widgets/share_in_listener.dart` | WhatsApp share-in | Choose Bill or Quotation before opening the relevant form |
| `services/image_compressor.dart` | Photo compression | None |
| `services/bill_storage.dart` | Saving files under `files/YYYY-MM/` | Rename to attachment storage |
| `services/pdf_thumbnail.dart` | PDF bill thumbnails | None |
| `screens/bill_viewer_screen.dart` | Full-screen viewer | Take a list of attachments |
| `widgets/batch_progress.dart` | Progress while saving and exporting | None |
| `widgets/empty_state.dart`, `theme/app_theme.dart` | Look and empty screens | New colours and app name |
| `screens/export_result_screen.dart` | Share / Save to device | Show PDF or xlsx |

Copied in Milestone 1: `pickers`, `image_compressor`, `pdf_thumbnail`, `empty_state`, `app_theme` (deep teal actions and a yellow checked diary launcher icon), `file_types` and `file_size`. The files tied to BillBox's bill and month models (`share_in_listener`, `bill_storage`, `bill_viewer_screen`, `export_result_screen`, `batch_progress`) are copied and adapted in the milestone that first uses them.

New packages beyond BillBox's: `pdf` (generate the report), `excel` (write .xlsx), `shared_preferences` (last-used site, type and mode), `flutter_localizations` + `intl` with ARB files (strings), and a free-space check (`disk_space_plus` or a small platform channel). Check BillBox's minSdk against 28.

## Architecture

Agreed in Milestone 1 (issue #1):

- **Database:** `sqflite` with the plain SQL above; tests use `sqflite_common_ffi` in memory. Foreign keys are on.
- **State:** `flutter_riverpod`, hand-written providers, no code generation. `main` opens the database and preferences and passes them in as provider overrides.
- **Folders:** layer-based, like BillBox: `lib/data`, `models`, `screens`, `services`, `utils`, `widgets`, `theme`, `l10n`.
- **Application ID:** `com.aryankhade.trackit`, permanent from the first install.
- **Schema migrations** use `schemaVersion` in `lib/data/schema.dart` and ordered upgrade steps in `lib/data/database.dart`. Migrations seed new lists without repopulating existing ones.
- **Strings:** `lib/l10n/app_en.arb`, generated into `lib/l10n/generated/`.

## Milestones

1. **Project setup:** copy reused files, packages, Android config (minSdk 28), folder structure, ARB localisation wired with English only.
2. **Data layer:** the twelve tables, seed the nine materials and seven trades, repositories (including labour and work note upserts and the payee check), unit tests for totals, date ranges and paise.
3. **Manage tab:** sites, materials, trades, contractors, vendors (add, rename, archive, reorder).
4. **Log tab:** day page with date and site selectors, the add grid, Add material (with type), Labour, Work done (text), Add quotation.
   - **Trial APK 1 to the engineer.** They keep the paper diary alongside. Walk them through the assumptions table and note which ones are wrong.
5. **Attachments and money:** Add contractor bill, Add payment, attachments on materials, work notes and bills, viewer, WhatsApp share-in. **Trial APK 2.**
6. **Pending and Overview:** Pending tab, Overview with filters and totals for all seven kinds.
7. **Export:** PDF and Excel with Share and Save to device, image switches, free-space and size warnings.
8. **Release:** fold trial feedback into the assumptions table, backup and restore, storage and last-backup display, empty states, app icon, schema freeze, release APK. The engineer switches from the paper diary here.
