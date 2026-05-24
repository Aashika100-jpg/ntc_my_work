import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';

import '../../config/app_colors.dart';
import '../../widgets/shared_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _statusFilter = 'all'; // 'all', 'pending', 'solving', 'resolved'

  // NEW: MapController for programmatic zoom controls
  final MapController _mapController = MapController();

  void _performLogout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
  }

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

  // Programmatic Zoom Functions
  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 1.0);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 1.0);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.backgroundAlt,
          elevation: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NTC Command Center',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'Global Incident Dashboard',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.cyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.power_settings_new_rounded,
                color: AppColors.red,
              ),
              tooltip: 'Secure Logout',
              onPressed: () => _performLogout(context),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: AppColors.cyan,
            indicatorWeight: 3,
            labelColor: AppColors.cyan,
            unselectedLabelColor: AppColors.mutedText,
            tabs: [
              Tab(icon: Icon(Icons.radar_rounded), text: 'Incident Feed'),
              Tab(icon: Icon(Icons.map_rounded), text: 'Grid Radar Map'),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('network_reports')
              .orderBy('created_at', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'GRID FAILURE:\n${snapshot.error}',
                  style: const TextStyle(color: AppColors.red),
                  textAlign: TextAlign.center,
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              );
            }

            final allReports = snapshot.data?.docs ?? [];

            // Apply filtering logic
            final reports = _statusFilter == 'all'
                ? allReports
                : allReports
                      .where(
                        (doc) =>
                            (doc.data() as Map<String, dynamic>)['status'] ==
                            _statusFilter,
                      )
                      .toList();

            // Calculate live metrics
            final pendingCount = allReports
                .where(
                  (doc) =>
                      (doc.data() as Map<String, dynamic>)['status'] ==
                      'pending',
                )
                .length;
            final criticalCount = allReports.where((doc) {
              final d = doc.data() as Map<String, dynamic>;
              return d['status'] == 'pending' &&
                  (d['issue_type'] == 'noSignal' ||
                      (d['packet_loss'] ?? 0) > 80);
            }).length;

            return Column(
              children: [
                // --- LIVE METRICS HEADER ---
                Container(
                  color: AppColors.backgroundAlt,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Active Incidents',
                          value: pendingCount.toString(),
                          color: AppColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          title: 'Critical Hardware',
                          value: criticalCount.toString(),
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ),
                ),

                // --- FILTER CHIPS ---
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'All',
                          value: 'all',
                          groupValue: _statusFilter,
                          onChanged: (v) => setState(() => _statusFilter = v),
                        ),
                        _FilterChip(
                          label: 'Pending',
                          value: 'pending',
                          groupValue: _statusFilter,
                          onChanged: (v) => setState(() => _statusFilter = v),
                        ),
                        _FilterChip(
                          label: 'Fixing',
                          value: 'solving',
                          groupValue: _statusFilter,
                          onChanged: (v) => setState(() => _statusFilter = v),
                        ),
                        _FilterChip(
                          label: 'Resolved',
                          value: 'resolved',
                          groupValue: _statusFilter,
                          onChanged: (v) => setState(() => _statusFilter = v),
                        ),
                      ],
                    ),
                  ),
                ),

                // --- TAB VIEWS ---
                Expanded(
                  child: reports.isEmpty
                      ? const Center(
                          child: Text(
                            "GRID SECURE: No incidents matching filter.",
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        )
                      : TabBarView(
                          children: [
                            // TAB 1: INCIDENT FEED
                            ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: reports.length,
                              itemBuilder: (context, index) {
                                final doc = reports[index];
                                final data = doc.data() as Map<String, dynamic>;
                                final status = data['status'] ?? 'pending';
                                final issueType = data['issue_type'] ?? 'other';

                                // Telemetry Extractions
                                final towerId =
                                    data['tower_id'] ?? 'Unknown Node';
                                final dbm = data['dbm']?.toString() ?? 'N/A';
                                final packetLoss =
                                    data['packet_loss']?.toString() ?? '0';
                                final networkType =
                                    data['network_type'] ?? 'N/A';

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: NeonCard(
                                    borderColor: _getStatusColor(status),
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            _IssueBadge(issueType: issueType),
                                            _StatusIndicatorBadge(
                                              status: status,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),

                                        // Hardware Diagnostics Section
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              _DetailRow(
                                                icon: Icons.cell_tower_rounded,
                                                label: 'Node ID',
                                                value: towerId,
                                                valueColor: Colors.white,
                                              ),
                                              _DetailRow(
                                                icon:
                                                    Icons.network_check_rounded,
                                                label: 'Protocol',
                                                value: networkType,
                                                valueColor: AppColors.cyan,
                                              ),
                                              _DetailRow(
                                                icon: Icons.speed_rounded,
                                                label: 'RF Power',
                                                value: '$dbm dBm',
                                                valueColor: Colors.white,
                                              ),
                                              _DetailRow(
                                                icon:
                                                    Icons.warning_amber_rounded,
                                                label: 'Packet Loss',
                                                value: '$packetLoss%',
                                                valueColor:
                                                    int.parse(packetLoss) > 50
                                                    ? AppColors.red
                                                    : Colors.white,
                                              ),
                                            ],
                                          ),
                                        ),

                                        const SizedBox(height: 12),
                                        _DetailRow(
                                          icon: Icons.location_on_outlined,
                                          label: 'Region',
                                          value: data['location_name'] ?? 'N/A',
                                          valueColor: AppColors.mutedText,
                                        ),
                                        _DetailRow(
                                          icon: Icons.mail_outline_rounded,
                                          label: 'Reporter',
                                          value: data['user_email'] ?? 'N/A',
                                          valueColor: AppColors.mutedText,
                                        ),

                                        const Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          child: Divider(
                                            color: AppColors.border,
                                            height: 1,
                                          ),
                                        ),

                                        // Status Override Controls
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _StatusActionButton(
                                                label: 'PENDING',
                                                isActive: status == 'pending',
                                                activeColor: AppColors.red,
                                                onPressed: () => _updateStatus(
                                                  doc.id,
                                                  'pending',
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _StatusActionButton(
                                                label: 'FIXING',
                                                isActive: status == 'solving',
                                                activeColor: AppColors.amber,
                                                onPressed: () => _updateStatus(
                                                  doc.id,
                                                  'solving',
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _StatusActionButton(
                                                label: 'SOLVED',
                                                isActive: status == 'resolved',
                                                activeColor: Colors.green,
                                                onPressed: () => _updateStatus(
                                                  doc.id,
                                                  'resolved',
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),

                            // TAB 2: CLUSTERED RADAR MAP WITH CONTROLS
                            Stack(
                              children: [
                                FlutterMap(
                                  mapController:
                                      _mapController, // Wired up the MapController
                                  options: const MapOptions(
                                    initialCenter: LatLng(28.3949, 84.1240),
                                    initialZoom: 7.2,
                                    maxZoom: 18.0,
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                                      subdomains: const ['a', 'b', 'c', 'd'],
                                    ),
                                    MarkerClusterLayerWidget(
                                      options: MarkerClusterLayerOptions(
                                        maxClusterRadius: 50,
                                        size: const Size(50, 50),
                                        padding: const EdgeInsets.all(50),
                                        markers: reports.map((doc) {
                                          final data =
                                              doc.data()
                                                  as Map<String, dynamic>;
                                          final geoPoint =
                                              data['coordinates'] as GeoPoint?;
                                          final issueType =
                                              data['issue_type'] ?? 'other';
                                          final status =
                                              data['status'] ?? 'pending';

                                          if (geoPoint == null)
                                            return const Marker(
                                              point: LatLng(0, 0),
                                              child: SizedBox.shrink(),
                                            );

                                          return Marker(
                                            point: LatLng(
                                              geoPoint.latitude,
                                              geoPoint.longitude,
                                            ),
                                            width: 30,
                                            height: 30,
                                            child: _AdminMapMarker(
                                              color: _getMarkerColor(issueType),
                                              isResolved: status == 'resolved',
                                            ),
                                          );
                                        }).toList(),
                                        builder: (context, markers) {
                                          return Container(
                                            decoration: BoxDecoration(
                                              color: AppColors.red.withOpacity(
                                                0.85,
                                              ),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 2,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.red
                                                      .withOpacity(0.5),
                                                  blurRadius: 15,
                                                  spreadRadius: 2,
                                                ),
                                              ],
                                            ),
                                            child: Center(
                                              child: Text(
                                                markers.length.toString(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),

                                // --- THE NEW NEXT-LEVEL UI MAP CONTROLS ---
                                Positioned(
                                  right: 20,
                                  bottom: 30,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.backgroundAlt
                                          .withOpacity(0.95),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.3),
                                          blurRadius: 15,
                                          spreadRadius: 5,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            color: Colors.white,
                                          ),
                                          onPressed: _zoomIn,
                                          tooltip: 'Zoom In',
                                        ),
                                        Container(
                                          height: 1,
                                          width: 30,
                                          color: AppColors.border,
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_rounded,
                                            color: Colors.white,
                                          ),
                                          onPressed: _zoomOut,
                                          tooltip: 'Zoom Out',
                                        ),
                                      ],
                                    ),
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
    );
  }

  Color _getStatusColor(String status) {
    if (status == 'resolved') return Colors.green;
    if (status == 'solving') return AppColors.amber;
    return AppColors.red;
  }

  Future<void> _updateStatus(String documentId, String targetStatus) async {
    await FirebaseFirestore.instance
        .collection('network_reports')
        .doc(documentId)
        .update({'status': targetStatus});
  }
}

// --- UI HELPERS ---

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.color,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String groupValue;
  final ValueChanged<String> onChanged;

  const _FilterChip({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.cyan.withOpacity(0.2)
              : AppColors.backgroundAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.cyan : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.cyan : AppColors.mutedText,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.mutedText),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusActionButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onPressed;

  const _StatusActionButton({
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive ? activeColor : AppColors.surfaceAlt,
        foregroundColor: Colors.white,
        elevation: isActive ? 4 : 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _StatusIndicatorBadge extends StatelessWidget {
  final String status;
  const _StatusIndicatorBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color = status == 'resolved'
        ? Colors.green
        : (status == 'solving' ? AppColors.amber : AppColors.red);
    String text = status == 'resolved'
        ? 'RESOLVED'
        : (status == 'solving' ? 'FIXING' : 'PENDING');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _IssueBadge extends StatelessWidget {
  final String issueType;
  const _IssueBadge({required this.issueType});

  @override
  Widget build(BuildContext context) {
    Color color;
    String display;
    switch (issueType) {
      case 'noSignal':
        color = AppColors.red;
        display = 'NO SIGNAL';
        break;
      case 'slowInternet':
        color = AppColors.orange;
        display = 'SLOW INTERNET';
        break;
      case 'callDrops':
        color = AppColors.amber;
        display = 'CALL DROPS';
        break;
      default:
        color = AppColors.cyan;
        display = 'OTHER';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        display,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _AdminMapMarker extends StatelessWidget {
  final Color color;
  final bool isResolved;
  const _AdminMapMarker({required this.color, required this.isResolved});

  @override
  Widget build(BuildContext context) {
    final markerColor = isResolved ? Colors.green : color;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: markerColor.withOpacity(isResolved ? 0.1 : 0.25),
        boxShadow: isResolved
            ? null
            : [
                BoxShadow(
                  color: markerColor.withOpacity(0.4),
                  blurRadius: 12,
                  spreadRadius: 3,
                ),
              ],
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: markerColor,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: isResolved
              ? const Icon(Icons.check, size: 8, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}
