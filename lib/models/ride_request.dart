import 'package:google_maps_flutter/google_maps_flutter.dart';

enum RideStatus { assigned, unassigned }

class RideRequest {
  RideRequest({
    required this.id,
    required this.participantName,
    required this.dateLabel,
    required this.pickupTime,
    required this.fromAddress,
    required this.toAddress,
    required this.phone,
    required this.reason,
    this.driverName,
    this.driverPhone,
    this.driverUid,
    this.departureLocation,
    this.arrivalLocation,
    required this.status,
    this.requesterUid,
  });

  final String id;
  final String participantName;
  final String dateLabel;
  final String pickupTime;
  final String fromAddress;
  final String toAddress;
  final String phone;
  final String reason;
  final String? driverName;
  final String? driverPhone;
  final String? driverUid;
  final LatLng? departureLocation;
  final LatLng? arrivalLocation;
  final RideStatus status;
  final String? requesterUid;

  DateTime get dateTime {
    try {
      final parts = dateLabel.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // Year
          int.parse(parts[0]), // Month
          int.parse(parts[1]), // Day
        );
      }
    } catch (_) {}
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'participantName': participantName,
      'dateLabel': dateLabel,
      'pickupTime': pickupTime,
      'fromAddress': fromAddress,
      'toAddress': toAddress,
      'phone': phone,
      'reason': reason,
      'driverName': driverName,
      'driverPhone': driverPhone,
      'driverUid': driverUid,
      'departureLat': departureLocation?.latitude,
      'departureLng': departureLocation?.longitude,
      'arrivalLat': arrivalLocation?.latitude,
      'arrivalLng': arrivalLocation?.longitude,
      'status': status == RideStatus.assigned ? 'assigned' : 'unassigned',
      'requesterUid': requesterUid,
    };
  }

  factory RideRequest.fromMap(String id, Map<String, dynamic> map) {
    return RideRequest(
      id: id,
      participantName: map['participant_name'] ?? '',
      dateLabel: map['date_label'] ?? '',
      pickupTime: map['pickup_time'] ?? '',
      fromAddress: map['from_address'] ?? '',
      toAddress: map['to_address'] ?? '',
      phone: map['phone'] ?? '',
      reason: map['reason'] ?? '',
      driverName: map['driver_name'],
      driverPhone: map['driver_phone'],
      driverUid: map['driver_uid'],
      departureLocation: map['departure_lat'] != null 
          ? LatLng(map['departure_lat'], map['departure_lng']) 
          : null,
      arrivalLocation: map['arrival_lat'] != null 
          ? LatLng(map['arrival_lat'], map['arrival_lng']) 
          : null,
      status: map['status'] == 'assigned' ? RideStatus.assigned : RideStatus.unassigned,
      requesterUid: map['requester_uid'],
    );
  }
}
