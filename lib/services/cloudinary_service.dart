import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';

/// ─── Cloudinary Service ───────────────────────────────────────────
/// Gère tous les uploads de médias vers Cloudinary
/// Firebase Storage est remplacé entièrement par ce service.
///
/// Configuration requise dans CloudinaryConfig :
///   - cloudName   : votre cloud name (ex: "my-app")
///   - apiKey      : votre API key
///   - apiSecret   : votre API secret
///   - uploadPreset: votre preset unsigned (pour les uploads sans signature)
///
/// Comment obtenir ces valeurs :
///   1. Aller sur https://cloudinary.com
///   2. Dashboard → Settings → Upload → Add upload preset
///   3. Mode : Unsigned (pour mobile)
///   4. Copier Cloud Name, API Key et API Secret depuis le Dashboard
class CloudinaryService {
  // ─── Configuration ─────────────────────────────────────────────
  // ⚠️  Remplacez ces valeurs par vos identifiants Cloudinary
  static const String _cloudName = 'dop9cuygz'; // ex: "dxy1abc23"
  static const String _apiKey = '525477155661274'; // ex: "123456789012345"
  static const String _apiSecret =
      'QYbukEKQslfWULUh5hXgGqzw33w'; // ex: "abcDEFghiJKLmno"
  static const String _uploadPreset = 'stream'; // ex: "streamvision_unsigned"

  // Dossiers Cloudinary par type
  static const String _photosFolder = 'streamvision/photos';
  static const String _avatarsFolder = 'streamvision/avatars';
  static const String _thumbsFolder = 'streamvision/thumbnails';

  // Base URL de l'API Cloudinary
  static String get _uploadUrl =>
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  static String get _destroyUrl =>
      'https://api.cloudinary.com/v1_1/$_cloudName/image/destroy';

  // ─── Upload depuis File (mobile) ───────────────────────────────

  /// Upload un fichier image depuis le système de fichiers
  /// Retourne l'URL publique Cloudinary
  Future<CloudinaryResult> uploadFile({
    required File file,
    required String folder,
    String? publicId,
    CloudinaryTransformation? transformation,
  }) async {
    final bytes = await file.readAsBytes();
    return _uploadBytes(
      bytes: bytes,
      folder: folder,
      publicId: publicId,
      transformation: transformation,
    );
  }

  /// Upload depuis des bytes (utile pour les captures caméra)
  Future<CloudinaryResult> uploadBytes({
    required Uint8List bytes,
    required String folder,
    String? publicId,
    CloudinaryTransformation? transformation,
  }) async {
    return _uploadBytes(
      bytes: bytes,
      folder: folder,
      publicId: publicId,
      transformation: transformation,
    );
  }

  // ─── Méthodes spécifiques ──────────────────────────────────────

  /// Upload une photo utilisateur
  /// Retourne [CloudinaryResult] avec l'URL optimisée
  Future<CloudinaryResult> uploadUserPhoto({
    required String userId,
    required File imageFile,
    String? photoId,
  }) async {
    final id = photoId ?? '${userId}_${DateTime.now().millisecondsSinceEpoch}';
    return uploadFile(
      file: imageFile,
      folder: _photosFolder,
      publicId: id,
      transformation: const CloudinaryTransformation(
        width: 1080,
        height: 1080,
        crop: 'limit',
        quality: 'auto',
        fetchFormat: 'auto',
      ),
    );
  }

  /// Upload un avatar utilisateur
  /// Applique un recadrage centré et optimisation automatique
  Future<CloudinaryResult> uploadAvatar({
    required String userId,
    File? imageFile,
    Uint8List? imageBytes,
  }) async {
    if (imageFile == null && imageBytes == null) {
      throw ArgumentError('imageFile ou imageBytes est requis');
    }

    const transformation = CloudinaryTransformation(
      width: 400,
      height: 400,
      crop: 'fill',
      gravity: 'face', // Centre sur le visage automatiquement
      quality: 'auto',
      fetchFormat: 'auto',
    );

    if (imageFile != null) {
      return uploadFile(
        file: imageFile,
        folder: _avatarsFolder,
        publicId: 'avatar_$userId',
        transformation: transformation,
      );
    } else {
      return uploadBytes(
        bytes: imageBytes!,
        folder: _avatarsFolder,
        publicId: 'avatar_$userId',
        transformation: transformation,
      );
    }
  }

  /// Upload une vignette de live stream
  Future<CloudinaryResult> uploadStreamThumbnail({
    required String streamId,
    required File imageFile,
  }) async {
    return uploadFile(
      file: imageFile,
      folder: _thumbsFolder,
      publicId: 'thumb_$streamId',
      transformation: const CloudinaryTransformation(
        width: 640,
        height: 360,
        crop: 'fill',
        quality: 'auto:good',
        fetchFormat: 'auto',
      ),
    );
  }

  // ─── Suppression ───────────────────────────────────────────────

  /// Supprimer une ressource Cloudinary par son public_id
  /// Nécessite une signature (utilise l'API secret)
  Future<bool> deleteResource(String publicId) async {
    try {
      final timestamp = (DateTime.now().millisecondsSinceEpoch ~/ 1000)
          .toString();
      final signature = _generateSignature({
        'public_id': publicId,
        'timestamp': timestamp,
      });

      final response = await http.post(
        Uri.parse(_destroyUrl),
        body: {
          'public_id': publicId,
          'timestamp': timestamp,
          'api_key': _apiKey,
          'signature': signature,
        },
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['result'] == 'ok';
    } catch (e) {
      print('❌ Cloudinary delete error: $e');
      return false;
    }
  }

  /// Extraire le public_id depuis une URL Cloudinary
  static String? extractPublicId(String cloudinaryUrl) {
    try {
      final uri = Uri.parse(cloudinaryUrl);
      final segments = uri.pathSegments;
      // Format: /v1234567890/folder/filename.ext
      final uploadIndex = segments.indexOf('upload');
      if (uploadIndex == -1) return null;

      final relevantSegments = segments.sublist(
        uploadIndex + 2,
      ); // skip version
      final withoutExtension = relevantSegments.last.split('.').first;
      return [
        ...relevantSegments.sublist(0, relevantSegments.length - 1),
        withoutExtension,
      ].join('/');
    } catch (_) {
      return null;
    }
  }

  // ─── Génération d'URL optimisées ──────────────────────────────

  /// Construire une URL Cloudinary avec transformations personnalisées
  static String buildUrl({
    required String publicId,
    int? width,
    int? height,
    String? crop,
    String quality = 'auto',
    String format = 'auto',
  }) {
    final transforms = <String>[];
    if (width != null) transforms.add('w_$width');
    if (height != null) transforms.add('h_$height');
    if (crop != null) transforms.add('c_$crop');
    transforms.add('q_$quality');
    transforms.add('f_$format');

    final transformStr = transforms.join(',');
    return 'https://res.cloudinary.com/$_cloudName/image/upload/$transformStr/$publicId';
  }

  // ─── Implémentation interne ────────────────────────────────────

  Future<CloudinaryResult> _uploadBytes({
    required Uint8List bytes,
    required String folder,
    String? publicId,
    CloudinaryTransformation? transformation,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));

      // ── Unsigned upload : seuls ces champs sont autorisés ───────────
      // overwrite, transformation, resource_type sont INTERDITS ici.
      // Configurez-les dans votre Upload Preset sur cloudinary.com
      request.fields['upload_preset'] = _uploadPreset;
      request.fields['folder'] = folder;

      // Public ID personnalisé
      if (publicId != null) {
        request.fields['public_id'] = publicId;
      }

      // Fichier image
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: '${publicId ?? 'upload'}.jpg',
        ),
      );

      // Envoyer la requête
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200) {
        throw CloudinaryException(
          'Upload échoué (HTTP ${response.statusCode}): ${response.body}',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return CloudinaryResult.fromJson(data);
    } on CloudinaryException {
      rethrow;
    } catch (e) {
      throw CloudinaryException('Erreur Cloudinary: $e');
    }
  }

  /// Générer une signature HMAC-SHA1 pour les opérations signées
  String _generateSignature(Map<String, String> params) {
    final sortedParams = Map.fromEntries(
      params.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
    final paramString = sortedParams.entries
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    final stringToSign = '$paramString$_apiSecret';
    final bytes = utf8.encode(stringToSign);
    return sha1.convert(bytes).toString();
  }
}

// ─── Modèles ────────────────────────────────────────────────────────

/// Résultat d'un upload Cloudinary
class CloudinaryResult {
  final String publicId;
  final String secureUrl;
  final String url;
  final int width;
  final int height;
  final int bytes;
  final String format;
  final String resourceType;
  final DateTime createdAt;

  const CloudinaryResult({
    required this.publicId,
    required this.secureUrl,
    required this.url,
    required this.width,
    required this.height,
    required this.bytes,
    required this.format,
    required this.resourceType,
    required this.createdAt,
  });

  factory CloudinaryResult.fromJson(Map<String, dynamic> json) {
    return CloudinaryResult(
      publicId: json['public_id'] as String,
      secureUrl: json['secure_url'] as String,
      url: json['url'] as String,
      width: (json['width'] as num).toInt(),
      height: (json['height'] as num).toInt(),
      bytes: (json['bytes'] as num).toInt(),
      format: json['format'] as String,
      resourceType: json['resource_type'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// URL sécurisée HTTPS (toujours préférer celle-ci)
  String get displayUrl => secureUrl;

  /// Taille en Ko
  double get sizeKb => bytes / 1024;

  /// Taille en Mo
  double get sizeMb => bytes / (1024 * 1024);

  @override
  String toString() => 'CloudinaryResult($publicId, $secureUrl)';
}

/// Paramètres de transformation Cloudinary
class CloudinaryTransformation {
  final int? width;
  final int? height;
  final String? crop;
  final String? gravity;
  final String? quality;
  final String? fetchFormat;
  final String? effect;

  const CloudinaryTransformation({
    this.width,
    this.height,
    this.crop,
    this.gravity,
    this.quality,
    this.fetchFormat,
    this.effect,
  });

  /// Convertir en paramètre de transformation Cloudinary
  String toQueryString() {
    final parts = <String>[];
    if (width != null) parts.add('w_$width');
    if (height != null) parts.add('h_$height');
    if (crop != null) parts.add('c_$crop');
    if (gravity != null) parts.add('g_$gravity');
    if (quality != null) parts.add('q_$quality');
    if (fetchFormat != null) parts.add('f_$fetchFormat');
    if (effect != null) parts.add('e_$effect');
    return parts.join(',');
  }
}

/// Exception Cloudinary
class CloudinaryException implements Exception {
  final String message;
  const CloudinaryException(this.message);

  @override
  String toString() => 'CloudinaryException: $message';
}
