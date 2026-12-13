import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/local_account.dart';
import '../models/registration_data.dart';
import '../services/account_repository.dart';
import 'admin/admin_document_verification_screen.dart';
import 'admin/admin_profile_screen.dart';
import 'admin/admin_user_management_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'manage_roles_screen.dart';

class ProfileScreen extends StatefulWidget {
  final LocalAccount account;
  final AccountRepository repository;
  final Function(LocalAccount)? onAccountUpdated;

  const ProfileScreen({
    super.key,
    required this.account,
    required this.repository,
    this.onAccountUpdated,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late LocalAccount _currentAccount;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _currentAccount = widget.account;
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 75,
    );

    if (image == null) return;

    setState(() => _isUploading = true);

    try {
      final updated = await widget.repository.uploadAvatar(
        accountId: _currentAccount.id,
        filePath: image.path,
      );

      setState(() {
        _currentAccount = updated;
      });

      widget.onAccountUpdated?.call(updated);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload image: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _currentAccount.isAdmin;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F6),
      appBar: AppBar(
        title: Text('Profile', style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF152C22),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profile',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                    account: _currentAccount,
                    repository: widget.repository,
                    onAccountUpdated: (updated) {
                      setState(() {
                        _currentAccount = updated;
                      });
                      widget.onAccountUpdated?.call(updated);
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 32),
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFEEF5EF),
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(60),
                      child: _currentAccount.avatarUrl != null
                          ? Image.network(
                              _currentAccount.avatarUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _buildPlaceholder(),
                            )
                          : _buildPlaceholder(),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: _isUploading ? null : _pickAndUploadImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF184938),
                          shape: BoxShape.circle,
                        ),
                        child: _isUploading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _currentAccount.fullName.isNotEmpty ? _currentAccount.fullName : 'Marcus Chen',
              style: GoogleFonts.manrope(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF152C22),
              ),
            ),
            Text(
              '@${_currentAccount.username}',
              style: GoogleFonts.inter(
                fontSize: 16,
                color: const Color(0xFF5E7065),
              ),
            ),
            const SizedBox(height: 12),

            // Role badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _currentAccount.hasRole(AccountRole.fitter)
                    ? 'Bike Fitter ✓'
                    : _currentAccount.defaultRole.shortLabel,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1D5C3A),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Main Actions Menu Card
            _buildActionMenuCard(isAdmin),
            const SizedBox(height: 20),

            _buildInfoCard(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Text(
        _currentAccount.fullName.isNotEmpty ? _currentAccount.fullName[0].toUpperCase() : 'M',
        style: GoogleFonts.manrope(
          fontSize: 40,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF184938),
        ),
      ),
    );
  }

  Widget _buildActionMenuCard(bool isAdmin) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5EBE6)),
      ),
      child: Column(
        children: [
          _buildMenuRow(
            icon: Icons.person_outline_rounded,
            title: 'Edit Profile',
            subtitle: 'Update profile details and fitting specialty',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                    account: _currentAccount,
                    repository: widget.repository,
                    onAccountUpdated: (updated) {
                      setState(() {
                        _currentAccount = updated;
                      });
                      widget.onAccountUpdated?.call(updated);
                    },
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, indent: 56, endIndent: 20),
          _buildMenuRow(
            icon: Icons.manage_accounts_outlined,
            title: 'Manage Roles',
            subtitle: 'Switch role or apply as Bike Fitter',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManageRolesScreen(
                    account: _currentAccount,
                    repository: widget.repository,
                    onAccountUpdated: (updated) {
                      setState(() {
                        _currentAccount = updated;
                      });
                      widget.onAccountUpdated?.call(updated);
                    },
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, indent: 56, endIndent: 20),
          _buildMenuRow(
            icon: Icons.lock_outline_rounded,
            title: 'Change Password',
            subtitle: 'Update and secure your account password',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChangePasswordScreen(
                    account: _currentAccount,
                    repository: widget.repository,
                  ),
                ),
              );
            },
          ),

          // Admin Tools Section
          const Divider(height: 1),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: const Color(0xFFF9FAFB),
            child: Text(
              'ADMIN TOOLS',
              style: GoogleFonts.manrope(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1D5C3A),
                letterSpacing: 0.5,
              ),
            ),
          ),
          const Divider(height: 1),
          _buildMenuRow(
            icon: Icons.verified_user_outlined,
            title: 'Document Verification',
            subtitle: 'Review & approve submitted fitter credentials',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminDocumentVerificationScreen(
                    adminAccount: _currentAccount,
                    repository: widget.repository,
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, indent: 56, endIndent: 20),
          _buildMenuRow(
            icon: Icons.people_outline_rounded,
            title: 'User Management',
            subtitle: 'Manage active users, roles and account status',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminUserManagementScreen(
                    repository: widget.repository,
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, indent: 56, endIndent: 20),
          _buildMenuRow(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Admin Profile',
            subtitle: 'Manage admin profile and department details',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminProfileScreen(
                    adminAccount: _currentAccount,
                    repository: widget.repository,
                    onAccountUpdated: (updated) {
                      setState(() {
                        _currentAccount = updated;
                      });
                      widget.onAccountUpdated?.call(updated);
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF1D5C3A), size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF152C22),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF9CA3AF),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5EBE6)),
      ),
      child: Column(
        children: [
          _buildInfoRow(Icons.email_outlined, 'Email', _currentAccount.email),
          const Divider(height: 32),
          _buildInfoRow(Icons.phone_outlined, 'Mobile', _currentAccount.mobileNumber),
          const Divider(height: 32),
          _buildInfoRow(Icons.person_outline, 'Gender', _currentAccount.gender),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF8A998E), size: 22),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: const Color(0xFF8A998E),
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 15,
                color: const Color(0xFF152C22),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
