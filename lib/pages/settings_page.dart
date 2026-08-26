import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'account_details_page.dart';
import 'change_password_page.dart';
import 'intro_page.dart';
import 'manage_users_page.dart';
import 'app_stats_page.dart';
import 'broadcast_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final AuthService _authService = AuthService();

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Account',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text('Are you sure you want to delete your account? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showPasswordPrompt();
            },
            child: const Text(
              'Yes, Delete',
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showPasswordPrompt() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Confirm Identity',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please enter your password to confirm account deletion.'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(
                hintText: 'Password',
                filled: true,
                fillColor: AppTheme.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          TextButton(
            onPressed: () async {
              final password = controller.text;
              if (password.isEmpty) return;

              final error = await _authService.deleteAccount(password);
              if (mounted) {
                Navigator.pop(context);
                if (error == null) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const IntroPage()),
                    (route) => false,
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error)),
                  );
                }
              }
            },
            child: const Text(
              'Confirm',
              style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _authService.userModelStream,
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        final bool isAdmin = user?.isAdmin ?? false;

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Settings',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    children: [
                      if (isAdmin) ...[
                        _buildSectionHeader('Admin Options'),
                        _buildSettingsCard(
                          items: [
                            _buildSettingsItem(
                              icon: Icons.people_outline_rounded,
                              title: 'Manage Users',
                              subtitle: 'View and edit all registered accounts',
                              iconColor: Colors.teal,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ManageUsersPage()),
                              ),
                            ),
                            _buildSettingsItem(
                              icon: Icons.analytics_outlined,
                              title: 'App Statistics',
                              subtitle: 'Monitor ride requests and system usage',
                              iconColor: Colors.indigo,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AppStatsPage()),
                              ),
                            ),
                            _buildSettingsItem(
                              icon: Icons.campaign_outlined,
                              title: 'Broadcast Announcement',
                              subtitle: 'Send a notification to all users',
                              iconColor: Colors.pinkAccent,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const BroadcastPage()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                      _buildSectionHeader('Account Settings'),
                      _buildSettingsCard(
                        items: [
                          _buildSettingsItem(
                            icon: Icons.person_outline_rounded,
                            title: 'Account Details',
                            subtitle: 'Change your name and profile details',
                            iconColor: Colors.blueAccent,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AccountDetailsPage()),
                            ),
                          ),
                          _buildSettingsItem(
                            icon: Icons.lock_outline_rounded,
                            title: 'Change Password',
                            subtitle: 'Update account password securely',
                            iconColor: Colors.orangeAccent,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildSectionHeader('Preferences'),
                      _buildSettingsCard(
                        items: [
                          _buildSettingsItem(
                            icon: Icons.notifications_none_rounded,
                            title: 'Notifications',
                            subtitle: 'Choose how ride updates are delivered',
                            iconColor: AppTheme.primaryGreen,
                            trailing: Switch(
                              value: true,
                              onChanged: (val) {},
                              activeColor: AppTheme.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildSectionHeader('Danger Zone'),
                      _buildSettingsCard(
                        items: [
                          _buildSettingsItem(
                            icon: Icons.delete_outline_rounded,
                            title: 'Delete Account',
                            subtitle: 'Permanently delete this account',
                            iconColor: Colors.redAccent,
                            titleColor: Colors.redAccent,
                            onTap: _showDeleteDialog,
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
                      const Center(
                        child: Text(
                          'App Version 1.0.0',
                          style: TextStyle(
                            color: Colors.black26,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Developed by Uchechi Ejiogu and Soham Patel',
                          style: TextStyle(
                            color: Colors.black26,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryGreen.withValues(alpha: 0.7),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> items}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: items,
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    Color? titleColor,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: titleColor ?? Colors.black87,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 13,
          color: Colors.black45,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: Colors.black26),
      onTap: onTap,
    );
  }
}
