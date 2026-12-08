import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName = 'e9myukwp';
  static const String uploadPreset = 'pc_store_products';

  static Future<String> uploadProductImage(File imageFile) async {
    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', url);

    request.fields['upload_preset'] = uploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['secure_url'] is String) {
      return data['secure_url'] as String;
    }

    throw Exception(
      data is Map<String, dynamic>
          ? (data['error']?['message'] ?? 'Image upload failed.')
          : 'Image upload failed.',
    );
  }
}
