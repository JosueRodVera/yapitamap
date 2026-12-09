import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class CloudinaryUpload {
  const CloudinaryUpload({required this.secureUrl, required this.publicId});

  final String secureUrl;
  final String publicId;
}

class CloudinaryService {
  static const String cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'yapitamap',
  );
  static const String uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'yapitamap_unsigned',
  );

  bool get isConfigured => cloudName.isNotEmpty && uploadPreset.isNotEmpty;

  Future<CloudinaryUpload> upload(Uint8List bytes, String fileName) async {
    if (bytes.isEmpty) throw Exception('Selecciona una imagen válida.');
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw Exception('La imagen supera el límite de 5 MB.');
    }

    final lowerName = fileName.toLowerCase();
    if (!lowerName.endsWith('.jpg') &&
        !lowerName.endsWith('.jpeg') &&
        !lowerName.endsWith('.png') &&
        !lowerName.endsWith('.webp')) {
      throw Exception('Solo se permiten imágenes JPG, JPEG, PNG o WEBP.');
    }
    if (!isConfigured) {
      throw Exception('Cloudinary no está configurado.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = 'yapitamap/restaurants'
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

    try {
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 400) {
          throw Exception(
            'El preset o el formato de Cloudinary no son válidos.',
          );
        }
        throw Exception('No fue posible subir la imagen.');
      }

      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw Exception('Cloudinary devolvió una respuesta inválida.');
      }
      final secureUrl = body['secure_url'] as String?;
      final publicId = body['public_id'] as String?;
      if (secureUrl == null ||
          secureUrl.isEmpty ||
          publicId == null ||
          publicId.isEmpty) {
        throw Exception('Cloudinary no devolvió las referencias de la imagen.');
      }
      return CloudinaryUpload(secureUrl: secureUrl, publicId: publicId);
    } catch (_) {
      throw Exception('No fue posible subir la imagen. Verifica la conexión.');
    }
  }
}
