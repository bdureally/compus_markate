import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';
import 'package:campus_marketplace/core/theme/theme_provider.dart';
import 'package:campus_marketplace/core/services/cloudinary_service.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditProfile(context, ref),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _ProfileAvatar(),
            const SizedBox(height: 12),
            Text(user?.name ?? 'User',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(user?.email ?? '',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF1A237E).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(user?.role.name.toUpperCase() ?? '',
                  style: const TextStyle(
                      color: Color(0xFF1A237E), fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            const SizedBox(height: 32),
            _buildSection(context, ref, 'Account', [
              _MenuItem(Icons.person_outline, 'Edit Profile',
                  subtitle: user?.name, onTap: () => _showEditProfile(context, ref)),
              _MenuItem(Icons.school_outlined, 'University',
                  subtitle: user?.university?.isNotEmpty == true ? user!.university : 'Not set',
                  onTap: () => _showEditProfile(context, ref)),
              _MenuItem(Icons.phone_outlined, 'Phone',
                  subtitle: user?.phone?.isNotEmpty == true ? user!.phone : 'Not set',
                  onTap: () => _showEditProfile(context, ref)),
            ]),
            const SizedBox(height: 16),
            _buildSection(context, ref, 'Preferences', [
              _ThemeToggle(),
              _MenuItem(Icons.notifications_none, 'Notifications'),
            ]),
            const SizedBox(height: 16),
            _buildSection(context, ref, 'Support', [
              _MenuItem(Icons.help_outline, 'Help & Support'),
              _MenuItem(Icons.info_outline, 'About'),
            ]),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[50],
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                minimumSize: const Size(double.infinity, 52),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Campus Marketplace v1.0.0',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, WidgetRef ref, String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
        ),
        Card(
          child: Column(
            children: items.asMap().entries.map((e) => Column(
                  children: [
                    e.value,
                    if (e.key < items.length - 1) const Divider(height: 1, indent: 56),
                  ],
                )).toList(),
          ),
        ),
      ],
    );
  }

  void _showEditProfile(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _EditProfileSheet(),
    );
  }
}

// ── Avatar with working image picker ──────────────────────────────────────────
class _ProfileAvatar extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends ConsumerState<_ProfileAvatar> {
  bool _uploading = false;
  Uint8List? _previewBytes;

  Future<void> _pickAndUpload() async {
    setState(() => _uploading = true);
    try {
      final picked = await CloudinaryService.pickImage();
      if (picked == null) { setState(() => _uploading = false); return; }
      final (bytes, name) = picked;
      setState(() => _previewBytes = bytes);

      final url = await CloudinaryService.uploadBytes(
          bytes, name, folder: 'campus_marketplace/profiles');

      // Save to backend DB
      await ApiService.updateProfile(profileImage: url);
      // Update local auth state
      ref.read(authProvider.notifier).updateProfile(profileImage: url);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      // Revert preview on failure
      setState(() => _previewBytes = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final initial = (user?.name ?? 'U').substring(0, 1).toUpperCase();

    return Stack(
      children: [
        CircleAvatar(
          radius: 56,
          backgroundColor: const Color(0xFF1A237E),
          backgroundImage: _previewBytes != null
              ? MemoryImage(_previewBytes!) as ImageProvider
              : (user?.profileImage != null && user!.profileImage!.isNotEmpty
                  ? NetworkImage(user.profileImage!)
                  : null),
          child: (_previewBytes == null &&
                  (user?.profileImage == null || user!.profileImage!.isEmpty))
              ? Text(initial,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold))
              : null,
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: GestureDetector(
            onTap: _uploading ? null : _pickAndUpload,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                  color: Color(0xFF1A237E), shape: BoxShape.circle),
              child: _uploading
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Edit profile bottom sheet ──────────────────────────────────────────────────
class _EditProfileSheet extends ConsumerStatefulWidget {
  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _uniCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = ref.read(authProvider);
    _nameCtrl = TextEditingController(text: u?.name ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    _uniCtrl = TextEditingController(text: u?.university ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _uniCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiService.updateProfile(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        universityName: _uniCtrl.text.trim(),
      );
      ref.read(authProvider.notifier).updateProfile(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        university: _uniCtrl.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Edit Profile',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phoneCtrl,
            decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined)),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _uniCtrl,
            decoration: const InputDecoration(labelText: 'University', prefixIcon: Icon(Icons.school_outlined)),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            child: _saving
                ? const SizedBox(height: 20, width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  const _MenuItem(this.icon, this.title, {this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF1A237E)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
      subtitle: subtitle != null ? Text(subtitle!, style: const TextStyle(fontSize: 12)) : null,
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
      onTap: onTap ?? () {},
    );
  }
}

class _ThemeToggle extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Icon(isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          color: const Color(0xFF1A237E)),
      title: const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
      subtitle: Text(isDark ? 'Dark Mode' : 'Light Mode', style: const TextStyle(fontSize: 12)),
      trailing: Switch(
        value: isDark,
        onChanged: (_) => ref.read(themeProvider.notifier).toggleTheme(),
      ),
    );
  }
}
