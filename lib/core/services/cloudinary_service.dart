import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// Direct unsigned upload to Cloudinary from Flutter web.
/// Requires an unsigned upload preset created in your Cloudinary dashboard:
///   Settings → Upload → Upload presets → Add upload preset → Signing mode: Unsigned
class CloudinaryService {
  static const _cloudName = 'dekalq7xk';
  // Create this preset in Cloudinary dashboard (unsigned)
  static const _uploadPreset = 'campus_marketplace';

  static final _picker = ImagePicker();

  /// Pick an image from gallery and return (bytes, filename) or null if cancelled.
  static Future<(Uint8List, String)?> pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return (bytes, file.name);
  }

  /// Upload bytes directly to Cloudinary unsigned endpoint.
  /// Returns the secure_url or throws on failure.
  static Future<String> uploadBytes(
    Uint8List bytes,
    String filename, {
    String folder = 'campus_marketplace/products',
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = folder
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    final json = jsonDecode(body) as Map<String, dynamic>;

    if (streamed.statusCode != 200) {
      throw Exception(json['error']?['message'] ?? 'Upload failed');
    }

    return json['secure_url'] as String;
  }

  /// Convenience: pick + upload in one call.
  /// Returns the Cloudinary URL or null if user cancelled.
  static Future<String?> pickAndUpload({
    String folder = 'campus_marketplace/products',
  }) async {
    final picked = await pickImage();
    if (picked == null) return null;
    final (bytes, name) = picked;
    return uploadBytes(bytes, name, folder: folder);
  }
}
