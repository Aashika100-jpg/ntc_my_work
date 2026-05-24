import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../services/hardware_telephony_service.dart';

class DiagnosticProvider extends ChangeNotifier {
  final HardwareTelephonyService _telephonyService = HardwareTelephonyService();

  bool _isScanning = false;
  int _signalStrengthDbm = -120;
  String _networkType = "Scanning hardware...";
  String _cellTowerId = "Locating Node...";
  String _carrierName = "Connecting...";

  double _realLatitude = 0.0;
  double _realLongitude = 0.0;

  bool get isScanning => _isScanning;
  int get signalStrengthDbm => _signalStrengthDbm;
  String get networkType => _networkType;
  String get cellTowerId => _cellTowerId;
  String get carrierName => _carrierName;
  double get realLatitude => _realLatitude;
  double get realLongitude => _realLongitude;

  Timer? _scanTimer;

  Future<void> startHardwareScan() async {
    _isScanning = true;
    notifyListeners();

    // 1. Request GPS Permission (Required for both Lat/Lng AND Tower IDs)
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      try {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        _realLatitude = position.latitude;
        _realLongitude = position.longitude;
      } catch (e) {
        // Handle GPS error silently for the UI
      }
    }

    // 2. Start polling the physical radio hardware every 3 seconds
    _scanTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      final telemetry = await _telephonyService.fetchRealHardwareData();

      _carrierName = telemetry.carrier;
      _signalStrengthDbm = telemetry.dbm;
      _networkType = telemetry.networkType;

      // Pro-Level UI Polish: If Tower ID is a massive number, format it nicely
      _cellTowerId = telemetry.towerId != "Unknown Tower"
          ? "eNodeB: ${telemetry.towerId}"
          : "Node Hidden";

      // OPTIONAL NTC FILTER:
      // if (!_carrierName.toLowerCase().contains('ntc') && !_carrierName.toLowerCase().contains('namaste')) {
      //    _networkType = "NON-NTC SIM DETECTED";
      // }

      notifyListeners();
    });
  }

  void stopHardwareScan() {
    _isScanning = false;
    _scanTimer?.cancel();
    notifyListeners();
  }

  Color get signalColor {
    if (_signalStrengthDbm >= -80 && _signalStrengthDbm < 0)
      return Colors.green;
    if (_signalStrengthDbm >= -105 && _signalStrengthDbm < 0)
      return Colors.orange;
    return Colors.red;
  }

  String get signalQualityText {
    if (_signalStrengthDbm >= -80 && _signalStrengthDbm < 0) return "EXCELLENT";
    if (_signalStrengthDbm >= -105 && _signalStrengthDbm < 0) return "FAIR";
    return "POOR / DEAD ZONE";
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    super.dispose();
  }
}
