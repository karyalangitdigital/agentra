import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import '../widgets/custom_icons.dart';
import 'onboarding_screen.dart';

class EditProfileScreen extends StatefulWidget {
  final UserProfile userProfile;
  final Function(UserProfile updatedProfile) onProfileUpdated;

  const EditProfileScreen({
    super.key,
    required this.userProfile,
    required this.onProfileUpdated,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late UserProfile _profile;
  String _phoneNumber = '+62 872-456-7890';

  @override
  void initState() {
    super.initState();
    _profile = widget.userProfile;
    if (_profile.phoneNumber != null && _profile.phoneNumber!.isNotEmpty) {
      _phoneNumber = _profile.phoneNumber!;
    }
  }

  void _editName() {
    HapticFeedback.lightImpact();
    final isIndonesian = LocaleService().isIndonesian;
    final controller = TextEditingController(text: _profile.name);
    _showEditBottomSheet(
      title: isIndonesian ? 'Ubah Nama' : 'Edit Name',
      label: isIndonesian ? 'Nama Lengkap' : 'Full Name',
      controller: controller,
      onSave: (val) async {
        if (val.trim().isNotEmpty) {
          final updated = _profile.copyWith(name: val.trim());
          setState(() => _profile = updated);
          await AuthService().updateProfile(updated);
          widget.onProfileUpdated(updated);
        }
      },
    );
  }

  void _editEmail() {
    HapticFeedback.lightImpact();
    final isIndonesian = LocaleService().isIndonesian;
    final controller = TextEditingController(text: _profile.email);
    _showEditBottomSheet(
      title: isIndonesian ? 'Ubah Email' : 'Edit Email',
      label: isIndonesian ? 'Alamat Email' : 'Email Address',
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      onSave: (val) async {
        if (val.trim().isNotEmpty) {
          final updated = _profile.copyWith(email: val.trim());
          setState(() => _profile = updated);
          await AuthService().updateProfile(updated);
          widget.onProfileUpdated(updated);
        }
      },
    );
  }

  void _editPassword() {
    HapticFeedback.lightImpact();
    final isIndonesian = LocaleService().isIndonesian;
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        final bottomInset = mediaQuery.viewInsets.bottom;
        final bottomNavPadding = mediaQuery.padding.bottom;

        return StatefulBuilder(
          builder: (modalCtx, setModalState) => Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: math.max(bottomNavPadding, 24.0) + bottomInset + 16.0,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                // Top Drag Handle Pill
                Center(
                  child: Container(
                    width: 48,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Headline Title
                Text(
                  isIndonesian ? 'Ubah Kata Sandi' : 'Change Password',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),

                const SizedBox(height: 20),

                // 1. Current Password Field
                _buildPasswordField(
                  controller: currentPassController,
                  obscureText: obscureCurrent,
                  hint: isIndonesian ? 'Kata sandi saat ini' : 'Current password',
                  onToggleObscure: () {
                    setModalState(() => obscureCurrent = !obscureCurrent);
                  },
                ),

                const SizedBox(height: 12),

                // 2. New Password Field
                _buildPasswordField(
                  controller: newPassController,
                  obscureText: obscureNew,
                  hint: isIndonesian ? 'Kata sandi baru' : 'New password',
                  onToggleObscure: () {
                    setModalState(() => obscureNew = !obscureNew);
                  },
                ),

                const SizedBox(height: 12),

                // 3. Confirm New Password Field
                _buildPasswordField(
                  controller: confirmPassController,
                  obscureText: obscureConfirm,
                  hint: isIndonesian ? 'Konfirmasi kata sandi' : 'Confirm password',
                  onToggleObscure: () {
                    setModalState(() => obscureConfirm = !obscureConfirm);
                  },
                ),

                const SizedBox(height: 14),

                // Helper Note Text
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isIndonesian
                        ? 'Kata sandi minimal harus 8 karakter dengan kombinasi huruf, angka, dan simbol.'
                        : 'Your password must be at least 8 characters long. Use a mix of letters, numbers, and symbols.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                      height: 1.4,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Save Password Pink Pill Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      final newPass = newPassController.text.trim();
                      final confirmPass = confirmPassController.text.trim();
                      if (newPass.isNotEmpty) {
                        if (newPass != confirmPass) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isIndonesian
                                    ? 'Konfirmasi kata sandi tidak cocok.'
                                    : 'Passwords do not match.',
                              ),
                              backgroundColor: const Color(0xFFEF4444),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          );
                          return;
                        }
                        await AuthService().updateProfile(_profile, newPassword: newPass);
                      }
                      if (modalCtx.mounted) Navigator.pop(modalCtx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isIndonesian
                                  ? 'Kata sandi berhasil diperbarui!'
                                  : 'Password updated successfully!',
                            ),
                            backgroundColor: const Color(0xFF1E293B),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE500AC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isIndonesian ? 'Simpan Kata Sandi' : 'Save Password',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  Widget _buildPasswordField({
    required TextEditingController controller,
    required bool obscureText,
    String hint = '••••••••',
    required VoidCallback onToggleObscure,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: const TextStyle(
          fontSize: 14.5,
          color: Color(0xFF1E293B),
          letterSpacing: 1.5,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: Color(0xFFCBD5E1),
            letterSpacing: 1.5,
            fontSize: 13.5,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          border: InputBorder.none,
          suffixIcon: IconButton(
            icon: Icon(
              obscureText ? LucideIcons.eye : LucideIcons.eyeOff,
              size: 19,
              color: const Color(0xFF94A3B8),
            ),
            onPressed: onToggleObscure,
          ),
        ),
      ),
    );
  }

  void _editPhoneNumber() {
    HapticFeedback.lightImpact();
    final isIndonesian = LocaleService().isIndonesian;
    final controller = TextEditingController(text: _phoneNumber);
    _showEditBottomSheet(
      title: isIndonesian ? 'Ubah Nomor Telepon' : 'Edit Phone Number',
      label: isIndonesian ? 'Nomor Telepon' : 'Phone Number',
      controller: controller,
      keyboardType: TextInputType.phone,
      onSave: (val) async {
        if (val.trim().isNotEmpty) {
          final updated = _profile.copyWith(phoneNumber: val.trim());
          setState(() {
            _phoneNumber = val.trim();
            _profile = updated;
          });
          await AuthService().updateProfile(updated);
          widget.onProfileUpdated(updated);
        }
      },
    );
  }

  void _confirmCloseAccount() {
    HapticFeedback.heavyImpact();
    final isIndonesian = LocaleService().isIndonesian;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        title: Text(
          isIndonesian ? 'Tutup Akun?' : 'Close Account?',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: Color(0xFF1E293B),
          ),
        ),
        content: Text(
          isIndonesian
              ? 'Apakah Anda yakin ingin menutup akun Anda? Tindakan ini tidak dapat dibatalkan dan seluruh riwayat chat akan dihapus.'
              : 'Are you sure you want to close your account? This action is irreversible and all your personalized settings and chats will be deleted.',
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              LocaleService.tr('cancel'),
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await StorageService().logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Text(
              isIndonesian ? 'Tutup Akun' : 'Close Account',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditBottomSheet({
    required String title,
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    required Function(String value) onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        final bottomInset = mediaQuery.viewInsets.bottom;
        final bottomNavPadding = mediaQuery.padding.bottom;

        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: math.max(bottomNavPadding, 24.0) + bottomInset + 16.0,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top Drag Handle Pill
                Center(
                  child: Container(
                    width: 48,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Headline Title
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),

                const SizedBox(height: 20),

                // Lightweight Input Container
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFF1F5F9),
                      width: 1.2,
                    ),
                  ),
                  child: TextField(
                    controller: controller,
                    keyboardType: keyboardType ?? TextInputType.text,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: label,
                      hintStyle: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 13.5,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Save Button (Lightweight & Smooth)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      onSave(controller.text);
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE500AC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      LocaleService.tr('save'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatarImageWidget({
    required double size,
    required double fontSize,
  }) {
    final avatar = _profile.avatarUrl;
    final displayName = _profile.name.isNotEmpty ? _profile.name : 'User';

    Widget buildInitial() {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE500AC), Color(0xFF9333EA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Text(
            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
            style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    if (avatar != null && avatar.isNotEmpty) {
      if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
        return Image.network(
          avatar,
          fit: BoxFit.cover,
          width: size,
          height: size,
          errorBuilder: (context, error, stackTrace) => buildInitial(),
        );
      } else {
        final file = File(avatar);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: BoxFit.cover,
            width: size,
            height: size,
            errorBuilder: (context, error, stackTrace) => buildInitial(),
          );
        }
      }
    }

    return Image.asset(
      'assets/images/user_avatar.jpg',
      fit: BoxFit.cover,
      width: size,
      height: size,
      errorBuilder: (context, error, stackTrace) => buildInitial(),
    );
  }

  Future<void> _handlePickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked != null) {
        final updated = _profile.copyWith(avatarUrl: picked.path);
        setState(() => _profile = updated);
        await AuthService().updateProfile(updated);
        widget.onProfileUpdated(updated);
        final isIndonesian = LocaleService().isIndonesian;
        _showActionToast(
          isIndonesian ? 'Foto profil berhasil diperbarui' : 'Profile photo updated',
        );
      }
    } catch (e) {
      final isIndonesian = LocaleService().isIndonesian;
      _showActionToast(
        isIndonesian ? 'Gagal mengakses gambar: $e' : 'Failed to access image: $e',
      );
    }
  }

  Future<void> _handlePickFile() async {
    try {
      final result = await FilePickerPlatform.instance.pickFiles(
        type: FileType.image,
      );
      if (result.isNotEmpty && result.first.path != null) {
        final path = result.first.path!;
        final updated = _profile.copyWith(avatarUrl: path);
        setState(() => _profile = updated);
        await AuthService().updateProfile(updated);
        widget.onProfileUpdated(updated);
        final isIndonesian = LocaleService().isIndonesian;
        _showActionToast(
          isIndonesian ? 'Foto profil berhasil diperbarui' : 'Profile photo updated',
        );
      }
    } catch (e) {
      final isIndonesian = LocaleService().isIndonesian;
      _showActionToast(
        isIndonesian ? 'Gagal memilih berkas: $e' : 'Failed to pick file: $e',
      );
    }
  }

  Future<void> _handleDeletePhoto() async {
    final updated = _profile.copyWith(clearAvatar: true);
    setState(() => _profile = updated);
    await AuthService().updateProfile(updated);
    widget.onProfileUpdated(updated);
    final isIndonesian = LocaleService().isIndonesian;
    _showActionToast(
      isIndonesian ? 'Foto profil dihapus' : 'Photo deleted',
    );
  }

  void _pickAvatar() {
    HapticFeedback.lightImpact();
    final isIndonesian = LocaleService().isIndonesian;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        final bottomNavPadding = mediaQuery.padding.bottom;

        return Container(
          padding: EdgeInsets.only(
            top: 16,
            bottom: math.max(bottomNavPadding, 24.0) + 16.0,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              // Drag Handle Pill
              Center(
                child: Container(
                  width: 48,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Centered Avatar Preview
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF1F5F9), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: _buildAvatarImageWidget(size: 78, fontSize: 30),
                ),
              ),

              const SizedBox(height: 18),

              // 1. Take Photo
              _buildAvatarOptionItem(
                iconWidget: const CameraCustomIcon(
                  size: 21,
                  color: Color(0xFF1E293B),
                ),
                label: isIndonesian ? 'Ambil Foto' : 'Take Photo',
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handlePickImage(ImageSource.camera);
                },
              ),
              _buildAvatarDivider(),

              // 2. Photo Library
              _buildAvatarOptionItem(
                iconWidget: const PhotoLibraryCustomIcon(
                  size: 21,
                  color: Color(0xFF1E293B),
                ),
                label: isIndonesian ? 'Galeri Foto' : 'Photo Library',
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handlePickImage(ImageSource.gallery);
                },
              ),
              _buildAvatarDivider(),

              // 3. File
              _buildAvatarOptionItem(
                iconWidget: const FileCustomIcon(
                  size: 21,
                  color: Color(0xFF1E293B),
                ),
                label: isIndonesian ? 'Pilih Berkas' : 'File',
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handlePickFile();
                },
              ),
              _buildAvatarDivider(),

              // 4. Delete Photo (Red)
              _buildAvatarOptionItem(
                iconWidget: const TrashCustomIcon(
                  size: 21,
                  color: Color(0xFFF43F5E),
                ),
                label: isIndonesian ? 'Hapus Foto Profil' : 'Delete Photo',
                textColor: const Color(0xFFF43F5E),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handleDeletePhoto();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

  void _showActionToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _buildAvatarOptionItem({
    Widget? iconWidget,
    IconData? icon,
    required String label,
    Color? textColor,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          child: Row(
            children: [
              iconWidget ??
                  Icon(
                    icon ?? LucideIcons.camera,
                    size: 21,
                    color: iconColor ?? const Color(0xFF1E293B),
                  ),
              const SizedBox(width: 16),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor ?? const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Color(0xFFF8FAFC),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final displayName =
        _profile.name.isNotEmpty ? _profile.name : 'User';
    final displayEmail =
        _profile.email.isNotEmpty ? _profile.email : 'user@chatai.com';

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
        final isIndonesian = LocaleService().isIndonesian;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarContrastEnforced: true,
          ),
          child: Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              top: false,
              bottom: true,
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top spacing
                    SizedBox(height: math.max(topPadding, 16.0) + 12.0),

                    // Fixed Top Navigation Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Back Button
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(12),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                LucideIcons.chevronLeft,
                                size: 24,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),

                          // Title
                          Text(
                            LocaleService.tr('edit_profile_title'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              letterSpacing: -0.2,
                            ),
                          ),

                          // Right Dot Options Button
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.lightImpact();
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFF1F5F9),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    LucideIcons.ellipsis,
                                    size: 18,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Scrollable Content
                    Expanded(
                      child: SingleChildScrollView(
                        clipBehavior: Clip.hardEdge,
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),

                            // Large Circular Avatar with Camera Badge
                            Center(
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // Avatar
                                  Container(
                                    width: 116,
                                    height: 116,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFF1F5F9),
                                        width: 3,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.06),
                                          blurRadius: 16,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: _buildAvatarImageWidget(
                                        size: 116,
                                        fontSize: 44,
                                      ),
                                    ),
                                  ),

                                  // Camera Button Badge
                                  Positioned(
                                    bottom: 2,
                                    right: 2,
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: _pickAvatar,
                                        borderRadius: BorderRadius.circular(18),
                                        child: Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE500AC),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFFE500AC)
                                                    .withValues(alpha: 0.35),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: const Center(
                                            child: CameraCustomIcon(
                                              size: 15,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                                .animate()
                                .scale(duration: 400.ms, curve: Curves.easeOutCubic)
                                .fadeIn(duration: 350.ms),

                            const SizedBox(height: 32),

                            // 1. PERSONAL INFORMATION Section
                            _buildSectionTitle(isIndonesian ? 'INFORMASI PRIBADI' : 'PERSONAL INFORMATION')
                                .animate()
                                .fadeIn(delay: 100.ms, duration: 400.ms),
                            const SizedBox(height: 6),

                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.025),
                                    blurRadius: 14,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  _buildRowItem(
                                    title: isIndonesian ? 'Nama Lengkap' : 'Full Name',
                                    value: displayName,
                                    onTap: _editName,
                                  ),
                                  _buildDivider(),
                                  _buildRowItem(
                                    title: isIndonesian ? 'Alamat Email' : 'Email Address',
                                    value: displayEmail,
                                    onTap: _editEmail,
                                  ),
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(delay: 200.ms, duration: 500.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            const SizedBox(height: 20),

                            // 2. ACCOUNT Section
                            _buildSectionTitle(isIndonesian ? 'AKUN' : 'ACCOUNT')
                                .animate()
                                .fadeIn(delay: 300.ms, duration: 400.ms),
                            const SizedBox(height: 6),

                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.025),
                                    blurRadius: 14,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  _buildRowItem(
                                    title: isIndonesian ? 'Kata Sandi' : 'Password',
                                    value: '••••••••',
                                    onTap: _editPassword,
                                  ),
                                  _buildDivider(),
                                  _buildRowItem(
                                    title: isIndonesian ? 'Nomor Telepon' : 'Phone Number',
                                    value: _phoneNumber,
                                    onTap: _editPhoneNumber,
                                  ),
                                  _buildDivider(),
                                  _buildRowItem(
                                    title: isIndonesian ? 'Tutup Akun Saya' : 'Close My Account',
                                    value: '',
                                    titleColor: const Color(0xFFF43F5E),
                                    onTap: _confirmCloseAccount,
                                  ),
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(delay: 400.ms, duration: 500.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF94A3B8),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildRowItem({
    required String title,
    required String value,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: titleColor ?? const Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              if (value.isNotEmpty) ...[
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: titleColor ?? const Color(0xFFCBD5E1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Color(0xFFF8FAFC),
      ),
    );
  }
}
