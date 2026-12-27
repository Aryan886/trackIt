import 'package:path/path.dart' as p;

import '../models/attachment_file_type.dart';

/// Image formats the compressor can read and turn into a JPEG.
const imageExtensions = ['jpg', 'jpeg', 'png', 'heic', 'heif', 'webp'];

/// Every extension TrackIt accepts as an attachment: the images plus PDF.
const supportedExtensions = [...imageExtensions, 'pdf'];

/// What kind of attachment the file at [path] would be: an image, a PDF, or null
/// if TrackIt can't store it.
///
/// Judged by the extension. Shared files can come without one (Gmail may
/// share "invoice"), so when the extension says nothing, [mimeType] decides.
AttachmentFileType? attachmentFileTypeFor(String path, {String? mimeType}) {
  final extension = p.extension(path).toLowerCase().replaceFirst('.', '');
  if (imageExtensions.contains(extension)) return AttachmentFileType.image;
  if (extension == 'pdf') return AttachmentFileType.pdf;
  if (mimeType == 'application/pdf') return AttachmentFileType.pdf;
  if (mimeType != null && mimeType.startsWith('image/')) {
    return AttachmentFileType.image;
  }
  return null;
}
