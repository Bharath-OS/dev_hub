import 'package:dev_hub/features/media/domain/entity/media_kind.dart';

const String _fallbackMimeType = 'application/octet-stream';

const Map<String, String> _mimeByExtension = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'gif': 'image/gif',
  'webp': 'image/webp',
  'heic': 'image/heic',
  'bmp': 'image/bmp',
  'pdf': 'application/pdf',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls': 'application/vnd.ms-excel',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'ppt': 'application/vnd.ms-powerpoint',
  'pptx':
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'txt': 'text/plain',
  'csv': 'text/csv',
  'json': 'application/json',
  'zip': 'application/zip',
  'm4a': 'audio/mp4',
  'aac': 'audio/aac',
  'mp3': 'audio/mpeg',
  'wav': 'audio/wav',
  'ogg': 'audio/ogg',
  'flac': 'audio/flac',
  'opus': 'audio/opus',
  'amr': 'audio/amr',
  'mp4': 'video/mp4',
};

String resolveMimeType(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot == fileName.length - 1) return _fallbackMimeType;
  final extension = fileName.substring(dot + 1).toLowerCase();
  return _mimeByExtension[extension] ?? _fallbackMimeType;
}

/// Images and audio get dedicated in-app rendering; everything else is a
/// document that is opened with an external app.
MediaKind resolveMediaKind(String mimeType) {
  if (mimeType.startsWith('image/')) return MediaKind.image;
  if (mimeType.startsWith('audio/')) return MediaKind.audio;
  return MediaKind.file;
}