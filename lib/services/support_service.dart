import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class SupportService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> sendFeedback({
    required String message,
    required String recipientEmail,
    XFile? attachment,
    required String type, // 'support' or 'dev'
  }) async {
    final user = _supabase.auth.currentUser;
    String? attachmentUrl;

    if (attachment != null) {
      final file = File(attachment.path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${attachment.name}';
      final path = 'support_attachments/$fileName';
      
      // Assumes a bucket named 'support' exists in Supabase Storage
      await _supabase.storage.from('support').upload(path, file);
      attachmentUrl = _supabase.storage.from('support').getPublicUrl(path);
    }

    await _supabase.from('support_tickets').insert({
      'message': message,
      'sender_email': user?.email ?? 'anonymous',
      'sender_uid': user?.id ?? 'anonymous',
      'recipient_email': recipientEmail,
      'type': type,
      'attachment_url': attachmentUrl,
      'status': 'open',
    });
  }
}
