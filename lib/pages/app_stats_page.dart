import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import 'ride_history_page.dart';

class AppStatsPage extends StatelessWidget {
  const AppStatsPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                  const Text(
                    'App Statistics',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black87),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: Supabase.instance.client.from('stats').stream(primaryKey: ['id']).eq('id', 'global'),
                builder: (context, snapshot) {
                  final data = snapshot.data?.isNotEmpty == true ? snapshot.data!.first : null;
                  
                  return ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      _buildStatTile(
                        label: 'Total Users',
                        value: '...', // Logic to count users if needed
                        icon: Icons.people_rounded,
                        color: Colors.teal,
                      ),
                      _buildStatTile(
                        label: 'Total Rides',
                        value: 'View All',
                        icon: Icons.directions_car_rounded,
                        color: Colors.blueAccent,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RideHistoryPage())),
                      ),
                      _buildStatTile(
                        label: 'Assigned Rides',
                        value: 'View',
                        icon: Icons.check_circle_rounded,
                        color: AppTheme.primaryGreen,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RideHistoryPage(status: 'assigned'))),
                      ),
                      _buildStatTile(
                        label: 'Pending Rides',
                        value: 'View',
                        icon: Icons.pending_actions_rounded,
                        color: Colors.orangeAccent,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RideHistoryPage(status: 'unassigned'))),
                      ),
                      _buildStatTile(
                        label: 'Total Rides Given',
                        value: data?['totalRidesGiven']?.toString() ?? '0',
                        icon: Icons.volunteer_activism_rounded,
                        color: Colors.pinkAccent,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RideHistoryPage(status: 'assigned'))),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(20),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black45)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Colors.black26),
            ],
          ],
        ),
      ),
    );
  }
}
