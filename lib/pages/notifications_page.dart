import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../data/translations.dart';
import 'package:intl/intl.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final AuthService _authService = AuthService();
  bool _isAdmin = false;
  String _currentUid = '';
  StreamSubscription? _userSub;

  @override
  void initState() {
    super.initState();
    _currentUid = _authService.currentUser?.uid ?? '';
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
    return ValueListenableBuilder(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Text(
              TranslationService.translate('notifications_title'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 0,
            centerTitle: true,
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('broadcasts')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    TranslationService.translate('no_notifications'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                );
              }

              final now = DateTime.now();
              final weekAgo = now.subtract(const Duration(days: 7));
              final thirtyDaysAgo = now.subtract(const Duration(days: 30));

              final thisWeek = <QueryDocumentSnapshot>[];
              final thisMonth = <QueryDocumentSnapshot>[];
              final archive = <QueryDocumentSnapshot>[];

              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                final timestamp = data['timestamp'] as Timestamp?;
                final targetUid = data['targetUid'];
                final isAdminOnly = data['isAdminOnly'] ?? false;

                // Visibility filter
                bool isMe = (targetUid != null && targetUid == _currentUid);
                bool isGlobal = (targetUid == null);
                bool canSeeAdmin = isAdminOnly && (_isAdmin || isMe);
                bool canSeeRegular = !isAdminOnly && (isGlobal || isMe);

                if (!(canSeeAdmin || canSeeRegular)) continue;

                if (timestamp == null) {
                  thisWeek.add(doc);
                  continue;
                }
                final date = timestamp.toDate();
                if (date.isAfter(weekAgo)) {
                  thisWeek.add(doc);
                } else if (date.isAfter(thirtyDaysAgo)) {
                  thisMonth.add(doc);
                } else {
                  archive.add(doc);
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
                      _buildSectionHeader(TranslationService.translate('this_week')),
                      _buildNotificationList(thisWeek),
                    ],
                    if (thisMonth.isNotEmpty) ...[
                      _buildSectionHeader(TranslationService.translate('earlier_this_month')),
                      _buildNotificationList(thisMonth),
                    ],
                    if (archive.isNotEmpty) ...[
                      _buildSectionHeader(TranslationService.translate('archive_older_30')),
                      _buildNotificationList(archive),
                    ],
                    const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
                  ],
                ),
              );
            },
          ),
        );
      },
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
            child: Text(
              TranslationService.translate('close_btn'),
              style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(List<QueryDocumentSnapshot> docs) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final title = TranslationService.parseAndTranslate(data['title'] ?? 'announcement_label');
            final message = TranslationService.parseAndTranslate(data['message'] ?? '');
            final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
            final timeStr = timestamp != null
                ? DateFormat('MMM d, h:mm a').format(timestamp)
                : '';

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
          childCount: docs.length,
        ),
      ),
    );
  }
}
