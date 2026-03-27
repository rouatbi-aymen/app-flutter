import 'package:flutter/material.dart';
import '../models/pv_data.dart';
import '../services/esp32_service.dart';

class DataProvider with ChangeNotifier {
  final Esp32Service _esp32Service = Esp32Service();

  PvData _currentData = PvData.empty();
  PvData get currentData => _currentData;

  final List<PvData> _history = [];
  List<PvData> get history => _history;

  final List<PredictionData> _predictions = [];
  List<PredictionData> get predictions => _predictions;

  bool _isConnected = false;
  bool get isConnected => _isConnected;
  
  List<String> _alerts = [];
  List<String> get alerts => _alerts;

  void connectAndStart() {
    _isConnected = true;
    
    // Pré-remplir l'historique avec 24h de données simulées
    final historicalData = _esp32Service.generateHistoricalData();
    _history.addAll(historicalData);
    if (historicalData.isNotEmpty) {
      _currentData = historicalData.last;
    }
    
    _esp32Service.onDataReceived = (PvData data) {
      _currentData = data;
      _history.add(data);
      
      // Keep only last 20000 points in memory for history chart to avoid OOM
      if (_history.length > 20000) {
        _history.removeAt(0);
      }
      
      _checkAlerts(data);
      _generateMockPredictions(data);
      
      notifyListeners();
    };
    _esp32Service.startMockStream();
    notifyListeners();
  }

  void disconnect() {
    _esp32Service.stopStream();
    _isConnected = false;
    notifyListeners();
  }

  void _checkAlerts(PvData data) {
    _alerts.clear();
    if (data.pPv < 50 && data.irradiance > 500) {
      _alerts.add("Warning: PV Production is unusually low given the current irradiance.");
    }
    if (data.temperature > 40) {
      _alerts.add("Alert: High Panel Temperature detected.");
    }
  }

  void _generateMockPredictions(PvData data) {
    _predictions.clear();
    // Generate 5 future points (mocking ML Output)
    for (int i = 1; i <= 5; i++) {
      _predictions.add(
        PredictionData(
          predictedVPv: data.vPv * (1 + (0.02 * i)), 
          predictedIPv: data.iPv * (1 - (0.01 * i)),
          predictedPPv: (data.vPv * (1 + (0.02 * i))) * (data.iPv * (1 - (0.01 * i))),
          targetTime: data.timestamp.add(Duration(minutes: i * 15)),
        )
      );
    }
  }
}
