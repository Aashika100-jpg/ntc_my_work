// lib/screens/map_screen.dart
// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../config/app_colors.dart';
import '../providers/map_filter_provider.dart';
import 'filters_screen.dart'; // Import your FiltersScreen

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  Color _getMarkerColor(String issueType) {
    switch (issueType) {
      case 'noSignal':
        return AppColors.red;
      case 'slowInternet':
        return AppColors.orange;
      case 'callDrops':
        return AppColors.amber;
      default:
        return AppColors.cyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch the filter state
    final filters = context.watch<MapFilterProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('network_reports')
                .snapshots(),
            builder: (context, snapshot) {
              List<Marker> reportMarkers = [];

              if (snapshot.hasData) {
                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final geoPoint = data['coordinates'] as GeoPoint?;
                  final issueType = data['issue_type'] as String? ?? 'other';

                  // Timestamp Filtering Logic
                  final createdAt = data['created_at'] as Timestamp?;
                  if (createdAt != null) {
                    final reportTime = createdAt.toDate();
                    final now = DateTime.now();
                    final diff = now.difference(reportTime);

                    bool shouldShow = true;
                    // _timeRange mapping: 0.0 = 1 Hour, 1.0 = 24 Hours, 2.0 = 7 Days, 3.0 = All Time (Custom)
                    if (filters.timeRange == 0.0 && diff.inHours > 1) {
                      shouldShow = false;
                    } else if (filters.timeRange <= 1.0 && diff.inHours > 24) {
                      shouldShow = false;
                    } else if (filters.timeRange <= 2.0 && diff.inDays > 7) {
                      shouldShow = false;
                    }

                    if (geoPoint != null && shouldShow) {
                      reportMarkers.add(
                        Marker(
                          point: LatLng(geoPoint.latitude, geoPoint.longitude),
                          width: 40,
                          height: 40,
                          // If 'quality' toggle is off, make all markers the same color
                          child: _GlowingMarker(
                            color: filters.quality
                                ? _getMarkerColor(issueType)
                                : AppColors.cyan,
                          ),
                        ),
                      );
                    }
                  }
                }
              }

              return FlutterMap(
                options: const MapOptions(
                  initialCenter: LatLng(28.3949, 84.1240),
                  initialZoom: 7.0,
                  minZoom: 5.0,
                  maxZoom: 18.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                    subdomains: const ['a', 'b', 'c', 'd'],
                    userAgentPackageName: 'com.ntc.mywork',
                  ),

                  // Only show markers if the 'heatmap' toggle is active
                  if (filters.heatmap) MarkerLayer(markers: reportMarkers),
                ],
              );
            },
          ),

          // Header with Filter Button
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.backgroundAlt.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.satellite_alt_rounded,
                    color: AppColors.cyan,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Live Network Status',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  const _LiveIndicator(),
                  const SizedBox(width: 12),

                  // --- THE FILTER BUTTON ---
                  GestureDetector(
                    onTap: () {
                      // Navigate to the Filters Screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FiltersScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Keep your _GlowingMarker and _LiveIndicator classes here...
class _GlowingMarker extends StatelessWidget {
  final Color color;
  const _GlowingMarker({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.3), // Outer glow
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.5),
            blurRadius: 15,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color, // Solid inner core
            border: Border.all(color: Colors.white, width: 2),
          ),
        ),
      ),
    );
  }
}

class _LiveIndicator extends StatelessWidget {
  const _LiveIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
      ),
      child: const Row(
        children: [
          Icon(Icons.circle, color: Colors.red, size: 8),
          SizedBox(width: 4),
          Text(
            'LIVE',
            style: TextStyle(
              color: Colors.red,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
