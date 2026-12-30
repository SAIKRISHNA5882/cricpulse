import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Downloads PNG bytes directly in the browser using a Blob URL + anchor click.
Future<String> exportPngBytes({
  required Uint8List bytes,
  required String fileName,
}) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'image/png'),
  );
  final objectUrl = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = objectUrl
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  Future<void>.delayed(
    const Duration(seconds: 2),
    () => web.URL.revokeObjectURL(objectUrl),
  );
  return 'Downloaded $fileName';
}
