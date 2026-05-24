import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_colors.dart';
import '../widgets/shared_widgets.dart';
import '../providers/report_provider.dart';
import '../providers/diagnostic_provider.dart';
import '../models/network_report.dart';

class ReportSubmissionScreen extends StatelessWidget {
  const ReportSubmissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reportProvider = context.watch<ReportProvider>();
    final diag = context.watch<DiagnosticProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Log Incident',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1,
          ),
        ),
        actions: [
          // Background Sync Indicator
          if (reportProvider.isSyncing)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cyan.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cyan.withOpacity(0.5)),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      color: AppColors.cyan,
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'SYNCING VAULT',
                    style: TextStyle(
                      color: AppColors.cyan,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Select the primary network anomaly:',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- 1. PREMIUM SELECTION GRID ---
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.05,
                    children: [
                      _IssueCard(
                        title: 'No Signal',
                        icon: Icons
                            .signal_cellular_connected_no_internet_0_bar_rounded,
                        color: AppColors.red,
                        isSelected:
                            reportProvider.selectedIssue == IssueType.noSignal,
                        onTap: () =>
                            reportProvider.selectIssue(IssueType.noSignal),
                      ),
                      _IssueCard(
                        title: 'Slow Internet',
                        icon: Icons.speed_rounded,
                        color: AppColors.orange,
                        isSelected:
                            reportProvider.selectedIssue ==
                            IssueType.slowInternet,
                        onTap: () =>
                            reportProvider.selectIssue(IssueType.slowInternet),
                      ),
                      _IssueCard(
                        title: 'Call Drops',
                        icon: Icons.phone_disabled_rounded,
                        color: AppColors.amber,
                        isSelected:
                            reportProvider.selectedIssue == IssueType.callDrops,
                        onTap: () =>
                            reportProvider.selectIssue(IssueType.callDrops),
                      ),
                      _IssueCard(
                        title: 'Other Issue',
                        icon: Icons.build_circle_rounded,
                        color: AppColors.cyan,
                        isSelected:
                            reportProvider.selectedIssue == IssueType.other,
                        onTap: () =>
                            reportProvider.selectIssue(IssueType.other),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),
                  const SectionTitle('Diagnostic Payload Security'),
                  const SizedBox(height: 12),

                  // --- 2. LIVE TELEMETRY PAYLOAD PREVIEW ---
                  NeonCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: AppColors.border,
                    child: Column(
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.shield_rounded,
                              color: Colors.green,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'The following hardware data will be encrypted and attached to this report:',
                                style: TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(color: AppColors.border, height: 1),
                        ),
                        _PayloadRow(
                          icon: Icons.cell_tower_rounded,
                          label: 'Target Node',
                          value: diag.cellTowerId,
                        ),
                        _PayloadRow(
                          icon: Icons.network_check_rounded,
                          label: 'Hardware Signal',
                          value: '${diag.signalStrengthDbm} dBm',
                        ),
                        _PayloadRow(
                          icon: Icons.my_location_rounded,
                          label: 'Coordinates',
                          value: diag.realLatitude == 0.0
                              ? 'Acquiring...'
                              : '${diag.realLatitude.toStringAsFixed(4)}, ${diag.realLongitude.toStringAsFixed(4)}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // --- 3. THE SMART SUBMIT BUTTON ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.backgroundAlt,
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: PrimaryButton(
                label: reportProvider.isLoading
                    ? 'ANALYZING & VAULTING...'
                    : 'ENCRYPT & SUBMIT LOG',
                icon: reportProvider.isLoading
                    ? Icons.radar_rounded
                    : Icons.lock_outline_rounded,
                onPressed:
                    (reportProvider.selectedIssue == IssueType.none ||
                        reportProvider.isLoading)
                    ? null
                    : () async {
                        try {
                          bool success = await reportProvider
                              .submitCurrentReport();
                          if (success && context.mounted) {
                            _showSuccessBottomSheet(context);
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: ${e.toString()}'),
                                backgroundColor: AppColors.red,
                              ),
                            );
                          }
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // A premium confirmation screen instead of a basic SnackBar
  void _showSuccessBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.backgroundAlt,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.green.withOpacity(0.15),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Colors.green,
                    size: 60,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Report Secured',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your network diagnostic has been stored. If you are offline, it will automatically sync to NTC servers when connectivity is restored.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cyan,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'ACKNOWLEDGE',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --- UI HELPERS ---

class _PayloadRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _PayloadRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.mutedText),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _IssueCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 15)]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 36,
              color: isSelected ? color : AppColors.mutedText,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.mutedText,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
