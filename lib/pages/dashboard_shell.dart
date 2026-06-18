import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:confetti/confetti.dart';

import '../models/ride_request.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/top_header.dart';
import '../data/translations.dart';
import '../services/ride_service.dart';
import '../services/broadcast_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import 'calendar_page.dart';
import 'home_page.dart';
import 'request_manage_ride_page.dart';
import 'notifications_page.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int currentTab = 1;
  String searchTerm = '';
  final RideService _rideService = RideService();
  final BroadcastService _broadcastService = BroadcastService();
  final AuthService _authService = AuthService();
  String? _lastBroadcastId;
  StreamSubscription? _broadcastSubscription;
  StreamSubscription? _userSubscription;
  bool _isAdmin = false;
  bool _hasShownCatchUp = false;
  final DateTime _sessionStartTime = DateTime.now();
  // Initialize to 10 minutes ago so recent messages show up as unread on login
  DateTime _lastReadTimestamp = DateTime.now().subtract(const Duration(minutes: 10));
  int _unreadCount = 0;
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _listenForUser();
    _listenForBroadcasts();
    _listenForUnreadCount();
  }

  @override
  void dispose() {
    _broadcastSubscription?.cancel();
    _userSubscription?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  void _listenForUser() {
    _userSubscription = _authService.userModelStream.listen((user) {
      if (mounted && user != null) {
        setState(() {
          _isAdmin = user.isAdmin;
        });
      }
    });
  }

  void _listenForUnreadCount() {
    FirebaseFirestore.instance
        .collection('broadcasts')
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        final count = snapshot.docs.where((doc) {
          final data = doc.data();
          final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
          final senderUid = data['senderUid'];
          final currentUid = _authService.currentUser?.uid;
          final isAdminOnly = data['isAdminOnly'] ?? false;
          final targetUid = data['targetUid'];
          
          if (senderUid == currentUid) return false;
          if (timestamp == null) return false;
          
          // Visibility check
          bool isMe = (targetUid != null && targetUid == currentUid);
          bool isGlobal = (targetUid == null);
          bool canSeeAdmin = isAdminOnly && _isAdmin;
          bool canSeeRegular = !isAdminOnly && (isGlobal || isMe);

          if (!(canSeeAdmin || canSeeRegular)) return false;

          return timestamp.isAfter(_lastReadTimestamp);
        }).length;

        setState(() {
          _unreadCount = count;
        });
      }
    });
  }

  void _listenForBroadcasts() {
    _broadcastSubscription = _broadcastService.latestBroadcasts.listen((snapshot) {
      if (!mounted) return;
      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        final data = doc.data() as Map<String, dynamic>;

        final Timestamp? timestamp = data['timestamp'];
        final String? targetUid = data['targetUid'];
        final String? senderUid = data['senderUid'];
        final bool isAdminOnly = data['isAdminOnly'] ?? false;
        final String currentUid = _authService.currentUser?.uid ?? '';
        
        // 1. Freshness Check: Only show if sent recently (within last 5 mins)
        // This allows for account switching/testing on one device.
        if (timestamp != null) {
          final now = DateTime.now();
          final sentAt = timestamp.toDate();
          if (sentAt.isBefore(now.subtract(const Duration(minutes: 5)))) {
            return;
          }
        }

        final bool isSender = (senderUid != null && senderUid == currentUid);
        final bool isPastNotification = timestamp != null && timestamp.toDate().isBefore(_sessionStartTime);

        // 2. Visibility Check:
        bool isMe = (targetUid != null && targetUid == currentUid);
        bool isGlobal = (targetUid == null);
        bool canSeeAdmin = isAdminOnly && _isAdmin;
        bool canSeeRegular = !isAdminOnly && (isGlobal || isMe);
        
        // Special case: Requester of password change can see it even if it's "Admin Only"
        if (isAdminOnly && isMe) canSeeAdmin = true;

        bool shouldShow = canSeeAdmin || canSeeRegular;

        // 3. Catch-up Summary Check
        if (shouldShow && isPastNotification && !isSender) {
          if (!_hasShownCatchUp && _unreadCount > 0) {
            _hasShownCatchUp = true;
            _showBroadcastNotification(
              TranslationService.translate('new_notifications_title'), 
              TranslationService.translate('new_notifications_msg', params: {'count': '$_unreadCount'})
            );
          }
          return;
        }

        // 4. Duplicate Check
        if (shouldShow && doc.id != _lastBroadcastId) {
          _lastBroadcastId = doc.id;
          
          if (isSender) return; // Do not show in-app notification popups for the person who sent it

          final translatedTitle = TranslationService.parseAndTranslate(data['title'] ?? 'announcement_label');
          final translatedMessage = TranslationService.parseAndTranslate(data['message'] ?? '');

          _showBroadcastNotification(translatedTitle, translatedMessage);
          NotificationService.showLocalNotification(translatedTitle, translatedMessage);
        }
      }
    });
  }

  void _showBroadcastNotification(String title, String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Image.asset('lib/assets/hillcrest-logo.png', width: 30, height: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              TranslationService.translate('dismiss'),
              style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  List<RideRequest> _applyFilter(List<RideRequest> allRides) {
    if (searchTerm.trim().isEmpty) {
      return allRides;
    }
    final q = searchTerm.toLowerCase();
    return allRides
        .where(
          (ride) =>
              ride.participantName.toLowerCase().contains(q) ||
              ride.dateLabel.toLowerCase().contains(q) ||
              ride.pickupTime.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RideRequest>>(
      stream: _rideService.ridesStream,
      builder: (context, snapshot) {
        final rides = snapshot.data ?? [];
        final filteredRides = _applyFilter(rides);

        return ValueListenableBuilder(
          valueListenable: TranslationService.currentLanguage,
          builder: (context, lang, _) {
            return Scaffold(
              drawer: const AppDrawer(),
              body: Stack(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        TopHeader(
                          onSearchChanged: (value) => setState(() => searchTerm = value),
                          hint: TranslationService.translate('search_hint'),
                          action: Stack(
                            children: [
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _lastReadTimestamp = DateTime.now();
                                    _unreadCount = 0;
                                  });
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const NotificationsPage(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.notifications_outlined),
                              ),
                              if (_unreadCount > 0)
                                Positioned(
                                  right: 8,
                                  top: 8,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    duration: const Duration(milliseconds: 400),
                                    curve: Curves.elasticOut,
                                    builder: (context, value, child) {
                                      return Transform.scale(scale: value, child: child);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      child: Text(
                                        '$_unreadCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: IndexedStack(
                            index: currentTab,
                            children: [
                              CalendarPage(rides: filteredRides),
                              HomePage(rides: filteredRides),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: ConfettiWidget(
                      confettiController: _confettiController,
                      blastDirectionality: BlastDirectionality.explosive,
                      shouldLoop: false,
                      colors: const [AppTheme.primaryGreen, Colors.blue, Colors.pink, Colors.orange, Colors.purple],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: BottomAppBar(
                padding: const EdgeInsets.symmetric(vertical: 4),
                color: AppTheme.background,
                elevation: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          onPressed: () => setState(() => currentTab = 0),
                          icon: Icon(
                            currentTab == 0 ? Icons.calendar_today : Icons.calendar_today_outlined,
                            size: 26,
                            color: currentTab == 0
                                ? AppTheme.primaryGreen
                                : Colors.black54,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => currentTab = 1),
                          icon: Icon(
                            currentTab == 1 ? Icons.home_rounded : Icons.home_outlined,
                            size: 26,
                            color: currentTab == 1
                                ? AppTheme.primaryGreen
                                : Colors.black54,
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute<bool>(
                                builder: (_) => const RequestManageRidePage(),
                              ),
                            );
                            
                            if (result == true && mounted) {
                              _confettiController.play();
                              NotificationService.showLocalNotification(
                                TranslationService.translate('ride_requested_title'), 
                                TranslationService.translate('ride_requested_msg')
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.add,
                            size: 28,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    const Opacity(
                      opacity: .75,
                      child: Text(
                        'Hillcrest Platte County',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          color: AppTheme.logoText,
                          fontWeight: FontWeight.w700,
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
    );
  }
}
