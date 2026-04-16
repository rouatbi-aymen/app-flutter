import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_measurement_service.dart';
import 'background_logic.dart';
import '../models/pv_data.dart';

class MeasurementScheduler with ChangeNotifier {
  final FirestoreMeasurementService _firestoreService = FirestoreMeasurementService();
  
  Timer? _countdownTimer;
  Duration _remainingTime = Duration.zero;
  DateTime? _nextMeasurementTime;
  PvData? _latestData;

  void updateData(PvData data) {
    _latestData = data;
  }

  Duration get remainingTime => _remainingTime;
  String get countdownString => 
      '${_remainingTime.inMinutes.toString().padLeft(2, '0')} min ${_remainingTime.inSeconds.remainder(60).toString().padLeft(2, '0')} sec';

  MeasurementScheduler() {
    _init();
  }

  Future<void> _init() async {
    _calculateNextMeasurement();
    _startTimer();
  }

  bool _isProcessing = false;

  void _calculateNextMeasurement() {
    final now = DateTime.now();
    
    int currentMinutes = now.minute;
    int nextMinutes = ((currentMinutes / 15).floor() + 1) * 15;
    
    _nextMeasurementTime = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      nextMinutes,
    );
    
    final diff = _nextMeasurementTime!.difference(now);
    _remainingTime = diff.isNegative ? Duration.zero : diff;
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = DateTime.now();
      final diff = _nextMeasurementTime!.difference(now);
      _remainingTime = diff.isNegative ? Duration.zero : diff;
      
      if (_remainingTime.inSeconds == 0) {
        _onTimeReached();
      }
      
      notifyListeners();
    });
  }

  Future<void> _onTimeReached() async {
    if (_isProcessing) return;
    _isProcessing = true;

    // Réinitialiser tout de suite le timer pour l'UI
    _calculateNextMeasurement();
    notifyListeners();

    try {
      // Récupérer les identifiants pour déclencher la mesure
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final instId = prefs.getString('installationId');

      if (userId != null && instId != null) {
        debugPrint('[MeasurementScheduler] ⏰ Temps atteint! Déclenchement automatique.');
        await triggerManualMeasurement(userId, instId);
      }
    } catch (e) {
      debugPrint('[MeasurementScheduler] ❌ Erreur onTimeReached: $e');
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> triggerManualMeasurement(String userId, String installationId) async {
    if (_latestData == null) {
      debugPrint('[MeasurementScheduler] ⚠️ Pas de données en mémoire à sauvegarder.');
      return;
    }

    print('[MeasurementScheduler] 🛠️ Tentative de sauvegarde Firestore (conso: ${_latestData!.pConsumer.toStringAsFixed(1)}W)');
    try {
      await _firestoreService.saveMeasurement(
        userId: userId,
        installationId: installationId,
        consoAC: _latestData!.pConsumer,
        prodAC: _latestData!.pPv,
        prodDC: _latestData!.productionDC,
      );
      print('[MeasurementScheduler] ✅ Sauvegarde Firestore réussie (valeur réelle).');
    } catch (e) {
      print('[MeasurementScheduler] ❌ ÉCHEC de la sauvegarde Firestore: $e');
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
