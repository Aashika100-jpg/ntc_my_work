import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_ping/dart_ping.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/network_report.dart'; // Crucial for IssueType enum
import '../services/local_database_service.dart';
import '../services/hardware_telephony_service.dart';

class ReportProvider extends ChangeNotifier {
  final LocalDatabaseService _localDb = LocalDatabaseService.instance;
  final HardwareTelephonyService _telephony = HardwareTelephonyService();

  // --- 1. THE UI STATE (Fixed!) ---
  IssueType _selectedIssue = IssueType.none;
  bool _isLoading = false;
  bool _isSyncing = false;

  IssueType get selectedIssue => _selectedIssue;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;

  void selectIssue(IssueType issue) {
    _selectedIssue = issue;
    notifyListeners();
  }

  // --- 2. GPS HARDWARE CALL ---
  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Location services disabled.');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied)
        return Future.error('Location permissions denied');
    }
    if (permission == LocationPermission.deniedForever)
      return Future.error('Location permissions permanently denied.');

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  // --- 3. ACTIVE PING TEST ---
  Future<Map<String, int>> _runActivePingTest() async {
    int latency = 999;
    int packetLoss = 100;
    try {
      final ping = Ping('8.8.8.8', count: 2, timeout: 1);
      await for (final PingData data in ping.stream) {
        if (data.summary != null) {
          packetLoss = data.summary!.transmitted == 0
              ? 100
              : ((data.summary!.transmitted - data.summary!.received) /
                        data.summary!.transmitted *
                        100)
                    .toInt();
          latency = data.summary!.time?.inMilliseconds ?? 999;
        }
      }
    } catch (e) {
      // If ping fails entirely, defaults to 100% packet loss remain
    }
    return {'latency': latency, 'packet_loss': packetLoss};
  }

  // --- 4. THE MAIN SUBMIT METHOD ---
  Future<bool> submitCurrentReport() async {
    if (_selectedIssue == IssueType.none) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No active session found.");

      // A. Get High-Precision GPS
      Position position = await _determinePosition();

      // B. Reverse Geocode for City/Neighborhood Name
      String locationName = "Unknown Location, Nepal";
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          locationName =
              "${place.locality ?? place.subLocality ?? place.thoroughfare ?? 'Active Grid'}, ${place.administrativeArea ?? 'Nepal'}";
        }
      } catch (e) {
        locationName =
            "Lat: ${position.latitude.toStringAsFixed(3)}, Lng: ${position.longitude.toStringAsFixed(3)}";
      }

      // C. Fetch exact hardware tower ID
      final hardware = await _telephony.fetchRealHardwareData();

      // D. Run active payload test
      final networkTest = await _runActivePingTest();

      // E. Build the offline-ready payload
      final reportData = {
        'user_id': user.uid,
        'user_email': user.email ?? 'anonymous',
        'issue_type':
            _selectedIssue.name, // Saves "noSignal", "slowInternet", etc.
        'location_name': locationName,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'dbm': hardware.dbm,
        'tower_id': hardware.towerId,
        'network_type': hardware.networkType,
        'packet_loss': networkTest['packet_loss'],
        'latency_ms': networkTest['latency'],
        'created_at': DateTime.now().toIso8601String(),
      };

      // F. SAVE LOCALLY FIRST (Dead Zone Protocol)
      await _localDb.cacheReportLocally(reportData);

      // G. Attempt to sync immediately
      await triggerBackgroundSync();

      // H. Reset UI on success
      _selectedIssue = IssueType.none;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // --- 5. THE SYNC ENGINE ---
  Future<void> triggerBackgroundSync() async {
    if (_isSyncing) return;

    // Check if we actually have internet before trying Firebase
    final connectivityResult = await (Connectivity().checkConnectivity());
    if (connectivityResult == ConnectivityResult.none) return;

    _isSyncing = true;
    notifyListeners();

    try {
      final pendingReports = await _localDb.getPendingReports();

      for (var report in pendingReports) {
        Map<String, dynamic> firestorePayload = Map.from(report);
        firestorePayload.remove('id'); // Remove local SQLite ID
        firestorePayload['coordinates'] = GeoPoint(
          report['latitude'],
          report['longitude'],
        );
        firestorePayload['status'] = 'pending';
        firestorePayload['created_at'] = FieldValue.serverTimestamp();

        // Upload to NTC Servers
        await FirebaseFirestore.instance
            .collection('network_reports')
            .add(firestorePayload);

        // Delete from local vault once successful
        await _localDb.deleteReport(report['id']);
      }
    } catch (e) {
      debugPrint("Background sync paused: $e");
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
