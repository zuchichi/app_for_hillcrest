import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ride_request.dart';
import '../theme/app_theme.dart';
import '../data/translations.dart';
import 'ride_details_page.dart';

class AllRidesPage extends StatefulWidget {
  final List<RideRequest> rides;
  const AllRidesPage({super.key, required this.rides});

  @override
  State<AllRidesPage> createState() => _AllRidesPageState();
}

class _AllRidesPageState extends State<AllRidesPage> {
  String _searchQuery = '';
  DateTime? _selectedDate;
  int? _selectedMonthIndex;
  RideStatus? _statusFilter;
  
  List<String> get _monthNames => [
    'january', 'february', 'march', 'april', 'may', 'june',
    'july', 'august', 'september', 'october', 'november', 'december'
  ].map((m) => TranslationService.translate(m)).toList();

  List<RideRequest> get _filteredRides {
    List<RideRequest> filtered = List.from(widget.rides);

    // Sort by most recent first
    filtered.sort((a, b) => b.dateTime.compareTo(a.dateTime));

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered.where((ride) =>
        ride.participantName.toLowerCase().contains(q) ||
        ride.fromAddress.toLowerCase().contains(q) ||
        ride.toAddress.toLowerCase().contains(q)
      ).toList();
    }

    if (_selectedDate != null) {
      filtered = filtered.where((ride) {
        final d = ride.dateTime;
        return d.year == _selectedDate!.year &&
               d.month == _selectedDate!.month &&
               d.day == _selectedDate!.day;
      }).toList();
    }

    if (_selectedMonthIndex != null) {
      filtered = filtered.where((ride) {
        return ride.dateTime.month == _selectedMonthIndex! + 1;
      }).toList();
    }

    if (_statusFilter != null) {
      filtered = filtered.where((ride) => ride.status == _statusFilter).toList();
    }

    return filtered;
  }

  void _resetFilters() {
    setState(() {
      _searchQuery = '';
      _selectedDate = null;
      _selectedMonthIndex = null;
      _statusFilter = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rides = _filteredRides;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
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
                      TranslationService.translate('all_requested_rides'),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black87),
                    ),
                  ),
                  IconButton(
                    onPressed: _resetFilters,
                    icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryGreen),
                    tooltip: TranslationService.translate('reset_filters'),
                  ),
                ],
              ),
            ),

            // Filters Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                children: [
                  // Search Bar
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: TranslationService.translate('search_name_address_hint'),
                      prefixIcon: const Icon(Icons.search, color: Colors.black26),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Filter Chips / Row
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // Date Picker
                        _buildFilterChip(
                          label: _selectedDate == null 
                            ? TranslationService.translate('select_date') 
                            : DateFormat('MMM d, y').format(_selectedDate!),
                          icon: Icons.calendar_today_rounded,
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate ?? DateTime.now(),
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (date != null) setState(() => _selectedDate = date);
                          },
                          isActive: _selectedDate != null,
                        ),
                        const SizedBox(width: 8),
                        // Month Picker
                        _buildFilterChip(
                          label: _selectedMonthIndex == null 
                            ? TranslationService.translate('filter_by_month') 
                            : _monthNames[_selectedMonthIndex!],
                          icon: Icons.filter_list_rounded,
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (context) {
                                final names = _monthNames;
                                return ListView.builder(
                                  itemCount: names.length,
                                  itemBuilder: (context, i) => ListTile(
                                    title: Text(names[i]),
                                    onTap: () {
                                      setState(() => _selectedMonthIndex = i);
                                      Navigator.pop(context);
                                    },
                                  ),
                                );
                              },
                            );
                          },
                          isActive: _selectedMonthIndex != null,
                        ),
                        const SizedBox(width: 8),
                        // Status Filter
                        _buildFilterChip(
                          label: _statusFilter == null 
                            ? TranslationService.translate('status_label') 
                            : (_statusFilter == RideStatus.assigned ? TranslationService.translate('assigned') : TranslationService.translate('pending')),
                          icon: Icons.info_outline,
                          onTap: () {
                             setState(() {
                               if (_statusFilter == null) {
                                 _statusFilter = RideStatus.assigned;
                               } else if (_statusFilter == RideStatus.assigned) {
                                 _statusFilter = RideStatus.unassigned;
                               } else {
                                 _statusFilter = null;
                               }
                             });
                          },
                          isActive: _statusFilter != null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // List
            Expanded(
              child: rides.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 64, color: Colors.black.withValues(alpha: 0.1)),
                        const SizedBox(height: 16),
                        Text(TranslationService.translate('no_rides_match_filters'), style: const TextStyle(color: Colors.black38, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: rides.length,
                    itemBuilder: (context, index) {
                      final ride = rides[index];
                      return _buildRideListItem(ride);
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({required String label, required IconData icon, required VoidCallback onTap, bool isActive = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? AppTheme.primaryGreen : Colors.black.withValues(alpha: 0.05)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isActive ? Colors.white : Colors.black54),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isActive ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRideListItem(RideRequest ride) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          ride.participantName,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${ride.dateLabel} • ${ride.pickupTime}', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
            const SizedBox(height: 4),
            _buildInfoText(TranslationService.translate('from_label'), ride.fromAddress),
            _buildInfoText(TranslationService.translate('to_label'), ride.toAddress),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: (ride.status == RideStatus.assigned ? AppTheme.primaryGreen : Colors.orange).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            ride.status == RideStatus.assigned 
                ? TranslationService.translate('assigned') 
                : TranslationService.translate('pending'),
            style: TextStyle(
              color: ride.status == RideStatus.assigned ? AppTheme.primaryGreen : Colors.orange,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RideDetailsPage(ride: ride))),
      ),
    );
  }

  Widget _buildInfoText(String label, String value) {
    return Text(
      '$label: $value',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13, color: Colors.black87),
    );
  }
}
