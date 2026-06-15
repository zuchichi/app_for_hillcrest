import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import '../models/ride_request.dart';
import '../theme/app_theme.dart';
import '../services/ride_service.dart';
import '../services/auth_service.dart';
import '../services/broadcast_service.dart';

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
    final driverName = userModel?.fullName ?? 'Hillcrest Driver';
    const driverPhone = '816-555-0199';

    await _rideService.acceptRide(widget.ride.id, driverName, driverPhone);

    final currentUid = _authService.currentUser?.uid ?? '';
    final requesterUid = widget.ride.requesterUid;
    final participant = widget.ride.participantName;

    // 1. Public Broadcast (Everyone sees this)
    await _broadcastService.sendBroadcast(
      title: 'Ride Community Update',
      message: 'Good news! The ride for $participant on ${widget.ride.dateLabel} has been claimed by a volunteer driver.',
      senderUid: currentUid,
      targetUid: null, // Global
    );

    // 2. Targeted: Requester (The person who needs the ride)
    if (requesterUid != null) {
      await _broadcastService.sendBroadcast(
        title: 'Your Ride is Ready!',
        message: 'Your ride request for ${widget.ride.dateLabel} has been accepted by $driverName. They will contact you at $driverPhone.',
        senderUid: currentUid,
        targetUid: requesterUid,
      );
    }

    // 3. Targeted: Accepter (The driver - for their own history/confirmation)
    await _broadcastService.sendBroadcast(
      title: 'Ride Confirmation',
      message: 'You have successfully accepted the ride for $participant. Thank you for volunteering!',
      senderUid: currentUid,
      targetUid: currentUid,
    );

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

  void _handleCancel() async {
    setState(() => _isCancelling = true);
    await _rideService.cancelRide(widget.ride.id, widget.ride.requesterUid);
    setState(() => _isCancelling = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ride request cancelled successfully.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context); // Go back after cancelling
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final String currentUid = _authService.currentUser?.uid ?? '';
    final bool isMyRide = ride.requesterUid == currentUid;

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
                      const Text(
                        'Ride Details',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.black87,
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
                        _buildInfoSection('Participant', ride.participantName, Icons.person_rounded),
                        const SizedBox(height: 16),
                        _buildInfoSection('Contact Info', ride.phone, Icons.phone_rounded),
                        const SizedBox(height: 16),
                        _buildInfoSection('Date & Time', '${ride.dateLabel}\nPickup: ${ride.pickupTime}', Icons.calendar_today_rounded),
                        const SizedBox(height: 16),
                        _buildInfoSection('Route', 'From: ${ride.fromAddress}\nTo: ${ride.toAddress}', Icons.map_rounded),
                        const SizedBox(height: 16),
                        _buildInfoSection('Reason', ride.reason, Icons.help_outline_rounded),
                        const SizedBox(height: 16),
                        _buildInfoSection(
                          'Status',
                          (_locallyAccepted || ride.status == RideStatus.assigned) ? 'Assigned' : 'Pending',
                          (_locallyAccepted || ride.status == RideStatus.assigned) ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                          color: (_locallyAccepted || ride.status == RideStatus.assigned) ? AppTheme.primaryGreen : Colors.orange,
                        ),
                        if (_locallyAccepted || ride.status == RideStatus.assigned) ...[
                          const SizedBox(height: 16),
                          _buildInfoSection('Driver', ride.driverName ?? 'You', Icons.drive_eta_rounded),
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
                                : const Text('Accept This Ride', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        if (isMyRide)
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
                                : const Text(
                                    'Cancel My Ride',
                                    style: TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.w800),
                                  ),
                            ),
                          ),
                        if (isMyRide && ride.status == RideStatus.unassigned)
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Center(
                              child: Text(
                                'You cannot accept your own ride.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.black45, fontWeight: FontWeight.w500),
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

  Widget _buildInfoSection(String label, String value, IconData icon, {Color? color}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (color ?? AppTheme.primaryGreen).withOpacity(0.1),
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
