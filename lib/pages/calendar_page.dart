import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/ride_request.dart';
import '../theme/app_theme.dart';
import '../data/translations.dart';
import 'ride_details_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, required this.rides});

  final List<RideRequest> rides;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  List<RideRequest> _getRidesForDay(DateTime day) {
    return widget.rides.where((ride) {
      final rideDate = ride.dateTime;
      return rideDate.year == day.year &&
          rideDate.month == day.month &&
          rideDate.day == day.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ridesForSelectedDay = _getRidesForDay(_selectedDay ?? _focusedDay);

    return Column(
      children: [
        TableCalendar<RideRequest>(
          firstDay: DateTime.utc(2024, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: _focusedDay,
          calendarFormat: _calendarFormat,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          onFormatChanged: (format) {
            if (_calendarFormat != format) {
              setState(() {
                _calendarFormat = format;
              });
            }
          },
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
          },
          eventLoader: _getRidesForDay,
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, date, events) {
              if (events.isEmpty) return null;
              return Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: Colors.orangeAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${events.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          calendarStyle: const CalendarStyle(
            todayDecoration: BoxDecoration(
              color: AppTheme.primaryGreen,
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: Colors.blueAccent,
              shape: BoxShape.circle,
            ),
          ),
          headerStyle: const HeaderStyle(
            formatButtonVisible: true,
            titleCentered: true,
            titleTextStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
        ),
        const Divider(height: 1, thickness: 1),
        Expanded(
          child: Container(
            color: AppTheme.background.withValues(alpha: 0.5),
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.delayed(const Duration(milliseconds: 800));
              },
              color: AppTheme.primaryGreen,
              child: ridesForSelectedDay.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      children: [
                        const SizedBox(height: 100),
                        Center(
                          child: Text(
                            TranslationService.translate('no_rides_scheduled_for_day'),
                            style: const TextStyle(color: Colors.black38, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.all(20),
                      itemCount: ridesForSelectedDay.length,
                      itemBuilder: (context, index) {
                        final ride = ridesForSelectedDay[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                              )
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            title: Text(
                              ride.participantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(ride.pickupTime),
                            trailing: Icon(
                              ride.status == RideStatus.assigned
                                  ? Icons.check_circle
                                  : Icons.warning_amber_rounded,
                              color: ride.status == RideStatus.assigned
                                  ? AppTheme.primaryGreen
                                  : Colors.orange,
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => RideDetailsPage(ride: ride)),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
