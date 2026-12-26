abstract interface class MediaFileOpenerDataSource {
  Future<void> openFile({
    required String url,
    required String fileName,
    String? mimeType,
  });
}
