import 'package:material_ui/material_ui.dart';

IconData iconForFile({required String fileName, String? mimeType}) {
  final dot = fileName.lastIndexOf('.');
  final extension =
      dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  final mime = mimeType ?? '';

  if (extension == 'pdf') return Icons.picture_as_pdf_outlined;
  if (mime.startsWith('image/')) return Icons.image_outlined;
  if (mime.startsWith('audio/')) return Icons.audiotrack_outlined;
  if (mime.startsWith('video/')) return Icons.videocam_outlined;
  switch (extension) {
    case 'zip':
    case 'rar':
    case '7z':
    case 'tar':
    case 'gz':
      return Icons.folder_zip_outlined;
    case 'xls':
    case 'xlsx':
    case 'csv':
      return Icons.table_chart_outlined;
    case 'ppt':
    case 'pptx':
      return Icons.slideshow_outlined;
    case 'doc':
    case 'docx':
    case 'txt':
      return Icons.description_outlined;
    default:
      return Icons.insert_drive_file_outlined;
  }
}