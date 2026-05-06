import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../store/app_store.dart';
import '../utils/theme.dart';

/// ─── Photo Capture Screen ─────────────────────────────────────────
/// Capture photo → sauvegarde galerie + upload Firebase Storage
class PhotoCaptureScreen extends StatefulWidget {
  const PhotoCaptureScreen({super.key});

  @override
  State<PhotoCaptureScreen> createState() => _PhotoCaptureScreenState();
}

class _PhotoCaptureScreenState extends State<PhotoCaptureScreen> {
  CameraController? _camCtrl;
  List<CameraDescription> _cameras = [];
  bool _cameraReady = false;
  bool _isCapturing = false;
  bool _isSaving = false;
  String? _capturedPath;
  int _camIndex = 0;
  int _selectedFilter = 0;
  FlashMode _flashMode = FlashMode.off;

  final List<_Filter> _filters = [
    _Filter('Normal', null, null),
    _Filter('Vivid', Colors.orange, BlendMode.softLight),
    _Filter('B&W', Colors.grey, BlendMode.saturation),
    _Filter('Cool', Colors.blue, BlendMode.softLight),
    _Filter('Warm', Colors.amber, BlendMode.softLight),
    _Filter('Fade', Colors.white, BlendMode.softLight),
  ];

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _camCtrl?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      await _setCamera(_cameras[_camIndex]);
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  Future<void> _setCamera(CameraDescription cam) async {
    await _camCtrl?.dispose();
    _camCtrl = CameraController(cam, ResolutionPreset.high, enableAudio: false);
    await _camCtrl!.initialize();
    if (mounted) {
      setState(() => _cameraReady = true);
      await _camCtrl!.setFlashMode(_flashMode);
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    setState(() => _cameraReady = false);
    _camIndex = (_camIndex + 1) % _cameras.length;
    await _setCamera(_cameras[_camIndex]);
  }

  Future<void> _toggleFlash() async {
    final modes = [FlashMode.off, FlashMode.auto, FlashMode.always];
    final idx = modes.indexOf(_flashMode);
    _flashMode = modes[(idx + 1) % modes.length];
    await _camCtrl?.setFlashMode(_flashMode);
    setState(() {});
  }

  /// Prend la photo, sauvegarde en galerie ET upload Firebase
  Future<void> _capturePhoto() async {
    if (_camCtrl == null || !_cameraReady || _isCapturing) return;
    setState(() => _isCapturing = true);

    try {
      final xfile = await _camCtrl!.takePicture();

      // Copier dans répertoire temp avec nom unique
      final dir = await getTemporaryDirectory();
      final filename =
          'streamvision_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final destPath = path.join(dir.path, filename);
      final file = await File(xfile.path).copy(destPath);

      setState(() {
        _capturedPath = file.path;
        _isCapturing = false;
      });
    } catch (e) {
      setState(() => _isCapturing = false);
      _showSnack('Erreur capture: $e', isError: true);
    }
  }

  /// Sauvegarde la photo en galerie + Firebase
  Future<void> _savePhoto() async {
    if (_capturedPath == null) return;
    setState(() => _isSaving = true);

    try {
      final store = context.read<AppStore>();

      // 1. Sauvegarder dans la galerie du téléphone
      await Gal.putImage(_capturedPath!);
      _showSnack('📸 Photo sauvegardée en galerie !');

      // 2. Upload vers Firebase Storage (si connecté)
      if (store.currentUser != null) {
        await store.firestore.uploadPhoto(
          user: store.currentUser!,
          imageFile: File(_capturedPath!),
          caption: null,
        );
        _showSnack('☁️ Photo synchronisée sur le cloud !');
      }

      setState(() {
        _capturedPath = null;
        _isSaving = false;
      });
    } catch (e) {
      setState(() => _isSaving = false);
      _showSnack('Erreur: $e', isError: true);
    }
  }

  void _discardPhoto() => setState(() => _capturedPath = null);

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isDark = store.isDarkMode;

    // Aperçu photo capturée
    if (_capturedPath != null) {
      return _buildPreviewScreen(isDark);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          _cameraReady && _camCtrl != null
              ? Positioned.fill(
                  child: AspectRatio(
                    aspectRatio: _camCtrl!.value.aspectRatio,
                    child: CameraPreview(_camCtrl!),
                  ),
                )
              : Positioned.fill(
                  child: Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),

          // Color filter overlay
          if (_selectedFilter > 0 && _cameraReady)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: _filters[_selectedFilter].color!.withOpacity(0.2),
                ),
              ),
            ),

          // Top controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back
                    _circleBtn(
                      Icons.arrow_back_ios_new,
                      () => Navigator.pop(context),
                    ),

                    // Flash
                    _circleBtn(
                      _flashMode == FlashMode.off
                          ? Icons.flash_off
                          : _flashMode == FlashMode.auto
                          ? Icons.flash_auto
                          : Icons.flash_on,
                      _toggleFlash,
                      color: _flashMode == FlashMode.off
                          ? Colors.white
                          : Colors.amber,
                    ),

                    // Switch camera
                    _circleBtn(Icons.flip_camera_ios, _switchCamera),
                  ],
                ),
              ),
            ),
          ).animate().fadeIn().slideY(begin: -0.3),

          // Filter selector
          Positioned(
            bottom: 140,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 70,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                itemBuilder: (_, i) {
                  final f = _filters[i];
                  final selected = _selectedFilter == i;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedFilter = i),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color:
                                  f.color?.withOpacity(0.5) ??
                                  Colors.white.withOpacity(0.3),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : Colors.white.withOpacity(0.3),
                                width: selected ? 2.5 : 1,
                              ),
                            ),
                            child: Icon(
                              Icons.filter,
                              size: 20,
                              color: selected
                                  ? AppColors.primary
                                  : Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            f.name,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.primary
                                  : Colors.white,
                              fontSize: 10,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3),

          // Shutter button
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _capturePhoto,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: _isCapturing ? 60 : 72,
                    height: _isCapturing ? 60 : 72,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: _isCapturing
                        ? const Center(
                            child: SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: Colors.black,
                              ),
                            ),
                          )
                        : Container(
                            margin: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0, 0)),
        ],
      ),
    );
  }

  // ─── Preview Screen ─────────────────────────────────────────────
  Widget _buildPreviewScreen(bool isDark) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      fit: StackFit.expand,
      children: [
        // Photo
        Image.file(File(_capturedPath!), fit: BoxFit.cover),

        // Filter overlay
        if (_selectedFilter > 0)
          IgnorePointer(
            child: Container(
              color: _filters[_selectedFilter].color!.withOpacity(0.25),
            ),
          ),

        // Gradient overlay
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0x66000000),
                Colors.transparent,
                Color(0x88000000),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.4, 1],
            ),
          ),
        ),

        // Top bar
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _circleBtn(Icons.close, _discardPhoto),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: const Text(
                      'Aperçu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ).animate().fadeIn(),

        // Bottom actions
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Save button (gallery + cloud)
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppGradients.primaryGradient,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _savePhoto,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.save_alt_rounded,
                                color: Colors.white,
                              ),
                        label: Text(
                          _isSaving
                              ? 'Sauvegarde...'
                              : 'Sauvegarder en galerie',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Retake
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _discardPhoto,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: const Text(
                        'Reprendre',
                        style: TextStyle(color: Colors.white, fontSize: 15),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withOpacity(0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.3),
      ],
    ),
  );

  Widget _circleBtn(
    IconData icon,
    VoidCallback onTap, {
    Color color = Colors.white,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 18),
    ),
  );
}

class _Filter {
  final String name;
  final Color? color;
  final BlendMode? blendMode;
  const _Filter(this.name, this.color, this.blendMode);
}
