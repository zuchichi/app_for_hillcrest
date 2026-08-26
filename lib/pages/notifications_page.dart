import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import 'package:intl/intl.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final AuthService _authService = AuthService();
  bool _isAdmin = false;
  String _currentId = '';
  StreamSubscription? _userSub;

  @override
  void initState() {
    super.initState();
    _currentId = _authService.currentUser?.id ?? '';
    _userSub = _authService.userModelStream.listen((user) {
      if (mounted && user != null) {
        setState(() {
          _isAdmin = user.isAdmin;
        });
      }
    });
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client
            .from('broadcasts')
            .stream(primaryKey: ['id'])
            .order('timestamp', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final now = DateTime.now();
          final weekAgo = now.subtract(const Duration(days: 7));
          final thirtyDaysAgo = now.subtract(const Duration(days: 30));

          final thisWeek = <Map<String, dynamic>>[];
          final thisMonth = <Map<String, dynamic>>[];
          final archive = <Map<String, dynamic>>[];

          for (var data in snapshot.data!) {
            final targetUid = data['target_uid'];
            final isAdminOnly = data['is_admin_only'] ?? false;

            // Visibility filter
            bool isMe = (targetUid != null && targetUid == _currentId);
            bool isGlobal = (targetUid == null);
            bool canSeeAdmin = isAdminOnly && (_isAdmin || isMe);
            bool canSeeRegular = !isAdminOnly && (isGlobal || isMe);

            if (!(canSeeAdmin || canSeeRegular)) continue;

            final date = DateTime.parse(data['timestamp']);
            if (date.isAfter(weekAgo)) {
              thisWeek.add(data);
            } else if (date.isAfter(thirtyDaysAgo)) {
              thisMonth.add(data);
            } else {
              archive.add(data);
            }
          }

          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 800));
            },
            color: AppTheme.primaryGreen,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                if (thisWeek.isNotEmpty) ...[
                  _buildSectionHeader('This Week'),
                  _buildNotificationList(thisWeek),
                ],
                if (thisMonth.isNotEmpty) ...[
                  _buildSectionHeader('Earlier this Month'),
                  _buildNotificationList(thisMonth),
                ],
                if (archive.isNotEmpty) ...[
                  _buildSectionHeader('Archive (Older than 30 days)'),
                  _buildNotificationList(archive),
                ],
                const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Colors.grey[600],
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  void _showDetailDialog(BuildContext context, String title, String message, String timeStr) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Image.asset('lib/assets/hillcrest-logo.png', width: 30, height: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  Text(
                    timeStr,
                    style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            message,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(List<Map<String, dynamic>> items) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final data = items[index];
            
            final String rawTitle = data['title'] ?? 'Announcement';
            final String rawMessage = data['message'] ?? '';
            
            String title = rawTitle;
            String message = rawMessage;

            if (rawTitle.contains('|')) {
               title = rawTitle.split('|')[0];
               if (title == 'ride_community_update_title') title = 'Ride Community Update';
               if (title == 'your_ride_is_ready_title') title = 'Your Ride is Ready!';
               if (title == 'driver_update_cancelled_title') title = 'Driver Update: Cancelled';
            } else {
               if (title == 'announcement_label') title = 'Announcement';
            }

            if (rawMessage.contains('|')) {
               final parts = rawMessage.split('|');
               final key = parts[0];
               final paramsStr = parts[1];
               final Map<String, String> params = {};
               for (var pair in paramsStr.split(';')) {
                 if (pair.contains(':')) {
                   final p = pair.split(':');
                   params[p[0]] = p[1];
                 }
               }
               
               if (key == 'ride_community_update_msg') {
                 message = 'Good news! The ride for ${params['participant']} on ${params['date']} has been claimed by a volunteer driver.';
               } else if (key == 'your_ride_is_ready_msg') {
                 message = 'Your ride request for ${params['date']} has been accepted by ${params['driver']}. They will contact you at ${params['phone']}.';
               } else if (key == 'driver_withdrawn_msg') {
                 message = 'Sorry, the driver who accepted your ride on ${params['date']} has cancelled. Your request is now back to pending.';
               }
            }

            final date = DateTime.parse(data['timestamp']);
            final timeStr = DateFormat('MMM d, h:mm a').format(date);

            return GestureDetector(
              onTap: () => _showDetailDialog(context, title, message, timeStr),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeStr,
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }
}
