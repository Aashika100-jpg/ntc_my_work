import 'package:flutter/material.dart';

class MapFilterProvider extends ChangeNotifier {
  // Default values
  bool _heatmap = true;
  bool _quality = true;
  bool _clusters = true;

  // 0.0 = 1 Hour, 1.0 = 24 Hours, 2.0 = 7 Days, 3.0 = Custom/All
  double _timeRange = 1.0;

  // Getters
  bool get heatmap => _heatmap;
  bool get quality => _quality;
  bool get clusters => _clusters;
  double get timeRange => _timeRange;

  // Setters
  void toggleHeatmap(bool value) {
    _heatmap = value;
    notifyListeners();
  }

  void toggleQuality(bool value) {
    _quality = value;
    notifyListeners();
  }

  void toggleClusters(bool value) {
    _clusters = value;
    notifyListeners();
  }

  void setTimeRange(double value) {
    _timeRange = value;
    notifyListeners();
  }

  // Reset function
  void resetFilters() {
    _heatmap = true;
    _quality = true;
    _clusters = true;
    _timeRange = 1.0; // Reset to 24 Hours
    notifyListeners();
  }
}
