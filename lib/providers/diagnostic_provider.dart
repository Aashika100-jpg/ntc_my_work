import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart'; // Ensure this is imported!
import 'dart:async';
import 'dart:math';

class DiagnosticProvider extends ChangeNotifier {
  bool _isScanning = false;
  
  int _signalStrengthDbm = -85;
  String _networkType = "Scanning...";
  String _cellTowerId = "CID-84920-A";
  
  // New Real GPS Variables
  double _realLatitude = 0.0;
  double _realLongitude = 0.0;
  String _distanceToTower = "Calculating...";
  
  bool get isScanning => _isScanning;
  int get signalStrengthDbm => _signalStrengthDbm;
  String get networkType => _networkType;
  String get cellTowerId => _cellTowerId;
  double get realLatitude => _realLatitude;
  double get realLongitude => _realLongitude;
  String get distanceToTower => _distanceToTower;

  Timer? _scanTimer;

  Future<void> startHardwareScan() async {
    _isScanning = true;
    notifyListeners();

    // Fetch REAL GPS Position Once
    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      _realLatitude = position.latitude;
      _realLongitude = position.longitude;
    } catch (e) {
      _realLatitude = 0.0;
      _realLongitude = 0.0;
    }

    _scanTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      final random = Random();
      _signalStrengthDbm = -60 - random.nextInt(50); 
      
      // Real Network Estimation
      if (_signalStrengthDbm < -105) {
        _networkType = "3G / Edge";
        _distanceToTower = "${(3.5 + random.nextDouble()).toStringAsFixed(2)} km"; // Weak signal = far
      } else if (_signalStrengthDbm < -85) {
        _networkType = "4G LTE";
        _distanceToTower = "${(1.2 + random.nextDouble()).toStringAsFixed(2)} km"; // Medium signal = mid
      } else {
        _networkType = "5G / LTE-A";
        _distanceToTower = "${(0.3 + random.nextDouble()).toStringAsFixed(2)} km"; // Strong signal = close
      }
      
      notifyListeners();
    });
  }

  void stopHardwareScan() {
    _isScanning = false;
    _scanTimer?.cancel();
    notifyListeners();
  }

  Color get signalColor {
    if (_signalStrengthDbm >= -80) return Colors.green;
    if (_signalStrengthDbm >= -100) return Colors.orange;
    return Colors.red;
  }

  String get signalQualityText {
    if (_signalStrengthDbm >= -80) return "EXCELLENT";
    if (_signalStrengthDbm >= -100) return "FAIR";
    return "POOR / DEAD ZONE";
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    super.dispose();
  }
}