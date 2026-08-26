import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';

class EditUserPage extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> userData;

  const EditUserPage({super.key, required this.uid, required this.userData});

  @override
  State<EditUserPage> createState() => _EditUserPageState();
}

class _EditUserPageState extends State<EditUserPage> {
  late bool _isAdmin;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.userData['is_admin'] ?? widget.userData['isAdmin'] ?? false;
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);
    await Supabase.instance.client.from('profiles').update({
      'is_admin': _isAdmin,
    }).eq('id', widget.uid);
    setState(() => _isSaving = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User updated successfully')),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _handleDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: const Text('Are you sure you want to delete this user? This action only removes their data from Firestore.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );

    if (confirm == true) {
      await Supabase.instance.client.from('profiles').delete().eq('id', widget.uid);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Edit User'), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.userData['full_name'] ?? widget.userData['fullName'] ?? 'No Name', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text(widget.userData['email'] ?? 'No Email', style: const TextStyle(color: Colors.black45)),
                const SizedBox(height: 24),
                SwitchListTile(
                  title: const Text('Admin Privileges', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: _isAdmin,
                  activeColor: AppTheme.primaryGreen,
                  onChanged: (v) => setState(() => _isAdmin = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _handleSave,
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _handleDelete,
            child: const Text('Delete User Data', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
