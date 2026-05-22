import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/network_report.dart';

class ReportRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> submitReport(NetworkReport report) async {
    try {
      await _db.collection('network_reports').add(report.toFirestore());
    } catch (e) {
      throw Exception(
        'Failed to communicate with the server. Please try again.',
      );
    }
  }
}
