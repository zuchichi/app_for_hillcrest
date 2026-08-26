import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/ride_service.dart';
import '../services/auth_service.dart';
import '../models/ride_request.dart';
import 'ride_details_page.dart';

class MyRidesPage extends StatelessWidget {
  const MyRidesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final id = AuthService().currentUser?.id ?? '';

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
                  const Expanded(
                    child: Text(
                      'My Rides',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<RideRequest>>(
                stream: RideService().getMyRides(id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rides = snapshot.data ?? [];

                  if (rides.isEmpty) {
                    return const Center(
                      child: Text('No rides requested yet', style: TextStyle(color: Colors.black38)),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: rides.length,
                    itemBuilder: (context, index) {
                      final ride = rides[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          title: Text(ride.participantName, style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${ride.dateLabel} - ${ride.pickupTime}'),
                              Text('To: ${ride.toAddress}', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (ride.status == RideStatus.assigned ? AppTheme.primaryGreen : Colors.orange).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              ride.status == RideStatus.assigned ? 'Assigned' : 'Pending',
                              style: TextStyle(color: ride.status == RideStatus.assigned ? AppTheme.primaryGreen : Colors.orange, fontWeight: FontWeight.w800, fontSize: 11),
                            ),
                          ),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RideDetailsPage(ride: ride))),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
