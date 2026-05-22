import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_colors.dart';
import '../widgets/shared_widgets.dart';
import '../providers/map_filter_provider.dart';

class FiltersScreen extends StatelessWidget {
  const FiltersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Wrapped in Scaffold
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.background, AppColors.backgroundAlt],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Consumer<MapFilterProvider>(
            builder: (context, filterState, child) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.mutedText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Advanced Filters',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => filterState.resetFilters(),
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            color: AppColors.cyan,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const NeonCard(child: SectionTitle('Map Data & Layers')),
                  const SizedBox(height: 12),
                  NeonCard(
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Heatmap',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          activeColor: AppColors.cyan,
                          value: filterState.heatmap,
                          onChanged: (v) => filterState.toggleHeatmap(v),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Network Quality',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          activeColor: AppColors.cyan,
                          value: filterState.quality,
                          onChanged: (v) => filterState.toggleQuality(v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  NeonCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle('Time range'),
                        Slider(
                          value: filterState.timeRange,
                          min: 0,
                          max: 3,
                          divisions: 3,
                          activeColor: AppColors.cyan,
                          onChanged: (v) => filterState.setTimeRange(v),
                        ),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '1H',
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              '24H',
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              '7D',
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              'All',
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
