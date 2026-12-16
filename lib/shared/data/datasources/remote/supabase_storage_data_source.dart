import 'dart:typed_data';

import 'package:dev_hub/core/utils/unique_image_path_generator.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../media_storage_data_source.dart';

class SupabaseStorageDataSourceImpl implements MediaStorageDataSource {
  final String _bucketName = 'avatar_images';

  final SupabaseStorageClient _supabaseClient;
  SupabaseStorageDataSourceImpl(this._supabaseClient);

  @override
  Future<String> getImage() {
    throw UnimplementedError();
  }

  @override
  Future<String> saveImage(XFile image) async {
    final byte = await image.readAsBytes();
    final path = generateMediaPath(filePath: image.path);
    debugPrint(path);
    try {
      await _supabaseClient
          .from(_bucketName)
          .uploadBinary(
        path,
        byte,
        fileOptions: FileOptions(cacheControl: '3600', upsert: true),
      );

      final String imageUrl = _supabaseClient.from(_bucketName).getPublicUrl(
          path);
      return imageUrl;
    }on StorageException catch (e) {
      debugPrint('${e.statusCode}: ${e.message} | url=${_supabaseClient.from(_bucketName).getPublicUrl(path)} | bytes=${byte.length}');
      rethrow;
    }
  }

  @override
  Future<Uint8List> downloadImage(String imagePath) async {
    return await _supabaseClient.from(_bucketName).download(imagePath);
  }

  @override
  Future<void> removeImage(String imagePath) async {
    await _supabaseClient.from(_bucketName).remove([imagePath]);
  }
}
