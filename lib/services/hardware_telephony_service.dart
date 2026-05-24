import 'package:flutter/services.dart';

class HardwareTelemetryData {
  final String carrier;
  final int dbm;
  final String towerId;
  final String gridId; // TAC/LAC
  final String networkType;
  final String? error;

  HardwareTelemetryData({
    required this.carrier,
    required this.dbm,
    required this.towerId,
    required this.gridId,
    required this.networkType,
    this.error,
  });
}

class HardwareTelephonyService {
  static const platform = MethodChannel('com.ntc.mywork/telephony');

  Future<HardwareTelemetryData> fetchRealHardwareData() async {
    try {
      final Map<dynamic, dynamic> result = await platform.invokeMethod(
        'getHardwareTelemetry',
      );

      if (result.containsKey('error')) {
        return HardwareTelemetryData(
          carrier: "Error",
          dbm: -120,
          towerId: "N/A",
          gridId: "N/A",
          networkType: "Error",
          error: result['error'],
        );
      }

      return HardwareTelemetryData(
        carrier: result['carrier'] ?? 'Unknown',
        dbm: result['dbm'] ?? -120,
        towerId: result['tower_id'] ?? 'Unknown',
        gridId: result['grid_id'] ?? 'Unknown',
        networkType: result['network_type'] ?? 'Unknown',
      );
    } on PlatformException catch (e) {
      return HardwareTelemetryData(
        carrier: "Error",
        dbm: -120,
        towerId: "N/A",
        gridId: "N/A",
        networkType: "Error",
        error: e.message,
      );
    }
  }
}
