import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ride_request.dart';
import '../models/user_model.dart';

class TestSeeder {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Random _random = Random();

  final List<String> _firstNames = ['John', 'Jane', 'Michael', 'Emily', 'David', 'Sarah', 'Robert', 'Linda', 'William', 'Elizabeth'];
  final List<String> _lastNames = ['Smith', 'Johnson', 'Williams', 'Brown', 'Jones', 'Garcia', 'Miller', 'Davis', 'Rodriguez', 'Martinez'];
  final List<String> _addresses = ['123 Main St', '456 Oak Ave', '789 Pine Ln', '321 Elm Dr', '654 Maple Ct', '987 Cedar Rd', '147 Birch Way', '258 Walnut Ter', '369 Ash Blvd', '741 Cherry Cir'];
  final List<String> _reasons = ['Doctor Appointment', 'Grocery Shopping', 'Work', 'Social Event', 'School', 'Pharmacy', 'Church', 'Bank', 'Library', 'Park'];

  String _getRandomName() => '${_firstNames[_random.nextInt(_firstNames.length)]} ${_lastNames[_random.nextInt(_lastNames.length)]}';
  String _getRandomAddress() => '${_random.nextInt(1000)} ${_addresses[_random.nextInt(_addresses.length)]}';
  String _getRandomPhone() => '816-555-${_random.nextInt(9000) + 1000}';
  String _getRandomTime() => '${_random.nextInt(12) + 1}:${_random.nextInt(60).toString().padLeft(2, '0')} ${_random.nextBool() ? 'AM' : 'PM'}';

  Future<void> seedData(int userCount, int rideCount) async {
    WriteBatch batch = _db.batch();
    int opCount = 0;

    // 1. Seed Users
    final List<String> userIds = [];
    for (int i = 0; i < userCount; i++) {
      final String uid = 'test_user_${_random.nextInt(1000000)}';
      final String name = _getRandomName();
      final user = UserModel(
        uid: uid,
        username: name.toLowerCase().replaceAll(' ', '_'),
        email: '${name.toLowerCase().replaceAll(' ', '.')}@example.com',
        fullName: name,
        selectedLanguage: 'English (US)',
        isAdmin: false,
      );
      
      batch.set(_db.collection('users').doc(uid), user.toMap());
      userIds.add(uid);
      opCount++;

      if (opCount >= 50) {
        await batch.commit();
        batch = _db.batch();
        opCount = 0;
      }
    }

    // 2. Seed Rides
    for (int i = 0; i < rideCount; i++) {
      final String requesterUid = userIds[_random.nextInt(userIds.length)];
      final DateTime date = DateTime.now().add(Duration(days: _random.nextInt(30) - 15));
      final String dateLabel = '${date.month}/${date.day}/${date.year}';
      
      final ride = RideRequest(
        id: '', // Will be set by Firestore
        participantName: _getRandomName(),
        dateLabel: dateLabel,
        pickupTime: _getRandomTime(),
        fromAddress: _getRandomAddress(),
        toAddress: _getRandomAddress(),
        phone: _getRandomPhone(),
        reason: _reasons[_random.nextInt(_reasons.length)],
        status: _random.nextDouble() > 0.7 ? RideStatus.assigned : RideStatus.unassigned,
        requesterUid: requesterUid,
        driverName: _random.nextDouble() > 0.7 ? _getRandomName() : null,
        driverUid: _random.nextDouble() > 0.7 ? 'test_driver_${_random.nextInt(1000)}' : null,
      );

      batch.set(_db.collection('rides').doc(), ride.toMap());
      opCount++;

      if (opCount >= 50) {
        await batch.commit();
        batch = _db.batch();
        opCount = 0;
      }
    }

    if (opCount > 0) {
      await batch.commit();
    }
  }

  Future<void> clearTestData() async {
    // Delete test users
    final users = await _db.collection('users').where('uid', isGreaterThanOrEqualTo: 'test_user_').get();
    for (var doc in users.docs) {
      if (doc.id.startsWith('test_user_')) {
        await doc.reference.delete();
      }
    }

    // Delete all rides (Be careful: this might delete real data if not filtered)
    // For safety, we only delete rides where requesterUid starts with test_user_
    final rides = await _db.collection('rides').get();
    for (var doc in rides.docs) {
      final data = doc.data();
      final requesterUid = data['requesterUid'] as String?;
      if (requesterUid != null && requesterUid.startsWith('test_user_')) {
        await doc.reference.delete();
      }
    }
  }
}
