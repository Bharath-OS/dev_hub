import 'dart:io';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

abstract interface class MediaFileOpenerDataSource {
  /// Downloads [url] to the cache (if not cached yet) and opens it with an
  /// external app. Throws a [Failure] when it can't be opened.
  Future<void> openFile({
    required String url,
    required String fileName,
    String? mimeType,
  });
}

class MediaFileOpenerDataSourceImpl implements MediaFileOpenerDataSource {
  final Dio _dio;

  MediaFileOpenerDataSourceImpl({Dio? dio}) : _dio = dio ?? Dio();

  @override
  Future<void> openFile({
    required String url,
    required String fileName,
    String? mimeType,
  }) async {
    final file = await _downloadToCache(url: url, fileName: fileName);
    final result = await OpenFilex.open(
      file.path,
      type: (mimeType == null || mimeType == 'application/octet-stream')
          ? null
          : mimeType,
    );
    if (result.type == ResultType.done) return;

    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      throw Failure(
        result.type == ResultType.noAppToOpen
            ? 'No app found to open this file'
            : 'Could not open file: ${result.message}',
      );
    }
  }

  Future<File> _downloadToCache({
    required String url,
    required String fileName,
  }) async {
    final cacheRoot = await getTemporaryDirectory();
    final directory = Directory(
      '${cacheRoot.path}${Platform.pathSeparator}chat_media_cache',
    );
    await directory.create(recursive: true);

    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File(
      '${directory.path}${Platform.pathSeparator}${url.hashCode}_$safeName',
    );
    if (await file.exists()) return file;

    final partial = File('${file.path}.part');
    try {
      await _dio.download(url, partial.path);
      return await partial.rename(file.path);
    } on DioException catch (e) {
      if (await partial.exists()) await partial.delete();
      throw Failure('Download failed: ${e.message ?? e.type.name}');
    }
  }
}