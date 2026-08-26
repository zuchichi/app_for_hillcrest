import 'package:supabase_flutter/supabase_flutter.dart';

class BroadcastService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Send a broadcast message (can be global or targeted)
  Future<String?> sendBroadcast({
    required String title,
    required String message,
    required String senderUid,
    String? targetUid,
    bool isAdminOnly = false,
  }) async {
    try {
      await _supabase.from('broadcasts').insert({
        'title': title,
        'message': message,
        'sender_uid': senderUid,
        'target_uid': targetUid, // null means global broadcast
        'is_admin_only': isAdminOnly,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Stream of latest broadcasts
  Stream<List<Map<String, dynamic>>> get latestBroadcasts {
    return _supabase
        .from('broadcasts')
        .stream(primaryKey: ['id'])
        .order('timestamp', ascending: false)
        .limit(1);
  }
}
