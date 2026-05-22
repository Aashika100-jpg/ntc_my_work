import 'package:cloud_firestore/cloud_firestore.dart';

enum IssueType { noSignal, slowInternet, callDrops, other, none }

class NetworkReport {
  final String? id;
  final String userId;
  final String userEmail; // New authenticated field
  final IssueType issueType;
  final String locationName;
  final double latitude;
  final double longitude;
  final String signalStrength;
  final DateTime? createdAt;

  NetworkReport({
    this.id,
    required this.userId,
    required this.userEmail,
    required this.issueType,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.signalStrength,
    this.createdAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'user_email': userEmail, // Saves real email to database
      'issue_type': issueType.name,
      'location_name': locationName, // Saves actual town/city name to database
      'coordinates': GeoPoint(latitude, longitude),
      'signal_strength': signalStrength,
      'created_at': FieldValue.serverTimestamp(),
      'status': 'pending', 
    };
  }
}