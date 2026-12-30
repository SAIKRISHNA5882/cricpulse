import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Helper for picking compact offline-friendly player profile photos
/// and decoding cached `data:image/...;base64,...` URIs without flicker.
class AvatarHelper {
  AvatarHelper._();

  static final ImagePicker _picker = ImagePicker();
  static final Map<String, Uint8List> _decodedCache = {};

  /// Opens the gallery (or camera on mobile) and returns a compact resized
  /// base64 data URI suitable for offline localStorage, SQLite, and PNG exports
  /// without CORS issues. Returns `null` if cancelled.
  static Future<String?> pickPhotoAsDataUrl({
    ImageSource source = ImageSource.gallery,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 320,
      maxHeight: 320,
      imageQuality: 72,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) return null;

    // Detect simple MIME type from header/name
    String mime = 'image/jpeg';
    final lower = picked.name.toLowerCase();
    if (lower.endsWith('.png') ||
        (bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50)) {
      mime = 'image/png';
    } else if (lower.endsWith('.webp')) {
      mime = 'image/webp';
    }

    final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
    _decodedCache[dataUrl] = bytes;
    return dataUrl;
  }

  static bool isDataUrl(String? url) =>
      url != null && url.startsWith('data:image/') && url.contains(';base64,');

  static bool isNetworkUrl(String? url) =>
      url != null &&
      (url.startsWith('https://') || url.startsWith('http://'));

  static Uint8List? decodeDataUrl(String? dataUrl) {
    if (!isDataUrl(dataUrl)) return null;
    final cached = _decodedCache[dataUrl!];
    if (cached != null) return cached;
    try {
      final commaIdx = dataUrl.indexOf(',');
      if (commaIdx < 0) return null;
      final bytes = base64Decode(dataUrl.substring(commaIdx + 1));
      if (_decodedCache.length > 80) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[dataUrl] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }
}
