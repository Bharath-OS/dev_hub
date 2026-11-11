import 'dart:io';
import 'dart:ui' as ui;

import 'package:dev_hub/features/media/data/models/picked_media_model.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

abstract interface class MediaCompressorDataSource {
  /// Returns a smaller JPEG copy of [image], or [image] itself when it can't
  /// be compressed or the result would not be smaller.
  Future<PickedMediaEntity> compressImage(PickedMediaEntity image);
}

class MediaCompressorDataSourceImpl implements MediaCompressorDataSource {
  static const int maxLongSide = 1920;
  static const int jpegQuality = 78;

  /// Formats worth re-encoding. GIFs are left alone so animations survive.
  static const Set<String> _compressibleMimeTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/heic',
    'image/heif',
  };

  @override
  Future<PickedMediaEntity> compressImage(PickedMediaEntity image) async {
    if (!_compressibleMimeTypes.contains(image.mimeType)) return image;

    try {
      final targetSide = await _shortSideTarget(image.path);
      // The plugin scales by min(width / minWidth, height / minHeight), so the
      // same value for both bounds is derived from the short side to cap the
      // long side at [maxLongSide] without upscaling. EXIF orientation is
      // applied by the plugin (autoCorrectionAngle).
      final bytes = await FlutterImageCompress.compressWithFile(
        image.path,
        minWidth: targetSide,
        minHeight: targetSide,
        quality: jpegQuality,
        format: CompressFormat.jpeg,
      );
      if (bytes == null || bytes.length >= image.sizeBytes) return image;

      final directory = await getTemporaryDirectory();
      final fileName = '${_baseName(image.fileName)}.jpg';
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );
      await output.writeAsBytes(bytes, flush: true);

      return PickedMediaModel.fromLocalFile(
        kind: image.kind,
        path: output.path,
        fileName: fileName,
        sizeBytes: bytes.length,
        mimeType: 'image/jpeg',
      );
    } catch (e) {
      debugPrint('Image compression skipped: $e');
      return image;
    }
  }

  Future<int> _shortSideTarget(String path) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await File(path).readAsBytes(),
    );
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final longSide = descriptor.width > descriptor.height
          ? descriptor.width
          : descriptor.height;
      final shortSide = descriptor.width > descriptor.height
          ? descriptor.height
          : descriptor.width;
      descriptor.dispose();
      if (longSide <= maxLongSide) return shortSide;
      return (shortSide * maxLongSide / longSide).round();
    } finally {
      buffer.dispose();
    }
  }

  String _baseName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot <= 0 ? fileName : fileName.substring(0, dot);
  }
}