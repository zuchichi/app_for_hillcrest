import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ride_request.dart';

class RideService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Stream of all rides
  Stream<List<RideRequest>> get ridesStream {
    return _supabase
        .from('rides')
        .stream(primaryKey: ['id'])
        .map((data) {
      return data.map((map) => RideRequest.fromMap(map['id'].toString(), map)).toList();
    });
  }

  // Get rides for a specific user
  Stream<List<RideRequest>> getMyRides(String id) {
    return _supabase
        .from('rides')
        .stream(primaryKey: ['id'])
        .eq('requester_uid', id)
        .map((data) {
      return data.map((map) => RideRequest.fromMap(map['id'].toString(), map)).toList();
    });
  }

  // Request a ride
  Future<void> requestRide(RideRequest ride) async {
    await _supabase.from('rides').insert(_toSnakeCase(ride.toMap()));
  }

  // Update a ride
  Future<void> updateRide(String rideId, RideRequest ride) async {
    await _supabase.from('rides').update(_toSnakeCase(ride.toMap())).eq('id', rideId);
  }

  // Accept a ride
  Future<void> acceptRide(String rideId, String driverName, String driverPhone, String driverId) async {
    await _supabase.from('rides').update({
      'status': 'assigned',
      'driver_name': driverName,
      'driver_phone': driverPhone,
      'driver_uid': driverId,
    }).eq('id', rideId);
  }

  // Withdraw acceptance of a ride
  Future<void> unacceptRide(String rideId) async {
    await _supabase.from('rides').update({
      'status': 'unassigned',
      'driver_name': null,
      'driver_phone': null,
      'driver_uid': null,
    }).eq('id', rideId);
  }

  // Cancel a ride
  Future<void> cancelRide(String rideId, String? requesterId) async {
    await _supabase.from('rides').delete().eq('id', rideId);
  }

  // Helper to map camelCase Dart map to snake_case Postgres columns
  Map<String, dynamic> _toSnakeCase(Map<String, dynamic> map) {
    final snakeMap = <String, dynamic>{};
    map.forEach((key, value) {
      // Manual mapping for known keys that don't follow simple camelCase to snake_case
      String newKey;
      if (key == 'driverUid') {
        newKey = 'driver_uid';
      } else if (key == 'requesterUid') {
        newKey = 'requester_uid';
      } else {
        newKey = key.replaceAllMapped(RegExp(r'[A-Z]'), (match) => '_${match.group(0)!.toLowerCase()}');
      }
      snakeMap[newKey] = value;
    });
    return snakeMap;
  }
}
