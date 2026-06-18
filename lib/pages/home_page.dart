import 'package:flutter/material.dart';

import '../models/ride_request.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../data/translations.dart';
import '../services/auth_service.dart';
import 'ride_details_page.dart';
import 'all_rides_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.rides});

  final List<RideRequest> rides;

  @override
  Widget build(BuildContext context) {
    // Date Calculations
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Assuming Sunday is the start of the week
    final startOfThisWeek = today.subtract(Duration(days: today.weekday % 7));
    final startOfLastWeek = startOfThisWeek.subtract(const Duration(days: 7));

    // Calculate end of this week
    final endOfThisWeek = startOfThisWeek.add(const Duration(days: 7));

    // Filter for rides in the current week (from today onwards)
    final thisWeekRides = rides.where((ride) {
      final rideDate = DateTime(ride.dateTime.year, ride.dateTime.month, ride.dateTime.day);
      return !rideDate.isBefore(today) && rideDate.isBefore(endOfThisWeek);
    }).toList();

    // Sort by date (ascending)
    thisWeekRides.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    // Limit to 10 most recent upcoming rides this week
    final displayedRides = thisWeekRides.take(10).toList();

    return StreamBuilder<UserModel?>(
      stream: AuthService().userModelStream,
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        final displayName = user?.fullName ?? TranslationService.translate('driver');

        return ValueListenableBuilder(
          valueListenable: TranslationService.currentLanguage,
          builder: (context, lang, _) {
            return RefreshIndicator(
              onRefresh: () async {
                await Future.delayed(const Duration(milliseconds: 800));
              },
              color: AppTheme.primaryGreen,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    // Header Section
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      TranslationService.translate('welcome_back'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      displayName,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                height: 50,
                                width: 50,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                    )
                                  ],
                                ),
                                padding: const EdgeInsets.all(8),
                                child: Image.asset(
                                  'lib/assets/hillcrest-logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Stats Row
                          Row(
                            children: [
                              _buildStatCard(
                                TranslationService.translate('total_rides'),
                                rides.length.toString(),
                                Icons.directions_car_filled_rounded,
                                Colors.blueAccent,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AllRidesPage(rides: rides)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              _buildStatCard(
                                TranslationService.translate('assigned'),
                                rides.where((r) => r.status == RideStatus.assigned).length.toString(),
                                Icons.check_circle_rounded,
                                AppTheme.primaryGreen,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AllRidesPage(rides: rides.where((r) => r.status == RideStatus.assigned).toList())),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  TranslationService.translate('upcoming_schedule'),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    // Rides List Sections
                    if (rides.isEmpty)
                      SliverToBoxAdapter(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.directions_car_outlined, size: 80, color: Colors.black.withValues(alpha: 0.05)),
                              const SizedBox(height: 16),
                              const Text(
                                'No rides scheduled yet!',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black38,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'When rides are requested, they will show up here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.black26,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      _buildSection(context, TranslationService.translate('this_week'), displayedRides),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AllRidesPage(rides: rides)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    TranslationService.translate('view_all'),
                                    style: const TextStyle(
                                      color: AppTheme.primaryGreen,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.arrow_forward_rounded, size: 18, color: AppTheme.primaryGreen),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSection(BuildContext context, String title, List<RideRequest> rideList) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12, top: 12),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryGreen.withValues(alpha: 0.8),
                letterSpacing: 1.1,
              ),
            ),
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => _buildRideCard(context, rideList[index]),
            childCount: rideList.length,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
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
                  Icon(icon, color: color, size: 28),
                  if (onTap != null)
                    const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.black26),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRideCard(BuildContext context, RideRequest ride) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 6,
                color: ride.status == RideStatus.assigned
                    ? AppTheme.primaryGreen
                    : Colors.orangeAccent,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.access_time_rounded, size: 16, color: Colors.black45),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    ride.pickupTime,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (ride.status == RideStatus.assigned
                                      ? AppTheme.primaryGreen
                                      : Colors.orangeAccent)
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              ride.status == RideStatus.assigned 
                                  ? TranslationService.translate('assigned') 
                                  : TranslationService.translate('pending'),
                              style: TextStyle(
                                color: ride.status == RideStatus.assigned
                                    ? AppTheme.primaryGreen
                                    : Colors.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ride.dateLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black38,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const Icon(Icons.circle, size: 8, color: AppTheme.primaryGreen),
                              Container(width: 1, height: 20, color: Colors.black12),
                              const Icon(Icons.location_on_rounded, size: 14, color: Colors.redAccent),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ride.fromAddress,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  ride.toAddress,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RideDetailsPage(ride: ride),
                    ),
                  );
                },
                icon: const Icon(Icons.chevron_right_rounded, color: Colors.black26),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
