import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'core/api_service.dart';
import 'core/firebase_service.dart';
import 'core/wallet_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // Data Profil Pengguna dari WalletService (hasil login/daftar)
  late String _name = WalletService.userName;

  // No. Handphone & Email DIBATASI dan TIDAK DAPAT DIEDIT SAMA SEKALI
  late final String _phoneNumber = WalletService.formattedUserPhone;
  late final String _email = WalletService.userEmail.isNotEmpty
      ? WalletService.userEmail
      : (FirebaseService.currentUser?.email ?? 'Belum diisi');

  // Komponen Identitas Baru (kosong jika belum diisi pengguna)
  late String _ktpNumber = WalletService.userKtpNumberNotifier.value;
  bool get _hasKtpNumber => _ktpNumber.trim().isNotEmpty;
  final String _passwordMasked = '••••••••';
  String _actualPassword = 'password123';

  // Unggahan Foto Kartu Identitas (KTP) & Foto Profil
  late final String? _ownerUid;
  Uint8List? _avatarPhoto = WalletService.userAvatarBytesNotifier.value;
  Uint8List? _ktpPhoto = WalletService.userKtpPhotoBytesNotifier.value;
  String? _ktpFileName = WalletService.userKtpFileNameNotifier.value;
  bool get _hasKtpPhoto => _ktpPhoto != null;
  bool _isSavingProfile = false;

  @override
  void initState() {
    super.initState();
    final emailKey =
        WalletService.userEmail.trim().isNotEmpty ? WalletService.userEmail.trim() : null;
    _ownerUid = FirebaseService.currentUser?.uid ?? emailKey;
    unawaited(_restoreSavedPhotos());
  }

  Future<File?> _localPhotoFile(String prefix) async {
    final uid = _ownerUid;
    if (kIsWeb || uid == null) return null;
    final directory = await getApplicationSupportDirectory();
    final accountKey = base64Url.encode(utf8.encode(uid));
    return File(
        '${directory.path}${Platform.pathSeparator}${prefix}_$accountKey.json');
  }

  Future<({String name, Uint8List bytes})?> _readSavedPhoto(
      String prefix) async {
    try {
      final file = await _localPhotoFile(prefix);
      if (file == null || !await file.exists()) return null;
      final saved =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final name = saved['name'] as String;
      final bytes = base64Decode(saved['photo'] as String);
      return (name: name, bytes: bytes);
    } on Exception {
      // A missing or unreadable preview can be replaced from the picker.
    } on TypeError {
      // Ignore an invalid saved preview.
    }
    return null;
  }

  Future<void> _restoreSavedPhotos() async {
    final ktp = await _readSavedPhoto('ktp_demo');
    final avatar = await _readSavedPhoto('avatar_demo');
    if (!mounted) return;
    setState(() {
      if (ktp != null && !_hasKtpPhoto) {
        _ktpFileName = ktp.name;
        _ktpPhoto = ktp.bytes;
        WalletService.setUserMedia(
          ktpPhotoBytes: ktp.bytes,
          ktpFileName: ktp.name,
        );
      }
      if (avatar != null && _avatarPhoto == null) {
        _avatarPhoto = avatar.bytes;
        WalletService.userAvatarBytesNotifier.value = avatar.bytes;
      }
    });
  }

  Future<bool> _persistLocalPhoto(
      String prefix, String fileName, Uint8List bytes) async {
    final savedFile = await _localPhotoFile(prefix);
    if (savedFile == null) return true;
    try {
      final pending = File('${savedFile.path}.tmp');
      await pending.writeAsString(
        jsonEncode({'name': fileName, 'photo': base64Encode(bytes)}),
        flush: true,
      );
      await pending.rename(savedFile.path);
      return true;
    } on Exception {
      return false;
    }
  }

  Future<({String name, Uint8List bytes})?> _pickValidatedImage(
      ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 78,
      );
      if (!mounted || file == null) return null;

      if (await file.length() > 5 * 1024 * 1024) {
        if (mounted) {
          _showPhotoError('Pilih gambar JPG atau PNG maksimal 5 MB.');
        }
        return null;
      }

      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 256);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (!mounted) return null;
      return (name: file.name, bytes: bytes);
    } catch (_) {
      if (mounted) {
        _showPhotoError(
            'Foto belum bisa dibuka. Coba lagi atau gunakan galeri.');
      }
      return null;
    }
  }

  // Feedback jika user mencoba mengklik field yang dibatasi (No HP & Email)
  void _showLockedFieldNotice(String fieldName) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF262626),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 3),
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(Icons.lock_rounded, color: Color(0xFFFFA726), size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Akses Dibatasi',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pengubahan $fieldName tidak dapat diedit sama sekali demi keamanan dan verifikasi akun Anda.',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFFDDDDDD),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1B5E20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.robotoSlab(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog Ubah Nama
  void _showEditNameDialog() {
    final TextEditingController nameController =
        TextEditingController(text: _name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Ubah Nama',
          style: GoogleFonts.robotoSlab(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan nama lengkap sesuai identitas resmi Anda:',
              style:
                  GoogleFonts.robotoSlab(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              autofocus: true,
              style: GoogleFonts.robotoSlab(fontSize: 15),
              decoration: InputDecoration(
                labelText: 'Nama Lengkap',
                hintText: 'Contoh: Lisa Arunia',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: Color(0xFF9867C5), width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.robotoSlab(color: Colors.grey[700]),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9867C5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (nameController.text.trim().isNotEmpty) {
                setState(() {
                  _name = nameController.text.trim();
                });
                WalletService.setUserProfile(name: _name);
                unawaited(ApiService.updateUserProfile(name: _name));
                Navigator.pop(ctx);
                _showSuccessNotice('Nama berhasil diperbarui.');
              }
            },
            child: Text(
              'Simpan',
              style: GoogleFonts.robotoSlab(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Dialog Ubah Nomor KTP (NIK 16 Digit)
  void _showEditKtpDialog() {
    final TextEditingController ktpController =
        TextEditingController(text: _ktpNumber.replaceAll(' ', ''));
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Ubah Nomor KTP (NIK)',
            style: GoogleFonts.robotoSlab(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan 16 digit Nomor Induk Kependudukan (NIK) resmi:',
                style:
                    GoogleFonts.robotoSlab(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ktpController,
                keyboardType: TextInputType.number,
                maxLength: 16,
                style: GoogleFonts.robotoSlab(fontSize: 15, letterSpacing: 1.2),
                decoration: InputDecoration(
                  labelText: 'Nomor KTP (16 Digit)',
                  hintText: '3201xxxxxxxxxxxx',
                  errorText: errorMsg,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: Color(0xFF9867C5), width: 1.5),
                  ),
                ),
                onChanged: (val) {
                  if (errorMsg != null) {
                    setDialogState(() => errorMsg = null);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Batal',
                style: GoogleFonts.robotoSlab(color: Colors.grey[700]),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9867C5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                final text = ktpController.text.replaceAll(' ', '').trim();
                if (text.length != 16) {
                  setDialogState(() {
                    errorMsg = 'Nomor KTP harus terdiri dari 16 digit angka';
                  });
                  return;
                }
                final formatted =
                    '${text.substring(0, 4)} ${text.substring(4, 8)} ${text.substring(8, 12)} ${text.substring(12, 16)}';
                setState(() {
                  _ktpNumber = formatted;
                });
                WalletService.setUserMedia(ktpNumber: formatted);
                unawaited(ApiService.updateUserProfile(ktpNumber: formatted));
                Navigator.pop(ctx);
                _showSuccessNotice('Nomor KTP berhasil diperbarui.');
              },
              child: Text(
                'Simpan',
                style: GoogleFonts.robotoSlab(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog Ubah Password
  void _showEditPasswordDialog() {
    final TextEditingController oldPassCtrl = TextEditingController();
    final TextEditingController newPassCtrl = TextEditingController();
    final TextEditingController confirmPassCtrl = TextEditingController();
    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Ubah Kata Sandi',
            style: GoogleFonts.robotoSlab(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (errorText != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorText!,
                            style: GoogleFonts.robotoSlab(
                              color: Colors.red[900],
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: oldPassCtrl,
                  obscureText: obscureOld,
                  style: GoogleFonts.robotoSlab(fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'Kata Sandi Saat Ini',
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureOld ? Icons.visibility_off : Icons.visibility,
                        color: Colors.grey[600],
                      ),
                      onPressed: () =>
                          setDialogState(() => obscureOld = !obscureOld),
                    ),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscureNew,
                  style: GoogleFonts.robotoSlab(fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'Kata Sandi Baru (Min. 6 Karakter)',
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureNew ? Icons.visibility_off : Icons.visibility,
                        color: Colors.grey[600],
                      ),
                      onPressed: () =>
                          setDialogState(() => obscureNew = !obscureNew),
                    ),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassCtrl,
                  obscureText: obscureConfirm,
                  style: GoogleFonts.robotoSlab(fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Kata Sandi Baru',
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureConfirm
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.grey[600],
                      ),
                      onPressed: () => setDialogState(
                          () => obscureConfirm = !obscureConfirm),
                    ),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Batal',
                style: GoogleFonts.robotoSlab(color: Colors.grey[700]),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9867C5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                if (oldPassCtrl.text.isEmpty) {
                  setDialogState(
                      () => errorText = 'Masukkan kata sandi saat ini.');
                  return;
                }
                if (newPassCtrl.text.length < 6) {
                  setDialogState(
                      () => errorText = 'Kata sandi baru minimal 6 karakter.');
                  return;
                }
                if (newPassCtrl.text != confirmPassCtrl.text) {
                  setDialogState(
                      () => errorText = 'Konfirmasi kata sandi tidak cocok.');
                  return;
                }
                final firebaseUser = FirebaseService.currentUser;
                if (firebaseUser != null) {
                  try {
                    await FirebaseService.updatePassword(
                      currentPassword: oldPassCtrl.text,
                      newPassword: newPassCtrl.text,
                    );
                  } catch (e) {
                    if (!ctx.mounted) return;
                    setDialogState(
                      () => errorText = FirebaseService.mapAuthError(e),
                    );
                    return;
                  }
                } else if (oldPassCtrl.text != _actualPassword) {
                  setDialogState(
                      () => errorText = 'Kata sandi saat ini tidak cocok.');
                  return;
                }
                if (!mounted || !ctx.mounted) return;
                setState(() {
                  _actualPassword = newPassCtrl.text;
                });
                Navigator.pop(ctx);
                _showSuccessNotice('Kata sandi berhasil diperbarui.');
              },
              child: Text(
                'Simpan',
                style: GoogleFonts.robotoSlab(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Modal Pilih Foto Profil (Kamera Asli & Galeri Asli HP)
  Future<void> _showChangePhotoModal() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Perbarui Foto Profil',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih sumber foto profil yang ingin Anda gunakan:',
              style:
                  GoogleFonts.robotoSlab(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF7F3FC),
                child: Icon(Icons.camera_alt_rounded, color: Color(0xFF9867C5)),
              ),
              title: Text(
                'Ambil Foto dengan Kamera',
                style: GoogleFonts.robotoSlab(fontWeight: FontWeight.w500),
              ),
              subtitle: Text(
                'Buka kamera asli untuk mengambil foto profil',
                style: GoogleFonts.robotoSlab(fontSize: 12, color: Colors.grey),
              ),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF7F3FC),
                child:
                    Icon(Icons.photo_library_rounded, color: Color(0xFF9867C5)),
              ),
              title: Text(
                'Pilih dari Galeri Foto',
                style: GoogleFonts.robotoSlab(fontWeight: FontWeight.w500),
              ),
              subtitle: Text(
                'Buka galeri / foto asli di penyimpanan perangkat',
                style: GoogleFonts.robotoSlab(fontSize: 12, color: Colors.grey),
              ),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.grey[200],
                child: const Icon(Icons.restore_rounded, color: Colors.black87),
              ),
              title: Text(
                'Gunakan Avatar Asli',
                style: GoogleFonts.robotoSlab(fontWeight: FontWeight.w500),
              ),
              onTap: () => Navigator.pop(ctx, 'reset'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    if (action == 'reset') {
      final savedFile = await _localPhotoFile('avatar_demo');
      if (savedFile != null && await savedFile.exists()) {
        try {
          await savedFile.delete();
        } on Exception {
          // Ignore delete errors when resetting preview.
        }
      }
      if (!mounted) return;
      setState(() {
        _avatarPhoto = null;
      });
      WalletService.setUserMedia(clearAvatar: true);
      unawaited(ApiService.updateUserProfile(clearAvatar: true));
      _showSuccessNotice('Foto profil dikembalikan ke avatar default.');
      return;
    }

    final source =
        action == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final picked = await _pickValidatedImage(source);
    if (!mounted || picked == null) return;

    final persisted =
        await _persistLocalPhoto('avatar_demo', picked.name, picked.bytes);
    if (!mounted) return;
    if (!persisted) {
      _showPhotoError('Foto profil belum bisa disimpan.');
      return;
    }

    setState(() {
      _avatarPhoto = picked.bytes;
    });
    WalletService.setUserMedia(avatarBytes: picked.bytes);
    final syncRes = await ApiService.updateUserProfile(avatarBytes: picked.bytes);
    if (!mounted) return;
    if (!syncRes.ok) {
      _showPhotoError(syncRes.message);
      return;
    }
    _showSuccessNotice(
      source == ImageSource.camera
          ? 'Foto profil berhasil diambil dan disimpan.'
          : 'Foto profil berhasil dipilih dan disimpan.',
    );
  }

  // Modal Unggah Foto KTP (Kamera Asli & Galeri Asli HP)
  Future<void> _showUploadKtpModal() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Unggah Foto Kartu Identitas (KTP)',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih sumber foto KTP dari kamera atau galeri perangkat Anda.',
              style:
                  GoogleFonts.robotoSlab(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.camera_alt_rounded, color: Color(0xFF2E7D32)),
              ),
              title: Text(
                'Ambil Foto dengan Kamera',
                style: GoogleFonts.robotoSlab(fontWeight: FontWeight.w500),
              ),
              subtitle: Text(
                'Buka kamera asli untuk memotret KTP',
                style: GoogleFonts.robotoSlab(fontSize: 12, color: Colors.grey),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFEDE7F6),
                child: Icon(Icons.image_outlined, color: Color(0xFF9867C5)),
              ),
              title: Text(
                'Pilih dari Galeri Foto',
                style: GoogleFonts.robotoSlab(fontWeight: FontWeight.w500),
              ),
              subtitle: Text(
                'Buka galeri / foto asli (JPG/PNG, maks 5MB)',
                style: GoogleFonts.robotoSlab(fontSize: 12, color: Colors.grey),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (!mounted || source == null) return;

    final picked = await _pickValidatedImage(source);
    if (!mounted || picked == null) return;

    final persisted =
        await _persistLocalPhoto('ktp_demo', picked.name, picked.bytes);
    if (!mounted) return;
    if (!persisted) {
      _showPhotoError('Foto KTP belum bisa disimpan.');
      return;
    }

    setState(() {
      _ktpPhoto = picked.bytes;
      _ktpFileName = picked.name;
    });
    WalletService.setUserMedia(
      ktpPhotoBytes: picked.bytes,
      ktpFileName: picked.name,
    );
    final syncRes = await ApiService.updateUserProfile(
      ktpPhotoBytes: picked.bytes,
      ktpFileName: picked.name,
    );
    if (!mounted) return;
    if (!syncRes.ok) {
      _showPhotoError(syncRes.message);
      return;
    }
    _showSuccessNotice(
      source == ImageSource.camera
          ? 'Foto KTP berhasil diambil dan disimpan.'
          : 'Foto KTP berhasil dipilih dan disimpan.',
    );
  }

  void _showPhotoError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Widget Baris Profil Interaktif / Read-Only
  Widget _buildProfileRow({
    required String label,
    required String value,
    required VoidCallback? onTap,
    bool isLocked = false,
    bool isPassword = false,
    bool isPlaceholder = false,
  }) {
    return InkWell(
      onTap: isLocked ? () => _showLockedFieldNotice(label) : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 21.0, vertical: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Label sisi kiri (bersih tanpa tulisan/badge terkunci)
            Text(
              label,
              style: GoogleFonts.robotoSlab(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),

            // Nilai sisi kanan
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.robotoSlab(
                        fontSize: isPassword ? 18 : 16,
                        fontWeight:
                            isPlaceholder ? FontWeight.w400 : FontWeight.w500,
                        color: isPlaceholder
                            ? const Color(0xFF9CA3AF)
                            : Colors.black,
                        fontStyle: isPlaceholder
                            ? FontStyle.italic
                            : FontStyle.normal,
                        letterSpacing: isPassword ? 2.0 : 0.0,
                      ),
                    ),
                  ),
                  if (!isLocked) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: Colors.grey[600],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget Tampilan Kartu Identitas (KTP)
  Widget _buildKtpCardPreview() {
    final bool isKtpEmpty = !_hasKtpNumber && !_hasKtpPhoto;
    final String badgeText = _hasKtpPhoto
        ? 'Foto tersimpan'
        : (_hasKtpNumber ? 'Belum ada foto' : 'Belum diisi');
    final Color badgeBg = _hasKtpPhoto
        ? const Color(0xFFE8F5E9)
        : (_hasKtpNumber ? const Color(0xFFFFF3E0) : const Color(0xFFF3F4F6));
    final Color badgeBorder = _hasKtpPhoto
        ? const Color(0xFF81C784)
        : (_hasKtpNumber ? const Color(0xFFFFB74D) : const Color(0xFFD1D5DB));
    final Color badgeColor = _hasKtpPhoto
        ? const Color(0xFF2E7D32)
        : (_hasKtpNumber ? const Color(0xFFE65100) : const Color(0xFF6B7280));

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 21, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Kartu
          Padding(
            padding:
                const EdgeInsets.only(left: 16, right: 16, top: 14, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.badge_rounded,
                        color: isKtpEmpty
                            ? const Color(0xFF6B7280)
                            : const Color(0xFF9867C5),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Simulasi KTP',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.robotoSlab(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hasKtpPhoto
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        size: 14,
                        color: badgeColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        badgeText,
                        style: GoogleFonts.robotoSlab(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: badgeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tampilan Mockup e-KTP Indonesia (abu-abu jika belum diisi, biru jika sudah ada data/foto)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isKtpEmpty
                    ? const [Color(0xFFF3F4F6), Color(0xFFE5E7EB)]
                    : const [Color(0xFFE1F5FE), Color(0xFFB3E5FC)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isKtpEmpty
                    ? const Color(0xFFD1D5DB)
                    : const Color(0xFF81D4FA),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'REPUBLIK INDONESIA',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isKtpEmpty
                        ? const Color(0xFF6B7280)
                        : const Color(0xFF01579B),
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  'KARTU TANDA PENDUDUK',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isKtpEmpty
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF0277BD),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Informasi Data KTP
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _hasKtpNumber
                                ? 'NIK : $_ktpNumber'
                                : 'NIK : Belum diisi',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _hasKtpNumber
                                  ? (isKtpEmpty
                                      ? const Color(0xFF6B7280)
                                      : const Color(0xFF0D47A1))
                                  : const Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Nama  : $_name',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isKtpEmpty
                                  ? const Color(0xFF6B7280)
                                  : Colors.black87,
                            ),
                          ),
                          Text(
                            'Status : WARGA NEGARA INDONESIA',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: isKtpEmpty
                                  ? const Color(0xFF9CA3AF)
                                  : Colors.black54,
                            ),
                          ),
                          Text(
                            'Berlaku: SEUMUR HIDUP',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: isKtpEmpty
                                  ? const Color(0xFF9CA3AF)
                                  : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Frame Foto KTP Thumbnail (abu-abu bila foto belum diunggah)
                    Container(
                      width: 58,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _ktpPhoto == null
                            ? const Color(0xFFE5E7EB)
                            : Colors.blueGrey[100],
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _ktpPhoto == null
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF0288D1),
                          width: 1.2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: _ktpPhoto == null
                            ? const Icon(
                                Icons.person_outline_rounded,
                                size: 30,
                                color: Color(0xFF9CA3AF),
                              )
                            : Image.memory(
                                _ktpPhoto!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.broken_image_outlined),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Info Nama File & Tombol Unggah / Ganti
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.file_present_rounded,
                          size: 18, color: Colors.grey),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _ktpFileName ?? 'Belum ada foto contoh',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.robotoSlab(
                            fontSize: 12,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _showUploadKtpModal,
                  icon: const Icon(Icons.camera_alt_outlined,
                      size: 16, color: Colors.white),
                  label: Text(
                    'Pilih / Ganti Foto',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9867C5),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =========================================================
            // 1. TOP HEADER / APP BAR SECTION
            // Sesuai Figma & Desain Xema: Arrow Back + "Profil Saya"
            // =========================================================
            Container(
              color: Colors.white,
              padding: EdgeInsets.only(
                top: statusBarHeight > 0 ? statusBarHeight : 20,
                bottom: 8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: 5),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(25),
                    child: Container(
                      width: 51,
                      height: 51,
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/profile/arrow_back.png',
                        width: 36,
                        height: 36,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Profil Saya',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            // =========================================================
            // 2. ROW 1: Edit Foto (Avatar Lingkaran w: 58, h: 58)
            // =========================================================
            InkWell(
              onTap: _showChangePhotoModal,
              child: Container(
                height: 80,
                padding: const EdgeInsets.symmetric(horizontal: 21.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Edit Foto',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    Stack(
                      children: [
                        _avatarPhoto == null
                            ? Image.asset(
                                'assets/profile/edit_foto_avatar.png',
                                width: 58,
                                height: 58,
                                fit: BoxFit.contain,
                              )
                            : ClipOval(
                                child: Image.memory(
                                  _avatarPhoto!,
                                  width: 58,
                                  height: 58,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/profile/edit_foto_avatar.png',
                                    width: 58,
                                    height: 58,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Color(0xFF9867C5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            // =========================================================
            // 3. ROW 2: Nama (Dapat Diubah)
            // =========================================================
            _buildProfileRow(
              label: 'Nama',
              value: _name,
              onTap: _showEditNameDialog,
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            // =========================================================
            // 4. ROW 3: No. Handphone (TERKUNCI & TIDAK BISA DIEDIT)
            // =========================================================
            _buildProfileRow(
              label: 'No. Handphone',
              value: _phoneNumber,
              isLocked: true,
              onTap: null,
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            // =========================================================
            // 5. ROW 4: Email (TERKUNCI & TIDAK BISA DIEDIT)
            // =========================================================
            _buildProfileRow(
              label: 'Email',
              value: _email,
              isLocked: true,
              onTap: null,
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            // =========================================================
            // 6. ROW 5: Nomor KTP (NIK 16 Digit - Komponen Identitas Baru)
            // =========================================================
            _buildProfileRow(
              label: 'Nomor KTP',
              value: _hasKtpNumber ? _ktpNumber : 'Belum diisi',
              isPlaceholder: !_hasKtpNumber,
              onTap: _showEditKtpDialog,
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            // =========================================================
            // 7. ROW 6: Kata Sandi (Password - Komponen Identitas Baru)
            // =========================================================
            _buildProfileRow(
              label: 'Kata Sandi',
              value: _passwordMasked,
              isPassword: true,
              onTap: _showEditPasswordDialog,
            ),
            const Divider(height: 1, thickness: 1, color: Colors.black),

            const SizedBox(height: 14),

            // =========================================================
            // 8. KOMPONEN UNGGAHAN FOTO KARTU IDENTITAS (KTP)
            // =========================================================
            _buildKtpCardPreview(),

            const SizedBox(height: 20),

            // =========================================================
            // 9. TOMBOL SIMPAN PERUBAHAN
            // =========================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 21.0),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9867C5),
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSavingProfile
                      ? null
                      : () async {
                          setState(() => _isSavingProfile = true);
                          final res = await ApiService.updateUserProfile(
                            name: _name,
                            ktpNumber: _ktpNumber,
                            avatarBytes: _avatarPhoto,
                            clearAvatar: _avatarPhoto == null,
                            ktpPhotoBytes: _ktpPhoto,
                            ktpFileName: _ktpFileName,
                            clearKtpPhoto: _ktpPhoto == null,
                          );
                          if (!mounted) return;
                          setState(() => _isSavingProfile = false);
                          if (!res.ok) {
                            _showPhotoError(res.message);
                            return;
                          }
                          _showSuccessNotice(
                              'Seluruh perubahan data profil Anda berhasil disimpan!');
                        },
                  child: _isSavingProfile
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Simpan Perubahan',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
