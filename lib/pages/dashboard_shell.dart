import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:confetti/confetti.dart';

import '../models/ride_request.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/top_header.dart';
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
    Supabase.instance.client
        .from('broadcasts')
        .stream(primaryKey: ['id'])
        .listen((data) {
      if (mounted) {
        final count = data.where((item) {
          final timestamp = DateTime.parse(item['timestamp']);
          final senderUid = item['sender_uid'];
          final currentId = _authService.currentUser?.id;
          final isAdminOnly = item['is_admin_only'] ?? false;
          final targetUid = item['target_uid'];
          
          if (senderUid == currentId) return false;
          
          // Visibility check
          bool isMe = (targetUid != null && targetUid == currentId);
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
    _broadcastSubscription = _broadcastService.latestBroadcasts.listen((data) {
      if (!mounted) return;
      if (data.isNotEmpty) {
        final item = data.first;

        final DateTime timestamp = DateTime.parse(item['timestamp']);
        final String? targetUid = item['target_uid'];
        final String? senderUid = item['sender_uid'];
        final bool isAdminOnly = item['is_admin_only'] ?? false;
        final String currentUid = _authService.currentUser?.id ?? '';
        
        // 1. Freshness Check: Only show if sent recently (within last 5 mins)
        final now = DateTime.now();
        if (timestamp.isBefore(now.subtract(const Duration(minutes: 5)))) {
          return;
        }

        final bool isSender = (senderUid != null && senderUid == currentUid);
        final bool isPastNotification = timestamp.isBefore(_sessionStartTime);

        // 2. Visibility Check:
        bool isMe = (targetUid != null && targetUid == currentUid);
        bool isGlobal = (targetUid == null);
        bool canSeeAdmin = isAdminOnly && _isAdmin;
        bool canSeeRegular = !isAdminOnly && (isGlobal || isMe);
        
        if (isAdminOnly && isMe) canSeeAdmin = true;

        bool shouldShow = canSeeAdmin || canSeeRegular;

        // 3. Catch-up Summary Check
        if (shouldShow && isPastNotification && !isSender) {
          if (!_hasShownCatchUp && _unreadCount > 0) {
            _hasShownCatchUp = true;
            _showBroadcastNotification(
              'New Notifications', 
              'You have $_unreadCount new messages since you were last here. Tap the bell icon at the top to view them.'
            );
          }
          return;
        }

        // 4. Duplicate Check
        final String id = item['id'].toString();
        if (shouldShow && id != _lastBroadcastId) {
          _lastBroadcastId = id;
          
          if (isSender) return;

          final String rawTitle = item['title'] ?? 'Announcement';
          final String rawMessage = item['message'] ?? '';
          
          final String title = rawTitle.contains('|') ? rawTitle.split('|')[0] : rawTitle;
          final String message = rawMessage.contains('|') ? rawMessage.split('|')[0] : rawMessage;

          _showBroadcastNotification(title, message);
          NotificationService.showLocalNotification(title, message);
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
            child: const Text(
              'Dismiss',
              style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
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
      initialData: const [],
      builder: (context, snapshot) {
        final rides = snapshot.data ?? [];
        final filteredRides = _applyFilter(rides);

        return Scaffold(
          drawer: const AppDrawer(),
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    TopHeader(
                      onSearchChanged: (value) => setState(() => searchTerm = value),
                      hint: 'Search names & rides',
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
                            'Ride Requested!', 
                            'Your ride request has been submitted successfully.'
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
      }
    );
  }
}
