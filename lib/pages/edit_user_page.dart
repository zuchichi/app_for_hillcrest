import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../data/translations.dart';

class EditUserPage extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String userId;

  const EditUserPage({super.key, required this.userData, required this.userId});

  @override
  State<EditUserPage> createState() => _EditUserPageState();
}

class _EditUserPageState extends State<EditUserPage> {
  late bool isAdmin;
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    isAdmin = widget.userData['isAdmin'] ?? false;
    _nameController = TextEditingController(text: widget.userData['fullName']);
    _emailController = TextEditingController(text: widget.userData['email']);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _updateUser() async {
    await _db.collection('users').doc(widget.userId).update({
      'fullName': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'isAdmin': isAdmin,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(TranslationService.translate('user_updated_success'))),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _deleteUser() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(TranslationService.translate('delete_user_title')),
        content: Text(TranslationService.translate('delete_user_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(TranslationService.translate('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(TranslationService.translate('delete_btn'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _db.collection('users').doc(widget.userId).delete();
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(TranslationService.translate('edit_user_title'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    _buildTextField(_nameController, TranslationService.translate('full_name'), Icons.person_outline),
                    const SizedBox(height: 20),
                    _buildTextField(_emailController, TranslationService.translate('email_address'), Icons.email_outlined),
                    const SizedBox(height: 20),
                    SwitchListTile(
                      title: Text(TranslationService.translate('admin_privileges'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      value: isAdmin,
                      onChanged: (val) => setState(() => isAdmin = val),
                      activeColor: AppTheme.primaryGreen,
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _updateUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(TranslationService.translate('save_changes'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: _deleteUser,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent, width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(TranslationService.translate('delete_user_title'), style: const TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black38)),
          TextField(
            controller: controller,
            decoration: InputDecoration(prefixIcon: Icon(icon, color: AppTheme.primaryGreen), border: InputBorder.none),
          ),
        ],
      ),
    );
  }
}
