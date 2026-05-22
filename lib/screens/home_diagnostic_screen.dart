import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_colors.dart';
import '../widgets/shared_widgets.dart';
import '../providers/diagnostic_provider.dart';

class HomeDiagnosticScreen extends StatefulWidget {
  const HomeDiagnosticScreen({super.key});

  @override
  State<HomeDiagnosticScreen> createState() => _HomeDiagnosticScreenState();
}

class _HomeDiagnosticScreenState extends State<HomeDiagnosticScreen> {
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiagnosticProvider>().startHardwareScan();
    });
  }

  @override
  Widget build(BuildContext context) {
    final diag = context.watch<DiagnosticProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Telemetry Dashboard', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: diag.signalColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: diag.signalColor),
            ),
            child: Row(
              children: [
                Icon(Icons.circle, size: 10, color: diag.signalColor),
                const SizedBox(width: 6),
                Text(diag.isScanning ? 'LIVE' : 'PAUSED', style: TextStyle(color: diag.signalColor, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          )
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 240, height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle, color: AppColors.backgroundAlt,
                  boxShadow: [BoxShadow(color: diag.signalColor.withOpacity(0.15), blurRadius: 40, spreadRadius: 10)],
                  border: Border.all(color: diag.signalColor.withOpacity(0.5), width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cell_tower_rounded, size: 40, color: diag.signalColor),
                    const SizedBox(height: 8),
                    Text('${diag.signalStrengthDbm}', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.white, height: 1.0)),
                    const Text('dBm', style: TextStyle(color: AppColors.mutedText, fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: diag.signalColor.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                      child: Text(diag.signalQualityText, style: TextStyle(color: diag.signalColor, fontWeight: FontWeight.w900, fontSize: 12)),
                    )
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            const SectionTitle('Live Geographic & Hardware Data'),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: NeonCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.network_cell_rounded, color: AppColors.cyan),
                        const SizedBox(height: 12),
                        const Text('Network State', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                        Text(diag.networkType, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: NeonCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.compare_arrows_rounded, color: AppColors.cyan),
                        const SizedBox(height: 12),
                        const Text('Distance to Node', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                        Text(diag.distanceToTower, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            NeonCard(
              child: Row(
                children: [
                  const Icon(Icons.satellite_alt_rounded, color: AppColors.cyan, size: 28),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Real-Time GPS Coordinates', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                      Text(
                        diag.realLatitude == 0.0 ? 'Locating Satellites...' : '${diag.realLatitude.toStringAsFixed(5)}, ${diag.realLongitude.toStringAsFixed(5)}',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}