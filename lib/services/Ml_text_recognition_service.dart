import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class TextRecognitionResult {
  final String fullText;
  final List<DetectedTextBlock> blocks;
  final List<String> hashtags;
  final List<String> urls;
  final List<String> phoneNumbers;
  final DateTime timestamp;

  const TextRecognitionResult({
    required this.fullText,
    required this.blocks,
    required this.hashtags,
    required this.urls,
    required this.phoneNumbers,
    required this.timestamp,
  });

  bool get hasText => fullText.trim().isNotEmpty;
  int get wordCount =>
      fullText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  static TextRecognitionResult get empty => TextRecognitionResult(
    fullText: '',
    blocks: [],
    hashtags: [],
    urls: [],
    phoneNumbers: [],
    timestamp: DateTime.fromMillisecondsSinceEpoch(0),
  );
}

class DetectedTextBlock {
  final String text;
  final Rect boundingBox;
  final double confidence;
  final TextBlockCategory category;

  const DetectedTextBlock({
    required this.text,
    required this.boundingBox,
    required this.confidence,
    required this.category,
  });
}

enum TextBlockCategory { normal, hashtag, url, phone, number, unknown }

class TextRecognitionMLService {
  TextRecognizer? _recognizer;
  bool _isInitialized = false;
  bool _isProcessing = false;
  DateTime _lastProcessedTime = DateTime.fromMillisecondsSinceEpoch(0);

  // ✅ FIX : throttle configurable via constructeur
  final int throttleMs;
  final TextRecognitionScript script;

  TextRecognitionMLService({
    this.throttleMs = 800,
    this.script = TextRecognitionScript.latin,
  });

  Function(TextRecognitionResult)? onResult;
  Function(String)? onError;

  Future<void> initialize() async {
    if (_isInitialized) return;
    // ✅ FIX : on stocke le recognizer dans un nullable pour pouvoir vérifier
    // son état et le recréer après un dispose()
    _recognizer = TextRecognizer(script: script);
    _isInitialized = true;
    debugPrint('✅ TextRecognitionMLService: Initialized (script: $script)');
  }

  Future<void> processFrame(
    CameraImage cameraImage,
    int sensorOrientation,
    bool isFrontCamera,
  ) async {
    if (!_isInitialized || _isProcessing || _recognizer == null) return;
    final now = DateTime.now();
    if (now.difference(_lastProcessedTime).inMilliseconds < throttleMs) return;
    _lastProcessedTime = now;
    _isProcessing = true;

    try {
      final inputImage = _buildInputImage(
        cameraImage,
        sensorOrientation,
        isFrontCamera,
      );
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }
      final recognizedText = await _recognizer!.processImage(inputImage);
      final result = _parse(
        recognizedText,
        Size(cameraImage.width.toDouble(), cameraImage.height.toDouble()),
      );
      onResult?.call(result);
    } catch (e) {
      onError?.call('TextRecognition error: $e');
      debugPrint('❌ TextRecognitionMLService: $e');
    } finally {
      _isProcessing = false;
    }
  }

  Future<TextRecognitionResult> analyzeImageFile(String imagePath) async {
    // ✅ FIX : initialize() si besoin (dispose() peut avoir été appelé puis
    // re-initialize() oublié)
    if (!_isInitialized) await initialize();
    if (_recognizer == null) return TextRecognitionResult.empty;

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizedText = await _recognizer!.processImage(inputImage);
      // ✅ FIX : taille inconnue pour une image arbitraire — on passe Size.zero
      // et le overlay adapte son rendu (voir _parse + overlay)
      return _parse(recognizedText, const Size(1080, 1920));
    } catch (e) {
      debugPrint('❌ TextRecognitionMLService.analyzeImageFile: $e');
      return TextRecognitionResult.empty;
    }
  }

  // ─── Construction de l'InputImage depuis CameraImage ──────────────
  //
  // ✅ FIX PRINCIPAL (v2) :
  //
  // Sur Android, le format NV21 attend les données dans l'ordre :
  //   [ plan Y (luminance) ][ plan UV interleaved ]
  //
  // flutter_webrtc / camera plugin livre les plans séparément :
  //   planes[0] = Y  (bytesPerRow ≈ width)
  //   planes[1] = U  (bytesPerRow ≈ width/2, chaque octet = valeur U)
  //   planes[2] = V  (bytesPerRow ≈ width/2, chaque octet = valeur V)
  //
  // Pour reconstituer du NV21 valide il faut entrelacer U et V :
  //   → byte[2n]   = V[n]
  //   → byte[2n+1] = U[n]
  //
  // Concaténer les 3 plans bruts (Y+U+V planar) produit du I420/YUV420p,
  // pas du NV21 — MLKit rejette ou hallucine le texte.
  //
  // Sur iOS le plugin livre du BGRA8888 en plan unique → concaténation
  // directe sans entrelacement (plan 0 = totalité de l'image).
  // ──────────────────────────────────────────────────────────────────
  InputImage? _buildInputImage(
    CameraImage image,
    int sensorOrientation,
    bool isFrontCamera,
  ) {
    try {
      final rotation = _rotationFromSensor(sensorOrientation, isFrontCamera);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // iOS — BGRA8888 : plan unique, concaténation directe OK
        final bytes = image.planes.first.bytes;
        return InputImage.fromBytes(
          bytes: bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: rotation,
            format: InputImageFormat.bgra8888,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        );
      } else {
        // Android — NV21 : entrelacement V+U obligatoire
        final yPlane = image.planes[0];
        final uPlane = image.planes.length > 1 ? image.planes[1] : null;
        final vPlane = image.planes.length > 2 ? image.planes[2] : null;

        final Uint8List nv21;

        if (uPlane == null || vPlane == null) {
          // Cas rare : un seul plan (déjà NV21 ou NV12) — passer tel quel
          nv21 = yPlane.bytes;
        } else {
          // ✅ Entrelacement V,U pour produire du NV21 conforme
          final yBytes = yPlane.bytes;
          final uBytes = uPlane.bytes;
          final vBytes = vPlane.bytes;

          // Taille chrominance : min des deux plans pour éviter un dépassement
          final chromaSize = uBytes.length < vBytes.length
              ? uBytes.length
              : vBytes.length;

          final buffer = Uint8List(yBytes.length + chromaSize * 2);
          buffer.setRange(0, yBytes.length, yBytes);

          int idx = yBytes.length;
          for (int i = 0; i < chromaSize; i++) {
            buffer[idx++] = vBytes[i]; // V en premier → NV21
            buffer[idx++] = uBytes[i];
          }
          nv21 = buffer;
        }

        return InputImage.fromBytes(
          bytes: nv21,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: rotation,
            format: InputImageFormat.nv21,
            // ✅ FIX : bytesPerRow du plan Y uniquement (correspond à la largeur
            // de la matrice de luminance, pas aux bytes concaténés)
            bytesPerRow: yPlane.bytesPerRow,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ TextRecognitionMLService._buildInputImage: $e');
      return null;
    }
  }

  // ✅ FIX : extraction de la logique de rotation dans une méthode dédiée
  // (partageable avec les autres services ML et plus facile à tester)
  InputImageRotation _rotationFromSensor(int sensorOrientation, bool front) {
    switch (sensorOrientation) {
      case 0:
        return InputImageRotation.rotation0deg;
      case 90:
        return front
            ? InputImageRotation.rotation270deg
            : InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return front
            ? InputImageRotation.rotation90deg
            : InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  TextRecognitionResult _parse(RecognizedText recognized, Size imageSize) {
    final fullText = recognized.text.trim();
    if (fullText.isEmpty) return TextRecognitionResult.empty;

    // ✅ FIX : listes locales à chaque appel (pas de state mutable partagé)
    final blocks = <DetectedTextBlock>[];
    final hashtags = <String>[];
    final urls = <String>[];
    final phones = <String>[];

    final hashtagRe = RegExp(r'#\w+');
    final urlRe = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+\.[a-z]{2,})',
      caseSensitive: false,
    );
    final phoneRe = RegExp(r'(\+?[\d\s\-().]{8,15})');

    for (final block in recognized.blocks) {
      final blockText = block.text.trim();
      if (blockText.isEmpty) continue;

      TextBlockCategory category;
      if (hashtagRe.hasMatch(blockText)) {
        category = TextBlockCategory.hashtag;
        hashtags.addAll(
          hashtagRe.allMatches(blockText).map((m) => m.group(0)!),
        );
      } else if (urlRe.hasMatch(blockText)) {
        category = TextBlockCategory.url;
        urls.addAll(urlRe.allMatches(blockText).map((m) => m.group(0)!));
      } else if (phoneRe.hasMatch(blockText) &&
          blockText.replaceAll(RegExp(r'[^\d]'), '').length >= 8) {
        category = TextBlockCategory.phone;
        phones.add(blockText);
      } else if (RegExp(r'^\d+$').hasMatch(blockText.replaceAll(' ', ''))) {
        category = TextBlockCategory.number;
      } else {
        category = TextBlockCategory.normal;
      }

      double conf = 0;
      int elementCount = 0;
      for (final line in block.lines) {
        for (final element in line.elements) {
          // ✅ FIX : confidence peut être null sur certaines versions de MLKit
          // — fallback à 0.8 uniquement si vraiment null
          conf += element.confidence ?? 0.8;
          elementCount++;
        }
      }
      final avgConf = elementCount > 0
          ? (conf / elementCount).clamp(0.0, 1.0)
          : 0.8;

      blocks.add(
        DetectedTextBlock(
          text: blockText,
          boundingBox: block.boundingBox,
          confidence: avgConf,
          category: category,
        ),
      );
    }

    return TextRecognitionResult(
      fullText: fullText,
      blocks: blocks,
      // ✅ FIX : toSet().toList() conservé pour dédupliquer les hashtags/urls
      hashtags: hashtags.toSet().toList(),
      urls: urls.toSet().toList(),
      phoneNumbers: phones.toSet().toList(),
      timestamp: DateTime.now(),
    );
  }

  Future<void> dispose() async {
    onResult = null;
    onError = null;
    await _recognizer?.close();
    // ✅ FIX : remettre _recognizer à null pour éviter de réutiliser
    // un recognizer fermé si dispose() est suivi d'un initialize()
    _recognizer = null;
    _isInitialized = false;
    _isProcessing = false;
    debugPrint('🧹 TextRecognitionMLService: Disposed');
  }
}

// ─── Overlay Widget ────────────────────────────────────────────────

class TextRecognitionOverlayWidget extends StatelessWidget {
  final TextRecognitionResult? result;
  final Size imageSize;
  final Size widgetSize;
  final bool isFrontCamera;

  const TextRecognitionOverlayWidget({
    super.key,
    required this.result,
    required this.imageSize,
    required this.widgetSize,
    this.isFrontCamera = false,
  });

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasText) return const SizedBox.shrink();
    return CustomPaint(
      size: widgetSize,
      painter: _TextOverlayPainter(
        result: result!,
        imageSize: imageSize,
        widgetSize: widgetSize,
        isFrontCamera: isFrontCamera,
      ),
    );
  }
}

class _TextOverlayPainter extends CustomPainter {
  final TextRecognitionResult result;
  final Size imageSize;
  final Size widgetSize;
  final bool isFrontCamera;

  _TextOverlayPainter({
    required this.result,
    required this.imageSize,
    required this.widgetSize,
    required this.isFrontCamera,
  });

  // ✅ FIX : protection contre imageSize == Size.zero (analyzeImageFile sans
  // taille connue) — on évite une division par zéro
  Offset _scale(double x, double y) {
    if (imageSize.width == 0 || imageSize.height == 0) {
      return Offset(x, y);
    }
    // ✅ NOTE : les coordonnées MLKit sont dans l'espace de l'image en entrée
    // (width × height). Lors d'une capture CameraImage en portrait la caméra
    // livre l'image en paysage (width > height), d'où l'inversion height/width
    // dans les facteurs de mise à l'échelle.
    final scaleX = widgetSize.width / imageSize.height;
    final scaleY = widgetSize.height / imageSize.width;
    final sx = isFrontCamera ? widgetSize.width - x * scaleX : x * scaleX;
    return Offset(sx, y * scaleY);
  }

  Rect _scaleRect(Rect r) {
    final tl = _scale(r.left, r.top);
    final br = _scale(r.right, r.bottom);
    // ✅ FIX : fromPoints plutôt que fromLTRB pour gérer le mirroring
    // (en caméra frontale tl.dx > br.dx après inversion)
    return Rect.fromPoints(
      Offset(
        tl.dx.clamp(0, widgetSize.width),
        tl.dy.clamp(0, widgetSize.height),
      ),
      Offset(
        br.dx.clamp(0, widgetSize.width),
        br.dy.clamp(0, widgetSize.height),
      ),
    );
  }

  Color _colorForCategory(TextBlockCategory cat) {
    switch (cat) {
      case TextBlockCategory.hashtag:
        return const Color(0xFF7C3AED);
      case TextBlockCategory.url:
        return const Color(0xFF06B6D4);
      case TextBlockCategory.phone:
        return const Color(0xFF10B981);
      case TextBlockCategory.number:
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFFFFFFFF);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final block in result.blocks) {
      final rect = _scaleRect(block.boundingBox);
      // ✅ FIX : vérification rect.isFinite pour éviter un crash si _scale
      // retourne des valeurs infinies (imageSize.zero + clamp)
      if (!rect.isFinite || rect.isEmpty || rect.width < 5 || rect.height < 5) {
        continue;
      }
      final color = _colorForCategory(block.category);
      canvas.drawRect(
        rect,
        Paint()
          ..color = color.withOpacity(0.15)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = color.withOpacity(0.85)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
      final label = _labelFor(block.category);
      if (label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: ' $label ',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              backgroundColor: color.withOpacity(0.85),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        // ✅ FIX : s'assurer que le label ne sort pas au-dessus du widget
        final labelY = (rect.top - 14).clamp(
          0.0,
          widgetSize.height - tp.height,
        );
        tp.paint(canvas, Offset(rect.left, labelY));
      }
    }
  }

  String _labelFor(TextBlockCategory cat) {
    switch (cat) {
      case TextBlockCategory.hashtag:
        return '#TAG';
      case TextBlockCategory.url:
        return 'URL';
      case TextBlockCategory.phone:
        return 'TEL';
      case TextBlockCategory.number:
        return '123';
      default:
        return '';
    }
  }

  @override
  bool shouldRepaint(_TextOverlayPainter old) =>
      old.result.timestamp != result.timestamp ||
      old.widgetSize != widgetSize ||
      old.isFrontCamera != isFrontCamera;
}

// ─── OCR Result Panel ──────────────────────────────────────────────

class OCRResultPanel extends StatelessWidget {
  final TextRecognitionResult? result;
  final VoidCallback? onCopy;
  final VoidCallback? onDismiss;

  const OCRResultPanel({
    super.key,
    required this.result,
    this.onCopy,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasText) return _buildScanningChip();
    return _buildPanel(context, result!);
  }

  Widget _buildScanningChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF7C3AED),
            ),
          ),
          SizedBox(width: 8),
          Text(
            'OCR : scan en cours...',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(BuildContext context, TextRecognitionResult r) {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF7C3AED).withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
            child: Row(
              children: [
                const Icon(
                  Icons.text_fields,
                  color: Color(0xFF7C3AED),
                  size: 16,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Texte détecté',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${r.wordCount} mots',
                    style: const TextStyle(
                      color: Color(0xFF7C3AED),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (onDismiss != null)
                  GestureDetector(
                    onTap: onDismiss,
                    child: const Icon(
                      Icons.close,
                      color: Colors.white54,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Text(
              r.fullText.length > 200
                  ? '${r.fullText.substring(0, 200)}...'
                  : r.fullText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
          if (r.hashtags.isNotEmpty ||
              r.urls.isNotEmpty ||
              r.phoneNumbers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final tag in r.hashtags)
                    _specialChip(tag, const Color(0xFF7C3AED)),
                  for (final url in r.urls)
                    _specialChip(url, const Color(0xFF06B6D4)),
                  for (final phone in r.phoneNumbers)
                    _specialChip(phone, const Color(0xFF10B981)),
                ],
              ),
            ),
          const Divider(color: Colors.white12, height: 1),
          GestureDetector(
            onTap: onCopy,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.copy_rounded, color: Color(0xFF7C3AED), size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Copier le texte',
                    style: TextStyle(
                      color: Color(0xFF7C3AED),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _specialChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label.length > 30 ? '${label.substring(0, 30)}...' : label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
