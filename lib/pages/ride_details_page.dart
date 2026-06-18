import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:confetti/confetti.dart';
import '../models/ride_request.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../services/ride_service.dart';
import '../services/auth_service.dart';
import '../services/broadcast_service.dart';
import '../data/translations.dart';
import 'request_manage_ride_page.dart';

class RideDetailsPage extends StatefulWidget {
  const RideDetailsPage({super.key, required this.ride});

  final RideRequest ride;

  @override
  State<RideDetailsPage> createState() => _RideDetailsPageState();
}

class _RideDetailsPageState extends State<RideDetailsPage> {
  late ConfettiController _confettiController;
  bool _isAccepting = false;
  bool _isCancelling = false;
  bool _isWithdrawing = false;
  bool _locallyAccepted = false; // Prevents double acceptance
  final RideService _rideService = RideService();
  final AuthService _authService = AuthService();
  final BroadcastService _broadcastService = BroadcastService();

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _handleAccept() async {
    setState(() => _isAccepting = true);

    final userModel = await _authService.userModelStream.first;
    final driverName = userModel?.fullName ?? TranslationService.translate('driver');
    final driverUid = userModel?.uid ?? '';
    const driverPhone = '816-555-0199';

    await _rideService.acceptRide(widget.ride.id, driverName, driverPhone, driverUid);

    final currentUid = _authService.currentUser?.uid ?? '';
    final requesterUid = widget.ride.requesterUid;
    final participant = widget.ride.participantName;

    // 1. Public Broadcast (Everyone sees this)
    await _broadcastService.sendBroadcast(
      title: 'ride_community_update_title',
      message: 'ride_community_update_msg|participant:$participant;date:${widget.ride.dateLabel}',
      senderUid: currentUid,
      targetUid: null, // Global
    );

    // 2. Targeted: Requester (The person who needs the ride)
    if (requesterUid != null) {
      await _broadcastService.sendBroadcast(
        title: 'your_ride_is_ready_title',
        message: 'your_ride_is_ready_msg|date:${widget.ride.dateLabel};driver:$driverName;phone:$driverPhone',
        senderUid: currentUid,
        targetUid: requesterUid,
      );
    }

    setState(() {
      _isAccepting = false;
      _locallyAccepted = true; // Update UI to hide button
    });
    
    _confettiController.play();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Congratulations, you just accepted a ride!'),
          backgroundColor: AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _handleWithdrawAcceptance() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(TranslationService.translate('withdraw_acceptance_btn'), style: const TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('Are you sure you want to cancel your commitment to this ride?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(TranslationService.translate('cancel'), style: const TextStyle(color: Colors.black45, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isWithdrawing = true);

    final currentUid = _authService.currentUser?.uid ?? '';
    final requesterUid = widget.ride.requesterUid;
    final date = widget.ride.dateLabel;

    await _rideService.unacceptRide(widget.ride.id);

    // Notify the requester
    if (requesterUid != null) {
      await _broadcastService.sendBroadcast(
        title: 'driver_update_cancelled_title',
        message: 'driver_withdrawn_msg|date:$date',
        senderUid: currentUid,
        targetUid: requesterUid,
      );
    }

    if (mounted) {
      setState(() => _isWithdrawing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have cancelled your ride assignment.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    }
  }

  void _handleCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(TranslationService.translate('confirm_cancel_title'), style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(TranslationService.translate('confirm_cancel_msg')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(TranslationService.translate('keep_it_btn'), style: const TextStyle(color: Colors.black45, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(TranslationService.translate('yes_cancel_btn'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isCancelling = true);
    await _rideService.cancelRide(widget.ride.id, widget.ride.requesterUid);
    setState(() => _isCancelling = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.translate('ride_cancelled_success')),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context); // Go back after cancelling
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _authService.userModelStream,
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        final String currentUid = user?.uid ?? '';
        final String currentUserFullName = user?.fullName ?? '';
        final bool isAdmin = user?.isAdmin ?? false;
        
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('rides').doc(widget.ride.id).snapshots(),
          builder: (context, rideSnapshot) {
            final rideData = rideSnapshot.data?.data() as Map<String, dynamic>?;
            final ride = rideData != null 
                ? RideRequest.fromMap(widget.ride.id, rideData) 
                : widget.ride;

            final bool isMyRide = ride.requesterUid == currentUid;
            
            // Fallback to name check if UID is missing (for older data)
            final bool isAcceptedByMe = (ride.driverUid != null && ride.driverUid == currentUid) || 
                                       (ride.driverUid == null && ride.driverName != null && ride.driverName == currentUserFullName) ||
                                       (_locallyAccepted && currentUid.isNotEmpty);

            // Hide the button if the ride is already assigned OR if it was just accepted locally
            // OR if the current user is the one who requested it
            final bool canAccept = ride.status == RideStatus.unassigned && !_locallyAccepted && !isMyRide;

            return Scaffold(
              backgroundColor: AppTheme.background,
              body: Stack(
                children: [
                  SafeArea(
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
                              Expanded(
                                child: Text(
                                  TranslationService.translate('ride_details'),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black87,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isMyRide || isAdmin)
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RequestManageRidePage(rideToEdit: ride),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.edit_note_rounded, color: AppTheme.primaryGreen),
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoSection(TranslationService.translate('participant_label'), ride.participantName, Icons.person_rounded),
                                const SizedBox(height: 16),
                                _buildInfoSection(TranslationService.translate('contact_info_label'), ride.phone, Icons.phone_rounded),
                                const SizedBox(height: 16),
                                _buildInfoSection(
                                  TranslationService.translate('date_time_label'), 
                                  '${ride.dateLabel}\n${TranslationService.translate('pickup')}: ${ride.pickupTime}', 
                                  Icons.calendar_today_rounded
                                ),
                                const SizedBox(height: 16),
                                _buildInfoSection(TranslationService.translate('route_label'), '${TranslationService.translate('from_label')}: ${ride.fromAddress}\n${TranslationService.translate('to_label')}: ${ride.toAddress}', Icons.map_rounded),
                                const SizedBox(height: 16),
                                _buildInfoSection(TranslationService.translate('reason_label'), ride.reason, Icons.help_outline_rounded),
                                const SizedBox(height: 16),
                                _buildInfoSection(
                                  TranslationService.translate('status_label'),
                                  (_locallyAccepted || ride.status == RideStatus.assigned) ? TranslationService.translate('assigned') : TranslationService.translate('pending'),
                                  (_locallyAccepted || ride.status == RideStatus.assigned) ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                                  color: (_locallyAccepted || ride.status == RideStatus.assigned) ? AppTheme.primaryGreen : Colors.orange,
                                ),
                                if (_locallyAccepted || ride.status == RideStatus.assigned) ...[
                                  const SizedBox(height: 16),
                                  _buildInfoSection(TranslationService.translate('driver'), ride.driverName ?? TranslationService.translate('home'), Icons.drive_eta_rounded),
                                ],
                                const SizedBox(height: 40),
                                if (canAccept)
                                  SizedBox(
                                    width: double.infinity,
                                    height: 60,
                                    child: ElevatedButton(
                                      onPressed: _isAccepting ? null : _handleAccept,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primaryGreen,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                        elevation: 0,
                                      ),
                                      child: _isAccepting 
                                        ? const CircularProgressIndicator(color: Colors.white)
                                        : Text(TranslationService.translate('accept_ride_btn'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                    ),
                                  ),
                                if (isAcceptedByMe)
                                  SizedBox(
                                    width: double.infinity,
                                    height: 60,
                                    child: OutlinedButton(
                                      onPressed: _isWithdrawing ? null : _handleWithdrawAcceptance,
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Colors.redAccent, width: 2),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      ),
                                      child: _isWithdrawing 
                                        ? const CircularProgressIndicator(color: Colors.redAccent)
                                        : Text(
                                            TranslationService.translate('withdraw_acceptance_btn'),
                                            style: const TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.w800),
                                          ),
                                    ),
                                  ),
                                if (isMyRide || isAdmin) ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 60,
                                    child: OutlinedButton(
                                      onPressed: _isCancelling ? null : _handleCancel,
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Colors.redAccent, width: 2),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      ),
                                      child: _isCancelling 
                                        ? const CircularProgressIndicator(color: Colors.redAccent)
                                        : Text(
                                            TranslationService.translate('cancel_my_ride_btn'),
                                            style: const TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.w800),
                                          ),
                                    ),
                                  ),
                                ],
                                if (isMyRide && ride.status == RideStatus.unassigned)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Center(
                                      child: Text(
                                        TranslationService.translate('cannot_accept_own_msg'),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: Colors.black45, fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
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
            );
          }
        );
      },
    );
  }

  Widget _buildInfoSection(String label, String value, IconData icon, {Color? color}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (color ?? AppTheme.primaryGreen).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color ?? AppTheme.primaryGreen, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.black38, letterSpacing: 1.1)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
