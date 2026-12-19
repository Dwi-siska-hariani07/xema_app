import 'dart:async';
import 'dart:io' show Platform;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'beranda_screen.dart';

class FaceVerificationScreen extends StatefulWidget {
  final VoidCallback? onSuccess;
  final bool isFromResetPassword;

  const FaceVerificationScreen({
    super.key,
    this.onSuccess,
    this.isFromResetPassword = false,
  });

  @override
  State<FaceVerificationScreen> createState() => _FaceVerificationScreenState();
}

enum FaceVerifyStep {
  guideline, // Tampilan 1: Panduan verifikasi wajah & tombol Scan Face
  blinking,  // Tampilan 2: "Kedipkan Mata" + lingkaran wajah
  scanning,  // Tampilan 3: Animasi radar scanning lingkaran ungu
  successDialog, // Tampilan 4: Reset Success / Login Verified popup
}

class _FaceVerificationScreenState extends State<FaceVerificationScreen> {
  FaceVerifyStep _currentStep = FaceVerifyStep.guideline;

  CameraController? _cameraController;
  CameraDescription? _activeCamera;
  FaceDetector? _faceDetector;
  Timer? _livenessTimer;

  bool _isInitializingCamera = false;
  bool _isProcessingFrame = false;
  bool _sawEyesOpen = false;
  bool _sawBlink = false;
  bool _livenessCompleted = false;
  int _failedAttempts = 0;
  String? _cameraError;
  String _instructionTitle = 'Kedipkan Mata';
  String _statusMessage = 'Posisikan wajah lurus di dalam lingkaran';

  // Warna presisi sesuai desain Figma
  final Color primaryPurple = const Color(0xFFC75FEB); // Ungu tombol & aksen
  final Color lightPurpleDome = const Color(0xFFE497FF); // Kubah lengkung kanan atas
  final Color bannerPurple = const Color(0xFFC75FEB); // Strip ungu Melakukan Verifikasi Wajah
  final Color textDark = const Color(0xFF1E1E1E);

  @override
  void dispose() {
    _disposeCameraResources();
    super.dispose();
  }

  Future<void> _disposeCameraResources() async {
    _livenessTimer?.cancel();
    _livenessTimer = null;
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (_) {}
      try {
        await controller.dispose();
      } catch (_) {}
    }
    try {
      await _faceDetector?.close();
    } catch (_) {}
    _faceDetector = null;
  }

  Future<void> _startFaceVerification() async {
    if (_failedAttempts >= 3) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Batas maksimal 3 kali percobaan tercapai.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
      return;
    }

    await _disposeCameraResources();
    if (!mounted) return;

    setState(() {
      _currentStep = FaceVerifyStep.blinking;
      _isInitializingCamera = true;
      _cameraError = null;
      _sawEyesOpen = false;
      _sawBlink = false;
      _livenessCompleted = false;
      _instructionTitle = 'Kedipkan Mata';
      _statusMessage = 'Membuka kamera depan...';
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException(
          'no_camera',
          'Kamera tidak ditemukan di perangkat/emulator ini.',
        );
      }

      _activeCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          minFaceSize: 0.2,
          performanceMode: FaceDetectorMode.fast,
        ),
      );

      final controller = CameraController(
        _activeCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      _cameraController = controller;
      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _isInitializingCamera = false;
        _statusMessage = 'Posisikan wajah lurus di dalam lingkaran';
      });

      _startLivenessTimeout();
      await controller.startImageStream(_processCameraImage);
    } catch (e) {
      await _disposeCameraResources();
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _cameraError =
            'Kamera depan belum tersedia di perangkat/emulator ini.';
        _statusMessage = 'Gunakan webcam emulator atau Mode Demo di bawah.';
      });
    }
  }

  void _startLivenessTimeout() {
    _livenessTimer?.cancel();
    _livenessTimer = Timer(const Duration(seconds: 20), () async {
      if (!mounted || _livenessCompleted) return;
      await _disposeCameraResources();
      if (!mounted) return;
      setState(() {
        _failedAttempts++;
        _cameraError = _failedAttempts >= 3
            ? 'Gagal 3 kali. Silakan kembali dan ulangi proses.'
            : 'Waktu habis sebelum kedipan terdeteksi.';
        _statusMessage = _failedAttempts >= 3
            ? 'Batas maksimal 3 kali percobaan tercapai.'
            : 'Percobaan gagal. Tekan Coba Lagi.';
      });
    });
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _livenessCompleted || _faceDetector == null) {
      return;
    }
    _isProcessingFrame = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) {
        _isProcessingFrame = false;
        return;
      }

      final faces = await _faceDetector!.processImage(inputImage);
      if (!mounted || _livenessCompleted) {
        _isProcessingFrame = false;
        return;
      }

      if (faces.isEmpty) {
        setState(() {
          _statusMessage = 'Wajah belum terdeteksi, hadap kamera depan';
        });
      } else if (faces.length > 1) {
        setState(() {
          _statusMessage = 'Pastikan hanya 1 wajah di depan kamera';
        });
      } else {
        final face = faces.first;
        final left = face.leftEyeOpenProbability;
        final right = face.rightEyeOpenProbability;
        if (left != null && right != null) {
          if (!_sawEyesOpen && left > 0.55 && right > 0.55) {
            setState(() {
              _sawEyesOpen = true;
              _statusMessage = 'Wajah terdeteksi! Kedipkan mata sekarang';
            });
          } else if (_sawEyesOpen &&
              !_sawBlink &&
              (left < 0.28 || right < 0.28)) {
            setState(() {
              _sawBlink = true;
              _statusMessage = 'Kedipan terdeteksi, buka mata kembali...';
            });
          } else if (_sawBlink && left > 0.55 && right > 0.55) {
            await _completeLivenessScan();
          }
        }
      }
    } catch (_) {
      // Abaikan frame yang gagal diproses
    } finally {
      _isProcessingFrame = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final camera = _activeCamera;
    final controller = _cameraController;
    if (camera == null || controller == null) return null;

    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      const orientations = {
        DeviceOrientation.portraitUp: 0,
        DeviceOrientation.landscapeLeft: 90,
        DeviceOrientation.portraitDown: 180,
        DeviceOrientation.landscapeRight: 270,
      };
      var rotationCompensation =
          orientations[controller.value.deviceOrientation];
      if (rotationCompensation == null) return null;
      if (camera.lensDirection == CameraLensDirection.front) {
        rotationCompensation = (sensorOrientation + rotationCompensation) % 360;
      } else {
        rotationCompensation =
            (sensorOrientation - rotationCompensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(rotationCompensation);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      return null;
    }
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _completeLivenessScan() async {
    if (_livenessCompleted) return;
    _livenessCompleted = true;
    await _disposeCameraResources();
    if (!mounted) return;

    setState(() {
      _currentStep = FaceVerifyStep.scanning;
      _instructionTitle = 'Memverifikasi Wajah';
      _statusMessage = 'Kedipan mata valid (manusia asli)';
    });

    Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        _currentStep = FaceVerifyStep.successDialog;
      });
    });
  }

  void _runDemoFallback() {
    _livenessCompleted = false;
    setState(() {
      _cameraError = null;
      _currentStep = FaceVerifyStep.scanning;
      _instructionTitle = 'Simulasi Verifikasi';
      _statusMessage = 'Memverifikasi liveness wajah...';
    });

    Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() {
        _currentStep = FaceVerifyStep.successDialog;
      });
    });
  }

  void _finishVerification() {
    if (widget.onSuccess != null) {
      widget.onSuccess!();
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const BerandaScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            width: 393,
            height: 852,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // =============================================================
                // 1. LATAR BELAKANG & DEKORASI KUBAH FIGMA
                // =============================================================
                // Elips terpotong ungu muda di tepi kanan atas (di atas banner)
                Positioned(
                  top: -65,
                  right: -45,
                  width: 200,
                  height: 155,
                  child: Container(
                    decoration: BoxDecoration(
                      color: lightPurpleDome.withValues(alpha: 0.65),
                      borderRadius: const BorderRadius.all(
                        Radius.elliptical(200, 155),
                      ),
                    ),
                  ),
                ),

                // Lengkungan ungu kecil di kiri bawah (untuk screen success)
                if (_currentStep == FaceVerifyStep.successDialog)
                  Positioned(
                    bottom: -30,
                    left: -30,
                    width: 170,
                    height: 170,
                    child: Container(
                      decoration: BoxDecoration(
                        color: lightPurpleDome.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),

                // =============================================================
                // 2. HEADER TOP BAR (Back Arrow + "Verify it's you")
                // =============================================================
                Positioned(
                  top: 55,
                  left: 20,
                  right: 20,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            size: 20,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Verify it's you",
                        style: GoogleFonts.robotoSlab(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),

                // =============================================================
                // 3. KONTEN MASING-MASING LANGKAH (STEP)
                // =============================================================
                if (_currentStep == FaceVerifyStep.guideline)
                  _buildGuidelineStep()
                else if (_currentStep == FaceVerifyStep.blinking ||
                    _currentStep == FaceVerifyStep.scanning)
                  _buildScanningStep()
                else if (_currentStep == FaceVerifyStep.successDialog)
                  _buildSuccessStep(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // TAMPILAN 1: PANDUAN VERIFIKASI WAJAH
  // ===========================================================================
  Widget _buildGuidelineStep() {
    return Positioned.fill(
      top: 112,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            // Contoh Foto: Benar vs Salah (Oval vertikal 115x155 tanpa border)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Foto Benar
                Column(
                  children: [
                    SizedBox(
                      width: 115,
                      height: 155,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/face_photo_correct.png',
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person,
                            size: 70,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.check, size: 16, color: Colors.black),
                        const SizedBox(width: 4),
                        Text(
                          'Benar',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 36),
                // Foto Salah
                Column(
                  children: [
                    SizedBox(
                      width: 115,
                      height: 155,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/face_photo_wrong.png',
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person_off,
                            size: 70,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.close, size: 16, color: Colors.black),
                        const SizedBox(width: 4),
                        Text(
                          'Salah',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Kartu Panduan Verifikasi Wajah (Bersudut tajam/kotak)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.zero,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner Header Ungu Solid
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 14,
                    ),
                    decoration: BoxDecoration(
                      color: primaryPurple,
                      borderRadius: BorderRadius.zero,
                    ),
                    child: Text(
                      'Panduan verifikasi wajah',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  // Poin-poin Instruksi (Font Serif hitam, spasi rapat)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGuidelinePoint(
                          'Pastikan wajah terlihat jelas di dalam bingkai dengan pencahayaan cukup, tidak buram dan tidak gelap.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Verifikasi ini memastikan kamu adalah pengguna asli (anti-bot) tanpa perlu melampirkan foto KTP.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Posisikan wajah lurus menghadap kamera depan, lalu kedipkan mata saat diminta.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Percobaan verifikasi hanya dapat dilakukan maksimal 3 kali.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),

            // Tombol "Scan Face" (width: 220, height: 44, radius: 14, border hitam tipis)
            GestureDetector(
              onTap: _startFaceVerification,
              child: Container(
                width: 220,
                height: 44,
                margin: const EdgeInsets.only(bottom: 42),
                decoration: BoxDecoration(
                  color: primaryPurple,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.black,
                    width: 1.0,
                  ),
                ),
                child: Center(
                  child: Text(
                    'Scan Face',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidelinePoint(String text) {
    return Text(
      text,
      style: GoogleFonts.robotoSlab(
        fontSize: 11.5,
        color: Colors.black,
        height: 1.35,
      ),
    );
  }

  // ===========================================================================
  // TAMPILAN 2 & 3: SCANNING WAJAH (Kedipkan Mata & Animasi Radar)
  // ===========================================================================
  Widget _buildScanningStep() {
    final isScanning = _currentStep == FaceVerifyStep.scanning;
    final hasCameraPreview =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Positioned.fill(
      top: 110,
      child: Column(
        children: [
          // Banner Strip Ungu Full-Width: Melakukan Verifikasi Wajah
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: bannerPurple,
            alignment: Alignment.center,
            child: Text(
              'Melakukan Verifikasi Wajah',
              style: GoogleFonts.robotoSlab(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 30),

          // Teks Instruksi: "Kedipkan Mata" ungu di tengah
          Text(
            _instructionTitle,
            style: GoogleFonts.robotoSlab(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryPurple,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Lingkaran Preview Kamera / Wajah (210x210)
          Center(
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isScanning
                      ? primaryPurple
                      : (_sawBlink
                          ? const Color(0xFF28A745)
                          : primaryPurple.withValues(alpha: 0.45)),
                  width: 3,
                ),
              ),
              child: ClipOval(
                child: hasCameraPreview
                    ? FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width:
                              _cameraController!.value.previewSize?.height ??
                                  210,
                          height:
                              _cameraController!.value.previewSize?.width ??
                                  210,
                          child: CameraPreview(_cameraController!),
                        ),
                      )
                    : (_cameraError != null
                        ? Container(
                            color: const Color(0xFFF6ECFA),
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.videocam_off_outlined,
                                  size: 48,
                                  color: primaryPurple,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _cameraError!,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: textDark,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Image.asset(
                            'assets/images/face_avatar_v.png',
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFFF3D8FF),
                              child: const Icon(
                                Icons.face,
                                size: 100,
                                color: Color(0xFF772096),
                              ),
                            ),
                          )),
              ),
            ),
          ),
          const SizedBox(height: 24),

          if (_isInitializingCamera || isScanning)
            Column(
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(primaryPurple),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isScanning
                      ? 'Sedang memverifikasi...'
                      : 'Menyiapkan kamera depan...',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            )
          else if (_cameraError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                children: [
                  if (_failedAttempts < 3)
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: OutlinedButton(
                        onPressed: _startFaceVerification,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: primaryPurple),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Coba Kamera Lagi (${3 - _failedAttempts}x sisa)',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: primaryPurple,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton(
                      onPressed: _runDemoFallback,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryPurple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Lanjutkan Mode Demo',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Percobaan ke-${_failedAttempts + 1} dari 3',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: Colors.grey.shade600,
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAMPILAN 4: POPUP SUKSES FIGMA (Reset Success / Verification Success)
  // ===========================================================================
  Widget _buildSuccessStep() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.35),
        child: Center(
          child: Container(
            width: 290,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tombol Close 'X' di pojok kanan atas dialog
                Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: _finishVerification,
                    child: const Icon(
                      Icons.close,
                      size: 20,
                      color: Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Icon Centang Ungu Bulat
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCA31FF),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFCA31FF).withValues(alpha: 0.35),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Teks "Verification Successfull"
                Text(
                  'Verification Successfull',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 24),

                // Tombol Lanjut / Selesai
                GestureDetector(
                  onTap: _finishVerification,
                  child: Container(
                    width: double.infinity,
                    height: 42,
                    decoration: BoxDecoration(
                      color: primaryPurple,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        widget.isFromResetPassword
                            ? 'Lanjut Reset Password'
                            : 'Lanjut ke Beranda',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
