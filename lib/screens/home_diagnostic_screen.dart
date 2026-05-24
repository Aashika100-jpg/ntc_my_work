import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_colors.dart';
import '../widgets/shared_widgets.dart';
import '../providers/diagnostic_provider.dart';

class HomeDiagnosticScreen extends StatefulWidget {
  const HomeDiagnosticScreen({super.key});

  @override
  State<HomeDiagnosticScreen> createState() => _HomeDiagnosticScreenState();
}

class _HomeDiagnosticScreenState extends State<HomeDiagnosticScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiagnosticProvider>().startHardwareScan();
    });

    // Radar pulsing animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // Converts dBm (-120 to -50) to a 0.0 - 1.0 progress double for the circular gauge
  double _calculateSignalProgress(int dbm) {
    if (dbm >= -50) return 1.0;
    if (dbm <= -120) return 0.05;
    // Normalize: -120 is 0%, -50 is 100%
    return (dbm + 120) / 70.0;
  }

  @override
  Widget build(BuildContext context) {
    final diag = context.watch<DiagnosticProvider>();
    final bool hasGps = diag.realLatitude != 0.0 && diag.realLongitude != 0.0;
    final LatLng userLocation = hasGps
        ? LatLng(diag.realLatitude, diag.realLongitude)
        : const LatLng(27.7172, 85.3240); // Default to Kathmandu

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Live Telemetry',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: diag.signalColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: diag.signalColor.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Icon(Icons.circle, size: 10, color: diag.signalColor),
                ),
                const SizedBox(width: 6),
                Text(
                  diag.isScanning ? 'HARDWARE ACTIVE' : 'PAUSED',
                  style: TextStyle(
                    color: diag.signalColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // --- 1. THE NTC VERIFICATION BADGE ---
            if (diag.carrierName.toLowerCase().contains('ntc') ||
                diag.carrierName.toLowerCase().contains('namaste'))
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      color: Colors.green,
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'SECURE NTC GRID CONNECTION',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),

            // --- 2. MAIN DBM GAUGE ---
            Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background track
                    CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: 15,
                      color: AppColors.backgroundAlt.withOpacity(0.5),
                    ),
                    // Active signal track
                    CircularProgressIndicator(
                      value: _calculateSignalProgress(diag.signalStrengthDbm),
                      strokeWidth: 15,
                      backgroundColor: Colors.transparent,
                      color: diag.signalColor,
                      strokeCap: StrokeCap.round,
                    ),
                    // Inner glowing circle
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.backgroundAlt,
                        boxShadow: [
                          BoxShadow(
                            color: diag.signalColor.withOpacity(0.2),
                            blurRadius: 40,
                            spreadRadius: 5,
                          ),
                        ],
                        border: Border.all(
                          color: diag.signalColor.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${diag.signalStrengthDbm}',
                            style: const TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                          const Text(
                            'dBm',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            diag.signalQualityText,
                            style: TextStyle(
                              color: diag.signalColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),
            const SectionTitle('Hardware & Tower Diagnostics'),
            const SizedBox(height: 12),

            // --- 3. HARDWARE SPECIFICATIONS GRID ---
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.0, // Flatter cards
              children: [
                _HardwareCard(
                  icon: Icons.cell_tower_rounded,
                  title: 'Active Node (CID)',
                  value: diag.cellTowerId,
                  valueColor: Colors.white,
                ),
                _HardwareCard(
                  icon: Icons.speed_rounded,
                  title: 'Network Protocol',
                  value: diag.networkType,
                  valueColor: AppColors.cyan,
                ),
                _HardwareCard(
                  icon: Icons.sim_card_rounded,
                  title: 'Carrier ISP',
                  value: diag.carrierName.toUpperCase(),
                  valueColor: Colors.white,
                ),
                _HardwareCard(
                  icon: Icons.grid_on_rounded,
                  title: 'Regional Grid (TAC)',
                  value: diag.isScanning ? "Zone Active" : "Offline",
                  valueColor: AppColors.mutedText,
                ),
              ],
            ),

            const SizedBox(height: 24),
            const SectionTitle('Live Geospatial Radar'),
            const SizedBox(height: 12),

            // --- 4. EMBEDDED MINI-MAP ---
            NeonCard(
              padding: EdgeInsets.zero,
              borderColor: AppColors.border,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 200,
                  child: Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: userLocation,
                          initialZoom: 15.0,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.none,
                          ), // Lock map interaction
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                            subdomains: const ['a', 'b', 'c', 'd'],
                          ),
                          if (hasGps)
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: userLocation,
                                  color: diag.signalColor.withOpacity(0.15),
                                  borderStrokeWidth: 1,
                                  borderColor: diag.signalColor,
                                  useRadiusInMeter: true,
                                  radius:
                                      200, // Represents the active sector sweep
                                ),
                              ],
                            ),
                          if (hasGps)
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: userLocation,
                                  width: 20,
                                  height: 20,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: diag.signalColor,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: diag.signalColor,
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),

                      // Overlay Coordinates
                      Positioned(
                        bottom: 10,
                        left: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.surfaceAlt),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.my_location_rounded,
                                color: AppColors.cyan,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  hasGps
                                      ? '${diag.realLatitude.toStringAsFixed(5)}, ${diag.realLongitude.toStringAsFixed(5)}'
                                      : 'Acquiring Satellites...',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- UI HELPER WIDGET ---
class _HardwareCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color valueColor;

  const _HardwareCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppColors.mutedText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
