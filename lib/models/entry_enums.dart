/// Fixed choices stored as TEXT columns. Each value's [Enum.name] is the
/// stored text, so the database, preferences and chips share one spelling.
/// Read stored text back with `values.asNameMap()[text]`.
library;

/// `material_logs.type`.
enum MaterialLogType { received, used, returned }

/// `payments.mode`.
enum PaymentMode { cash, upi, cheque, bank }

enum BillSource { camera, gallery, file, share }

/// `attachments.file_type`.
enum AttachmentFileType { image, pdf }
