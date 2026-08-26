import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../models/ride_request.dart';
import 'ride_details_page.dart';

class RideHistoryPage extends StatelessWidget {
  final String? status;

  const RideHistoryPage({super.key, this.status});

  @override
  Widget build(BuildContext context) {
    var query = Supabase.instance.client.from('rides').stream(primaryKey: ['id']);
    if (status != null) {
       query = query.eq('status', status!);
    }
    
    final String title = status == 'assigned' ? 'Assigned Rides' : (status == 'unassigned' ? 'Pending Rides' : 'All Rides');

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
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: query,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('No rides found'));

                  final ridesData = snapshot.data!;

                  return ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: ridesData.length,
                    itemBuilder: (context, index) {
                      final ride = RideRequest.fromMap(ridesData[index]['id'].toString(), ridesData[index]);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: ListTile(
                          title: Text(
                            ride.participantName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${ride.dateLabel} - ${ride.status == RideStatus.assigned ? 'Assigned' : 'Pending'}'),
                          trailing: const Icon(Icons.chevron_right),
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
