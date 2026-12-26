import 'package:dev_hub/core/platform/local_file_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generateMediaPath uses final segment on unix paths', () {
    final path = generateMediaPath(filePath: '/tmp/uploads/photo.png');
    expect(path, startsWith('photo-'));
    expect(path, endsWith('.png'));
  });

  test('generateMediaPath uses final segment on windows-style paths', () {
    final path = generateMediaPath(filePath: r'C:\data\doc.pdf');
    expect(path, startsWith('doc-'));
    expect(path, endsWith('.pdf'));
  });
}
