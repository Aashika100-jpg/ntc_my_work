import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_colors.dart';
import '../widgets/shared_widgets.dart';
import '../providers/report_provider.dart';
import '../models/network_report.dart';

class ReportSubmissionScreen extends StatelessWidget {
  const ReportSubmissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reportProvider = context.watch<ReportProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Report an Issue', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Select the network anomaly you are experiencing:',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 20),
                  
                  // PREMIUM SELECTION GRID
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.1,
                    children: [
                      _IssueCard(
                        title: 'No Signal',
                        icon: Icons.signal_cellular_connected_no_internet_0_bar_rounded,
                        color: AppColors.red,
                        isSelected: reportProvider.selectedIssue == IssueType.noSignal,
                        onTap: () => reportProvider.selectIssue(IssueType.noSignal),
                      ),
                      _IssueCard(
                        title: 'Slow Internet',
                        icon: Icons.speed_rounded,
                        color: AppColors.orange,
                        isSelected: reportProvider.selectedIssue == IssueType.slowInternet,
                        onTap: () => reportProvider.selectIssue(IssueType.slowInternet),
                      ),
                      _IssueCard(
                        title: 'Call Drops',
                        icon: Icons.phone_disabled_rounded,
                        color: AppColors.amber,
                        isSelected: reportProvider.selectedIssue == IssueType.callDrops,
                        onTap: () => reportProvider.selectIssue(IssueType.callDrops),
                      ),
                      _IssueCard(
                        title: 'Other Issue',
                        icon: Icons.build_circle_rounded,
                        color: AppColors.cyan,
                        isSelected: reportProvider.selectedIssue == IssueType.other,
                        onTap: () => reportProvider.selectIssue(IssueType.other),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 32),
                  const NeonCard(
                    child: Row(
                      children: [
                        Icon(Icons.satellite_alt_rounded, color: AppColors.cyan),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your exact GPS coordinates and network state will be extracted and attached securely.',
                            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
            
            // BOTTOM SUBMIT BUTTON
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.backgroundAlt,
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, -5))
                ],
              ),
              child: PrimaryButton(
                label: reportProvider.isLoading ? 'LOCATING & SUBMITTING...' : 'SUBMIT REPORT',
                icon: reportProvider.isLoading ? Icons.radar_rounded : Icons.send_rounded,
                onPressed: (reportProvider.selectedIssue == IssueType.none || reportProvider.isLoading) 
                  ? null 
                  : () async {
                      try {
                        // Triggers the Provider which now handles User ID and GPS internally
                        bool success = await reportProvider.submitCurrentReport();
                        if (success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Report submitted securely to NTC Servers!'), backgroundColor: Colors.green),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString()), backgroundColor: AppColors.red),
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
}

class _IssueCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _IssueCard({required this.title, required this.icon, required this.color, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : AppColors.border, width: isSelected ? 2 : 1),
          boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 15)] : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: isSelected ? color : AppColors.mutedText),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(color: isSelected ? Colors.white : AppColors.mutedText, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }
}