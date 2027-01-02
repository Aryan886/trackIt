import 'dart:io';

import 'entry_enums.dart';

enum AttachmentOwner {
  payment('payment', 'payments'),
  quotation('quotation', 'quotations'),
  materialLog('material_log', 'material_logs'),
  workNote('work_note', 'work_notes'),
  contractorBill('contractor_bill', 'contractor_bills');

  const AttachmentOwner(this.type, this.table);
  final String type;
  final String table;
}

class Attachment {
  const Attachment({
    required this.id,
    required this.filePath,
    required this.file,
    required this.fileType,
    required this.sizeBytes,
    required this.pageOrder,
  });

  final String id;
  final String filePath;
  final File file;
  final AttachmentFileType fileType;
  final int sizeBytes;
  final int pageOrder;
}
