import 'dart:async';

import 'package:flutter/material.dart';
import '../models/pv_data.dart';
import '../services/esp32_service.dart';
import '../services/firebase_service.dart';
import '../services/firestore_realtime_service.dart';
import '../services/measurement_scheduler.dart';

class DataProvider with ChangeNotifier {
  final Esp32Service _esp32Service = Esp32Service();
  final FirebaseService _firebaseService = FirebaseService();
  final FirestoreRealtimeService _realtimeService = FirestoreRealtimeService();

  MeasurementScheduler? _scheduler;

  void setScheduler(MeasurementScheduler scheduler) {
    _scheduler = scheduler;
  }

  // ── Core data state ────────────────────────────────────────────────────────
  PvData _currentData = PvData.empty();
  PvData get currentData => _currentData;

  final List<PvData> _history = [];
  List<PvData> get history => _history;

  final List<PredictionData> _predictions = [];
  List<PredictionData> get predictions => _predictions;

  // ── Financial & Environmental ─────────────────────────────────────────────
  double _totalEnergyKwh = 0.0;
  double get totalEnergyKwh => _totalEnergyKwh;

  double get totalEarningsTnd => _totalEnergyKwh * 0.25; // 0.25 TND per kWh
  double get co2SavedKg => _totalEnergyKwh * 0.5; // 0.5 kg CO2 per kWh
  int get treesSaved => (co2SavedKg / 21).floor(); // 1 tree ~ 21 kg CO2/yr
  
  DateTime? _lastReadingTime;

  // ── Connection / Loading / Error state ────────────────────────────────────
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  List<String> _alerts = [];
  List<String> get alerts => _alerts;

  // ── Firebase mode flag ────────────────────────────────────────────────────
  /// When true the provider streams from Firebase RTDB and persists to Firestore.
  /// Falls back to mock ESP32 stream when false (or when RTDB is empty).
  bool _isFirebaseMode = true;
  bool get isFirebaseMode => _isFirebaseMode;

  // RTDB stream subscription handle (cancelled in dispose)
  StreamSubscription<PvData>? _rtdbSubscription;

  // ── IDs for context (User/Installation) ──────────────────────────────
  String? _userId;
  String? _installationId;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Connect and start streaming data.
  Future<void> connectAndStart({String? userId, String? installationId}) async {
    _isLoading = true;
    _error = null;
    _userId = userId;
    _installationId = installationId;
    notifyListeners();

    print('[DataProvider] Démarrage de la connexion... User ID: $userId, Installation ID: $installationId');

    // Force une petite écriture de test pour s'assurer que la collection "mesures" est créée dans Firestore
    if (_userId != null && _installationId != null) {
       _firebaseService.pushDataToFirestore(
         userId: _userId!, 
         installationId: _installationId!, 
         data: PvData.empty() // Envoi d'une mesure vide comme point d'ancrage
       );
       print('[DataProvider] Tentative d\'écriture du document de test Firestore effectuée.');
    }

    try {
      // ── Step 1: Seed history from Firestore ──────────────────────────────
      // (Note: Optional - we could update this to the new path too if history was migrated)
      final firestoreHistory = await _firebaseService.getHistoricalData(limit: 720);

      if (firestoreHistory.isNotEmpty) {
        _history.clear();
        _history.addAll(firestoreHistory);
        _currentData = firestoreHistory.last;
        _recalculateTotals();
      } else {
        // Firestore is empty (first run / no ESP32 yet) → use mock history
        final mockHistory = _esp32Service.generateHistoricalData();
        _history.addAll(mockHistory);
        if (mockHistory.isNotEmpty) {
          _currentData = mockHistory.last;
          _recalculateTotals();
        }
      }

      _isConnected = true;

      // ── Step 2: Subscribe to RTDB live stream ───────────────────────────
      _firebaseService.startLiveStream();

      // We give the RTDB stream a short window to determine if it has data.
      bool rtdbHasData = false;
      // Timeout: if no RTDB event in 5 s, fall back to mock stream.
      _rtdbSubscription = _firebaseService.liveStream.listen(
        (PvData data) {
          rtdbHasData = true;
          _handleNewReading(data, pushToFirestore: false); // Désactivation de l'envoi fréquent
        },
        onError: (err) {
          print('[DataProvider] RTDB error: $err');
          _error = 'Realtime Database error: $err';
          notifyListeners();
        },
      );

      // Wait briefly to detect if RTDB is populated
      await Future.delayed(const Duration(seconds: 5));
      if (!rtdbHasData) {
        // ── Fallback: start mock stream ─────────────────────────────────
        _isFirebaseMode = false;
        _startMockStream();
      }
    } catch (e) {
      _error = 'Failed to connect to Firebase: $e';
      print('[DataProvider] $e');
      // Still fall back to mock so the UI is not broken
      _isFirebaseMode = false;
      _startMockStream();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Disconnect and stop all streams.
  void disconnect() {
    _rtdbSubscription?.cancel();
    _rtdbSubscription = null;
    _firebaseService.stopLiveStream();
    _esp32Service.stopStream();
    _isConnected = false;
    _userId = null;
    _installationId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    _firebaseService.dispose();
    super.dispose();
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  void _startMockStream() {
    _esp32Service.onDataReceived = (PvData data) {
      // Désactivation de l'envoi fréquent en mode simulation également
      _handleNewReading(data, pushToFirestore: false);
    };
    _esp32Service.startMockStream();
  }

  /// Central handler for any new reading regardless of source.
  Future<void> _handleNewReading(PvData data, {bool pushToFirestore = false}) async {
    _currentData = data;
    _history.add(data);
    
    // Mettre à jour le scheduler avec la dernière valeur en mémoire
    _scheduler?.updateData(data);

    if (_lastReadingTime != null && data.timestamp.isAfter(_lastReadingTime!)) {
      final hours = data.timestamp.difference(_lastReadingTime!).inSeconds / 3600.0;
      if (hours > 0 && hours < 24) { // Filter out absurdly large gaps
        _totalEnergyKwh += (data.pPv / 1000.0) * hours;
      }
    }
    _lastReadingTime = data.timestamp;

    // Cap in-memory history to avoid OOM
    if (_history.length > 20000) {
      _history.removeAt(0);
    }

    _checkAlerts(data);
    _generateMockPredictions(data);

    // Persist to Firestore asynchronously using the new structure
    if (pushToFirestore && _userId != null && _installationId != null) {
      _realtimeService.saveRealtimeMeasurement(
        userId: _userId!,
        installationId: _installationId!,
        consommationAC: data.pConsumer,
        productionAC: data.pPv,
        productionDC: data.vPv * data.iPv, // Calcul de la puissance DC
      );
    }

    notifyListeners();
  }

  void _checkAlerts(PvData data) {
    _alerts.clear();
    
    // Unusual drop in production
    if (data.pPv < 50 && data.irradiance > 500) {
      _alerts.add("Warning: PV Production is unusually low given the current irradiance.");
    }
    if (data.temperature > 40) {
      _alerts.add("Alert: High Panel Temperature detected.");
    }
    
    // High consumption error
    if (data.pConsumer > 4000) {
       _alerts.add("Alert: High consumption detected (> 4 kW).");
    }
    
    // Earnings milestone
    if (totalEarningsTnd >= 10 && _alerts.every((a) => !a.contains("10 TND"))) {
       // Typically you'd persistently track milestones, but here we just show it if > 10
       // We'll keep it simple: alert if > 100, etc. For demonstration, let's just do:
       if (totalEarningsTnd > 50) {
         _alerts.add("Milestone: High earnings reached (> 50 TND)!");
       }
    }
  }

  void _recalculateTotals() {
    _totalEnergyKwh = 0.0;
    if (_history.isEmpty) return;
    for (int i = 1; i < _history.length; i++) {
        final durationHours = _history[i].timestamp.difference(_history[i-1].timestamp).inSeconds / 3600.0;
        if (durationHours > 0 && durationHours < 24) {
           _totalEnergyKwh += (_history[i].pPv / 1000.0) * durationHours;
        }
    }
    _lastReadingTime = _history.last.timestamp;
  }

  void _generateMockPredictions(PvData data) {
    _predictions.clear();
    for (int i = 1; i <= 5; i++) {
      _predictions.add(
        PredictionData(
          predictedVPv: data.vPv * (1 + (0.02 * i)),
          predictedIPv: data.iPv * (1 - (0.01 * i)),
          predictedPPv: (data.vPv * (1 + (0.02 * i))) * (data.iPv * (1 - (0.01 * i))),
          targetTime: data.timestamp.add(Duration(minutes: i * 15)),
        ),
      );
    }
  }
}
