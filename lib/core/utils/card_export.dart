import 'dart:typed_data';

import 'card_export_stub.dart'
    if (dart.library.js_interop) 'card_export_web.dart' as impl;

/// Exports rendered social-card PNG bytes across Web and Mobile.
Future<String> exportCardPng({
  required Uint8List bytes,
  required String fileName,
}) =>
    impl.exportPngBytes(bytes: bytes, fileName: fileName);
