import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/media/data/datasources/media_file_opener_data_source.dart';
import 'package:url_launcher/url_launcher.dart';

class MediaFileOpenerDataSourceImpl implements MediaFileOpenerDataSource {
  @override
  Future<void> openFile({
    required String url,
    required String fileName,
    String? mimeType,
  }) async {
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      throw Failure('Could not open file in the browser');
    }
  }
}
