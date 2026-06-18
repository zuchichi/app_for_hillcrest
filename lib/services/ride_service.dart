import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ride_request.dart';

class RideService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream of all rides
  Stream<List<RideRequest>> get ridesStream {
    return _db.collection('rides').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return RideRequest.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  // Get rides for a specific user
  Stream<List<RideRequest>> getMyRides(String uid) {
    return _db
        .collection('rides')
        .where('requesterUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return RideRequest.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  // Request a ride
  Future<void> requestRide(RideRequest ride) async {
    final docRef = _db.collection('rides').doc();
    await docRef.set(ride.toMap());
    
    // Also add to user's requestedRides list if applicable
    if (ride.requesterUid != null) {
      await _db.collection('users').doc(ride.requesterUid).update({
        'requestedRides': FieldValue.arrayUnion([ride.toMap()])
      });
    }
  }

  // Update a ride
  Future<void> updateRide(String rideId, RideRequest ride) async {
    await _db.collection('rides').doc(rideId).update(ride.toMap());
  }

  // Accept a ride
  Future<void> acceptRide(String rideId, String driverName, String driverPhone, String driverUid) async {
    final batch = _db.batch();
    
    final rideRef = _db.collection('rides').doc(rideId);
    batch.update(rideRef, {
      'status': 'assigned',
      'driverName': driverName,
      'driverPhone': driverPhone,
      'driverUid': driverUid,
    });

    final statsRef = _db.collection('stats').doc('global');
    batch.set(statsRef, {
      'totalRidesGiven': FieldValue.increment(1),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  // Withdraw acceptance of a ride
  Future<void> unacceptRide(String rideId) async {
    final batch = _db.batch();
    
    final rideRef = _db.collection('rides').doc(rideId);
    batch.update(rideRef, {
      'status': 'unassigned',
      'driverName': FieldValue.delete(),
      'driverPhone': FieldValue.delete(),
      'driverUid': FieldValue.delete(),
    });

    final statsRef = _db.collection('stats').doc('global');
    batch.set(statsRef, {
      'totalRidesGiven': FieldValue.increment(-1),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  // Cancel a ride
  Future<void> cancelRide(String rideId, String? requesterUid) async {
    final batch = _db.batch();
    
    // Delete from rides collection
    final rideRef = _db.collection('rides').doc(rideId);
    batch.delete(rideRef);

    // Note: Since requestedRides in user doc is an array of maps, 
    // it's cleaner to just fetch it on demand from the rides collection 
    // rather than keeping a duplicated list in the user doc that needs sync.
    
    await batch.commit();
  }
}
