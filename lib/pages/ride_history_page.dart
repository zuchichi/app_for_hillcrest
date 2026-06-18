import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../data/translations.dart';
import '../models/ride_request.dart';
import 'ride_details_page.dart';

class RideHistoryPage extends StatelessWidget {
  final String title;
  final Query Function(CollectionReference)? filter;

  const RideHistoryPage({super.key, required this.title, this.filter});

  @override
  Widget build(BuildContext context) {
    Query query = FirebaseFirestore.instance.collection('rides');
    if (filter != null) query = filter!(FirebaseFirestore.instance.collection('rides'));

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
              child: StreamBuilder<QuerySnapshot>(
                stream: query.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text(TranslationService.translate('no_rides_found')));

                  final rides = snapshot.data!.docs;

                  return ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: rides.length,
                    itemBuilder: (context, index) {
                      final ride = RideRequest.fromMap(rides[index].id, rides[index].data() as Map<String, dynamic>);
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
                          subtitle: Text('${ride.dateLabel} - ${ride.status == RideStatus.assigned ? TranslationService.translate('assigned') : TranslationService.translate('pending')}'),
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
