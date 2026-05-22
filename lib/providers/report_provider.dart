import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart'; // Geocoding addition
import 'package:firebase_auth/firebase_auth.dart';
import '../models/network_report.dart';
import '../repositories/report_repository.dart';

class ReportProvider extends ChangeNotifier {
  final ReportRepository _repository = ReportRepository();
  IssueType _selectedIssue = IssueType.none;
  bool _isLoading = false;

  IssueType get selectedIssue => _selectedIssue;
  bool get isLoading => _isLoading;

  void selectIssue(IssueType issue) {
    _selectedIssue = issue;
    notifyListeners();
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Location services are disabled.');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied)
        return Future.error('Location permissions are denied');
    }
    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permissions are permanently denied.');
    }
    return await Geolocator.getCurrentPosition();
  }

  Future<bool> submitCurrentReport() async {
    if (_selectedIssue == IssueType.none) return false;

    _isLoading = true;
    notifyListeners();

    try {
      // 1. Capture authenticated user information from the session
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) throw Exception("No active session found.");

      // 2. Query high-precision GPS positioning hardware
      Position position = await _determinePosition();

      // 3. Process coordinates into functional regional address names
      String calculatedPlaceName = "Unknown Location, Nepal";
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final Placemark place = placemarks.first;
          final String neighborhood =
              place.locality ??
              place.subLocality ??
              place.thoroughfare ??
              "Active Grid Zone";
          final String administrativeArea = place.administrativeArea ?? "Nepal";
          calculatedPlaceName = "$neighborhood, $administrativeArea";
        }
      } catch (e) {
        // Fallback strategy if phone remains fully offline during field testing
        calculatedPlaceName =
            "Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}";
      }

      // 4. Bundle properties to transmit directly to data stream
      final report = NetworkReport(
        userId: currentUser.uid,
        userEmail: currentUser.email ?? 'anonymous@ntc.com',
        issueType: _selectedIssue,
        locationName: calculatedPlaceName,
        latitude: position.latitude,
        longitude: position.longitude,
        signalStrength: 'Unknown',
      );

      await _repository.submitReport(report);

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
}
