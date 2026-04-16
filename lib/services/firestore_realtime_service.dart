import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/realtime_measurement.dart';
import '../utils/date_utils_helper.dart';

class FirestoreRealtimeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Sauvegarde une mesure en temps réel avec ID personnalisé sortable par date
  Future<void> saveRealtimeMeasurement({
    required String userId,
    required String installationId,
    required double consommationAC,
    required double productionAC,
    required double productionDC,
  }) async {
    final now = DateTime.now();
    final docId = DateUtilsHelper.generateRealtimeDocId(now);
    
    // Calcul automatique du rendement
    double rendement = 0.0;
    if (productionDC > 0) {
      rendement = (productionAC / productionDC) * 100;
    }

    final measurement = RealtimeMeasurement(
      id: docId,
      consommationAC: consommationAC,
      productionAC: productionAC,
      productionDC: productionDC,
      rendement: rendement,
      timestamp: now,
    );

    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('installations')
          .doc(installationId)
          .collection('real_time')
          .doc(docId)
          .set(measurement.toMap());
    } catch (e) {
      print('[FirestoreRealtimeService] Error saving realtime data: $e');
      rethrow;
    }
  }

  /// Écoute les mesures en temps réel (ordonnées par ID décroissant)
  Stream<List<RealtimeMeasurement>> getRealtimeStream({
    required String userId,
    required String installationId,
    int limit = 50,
  }) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('installations')
        .doc(installationId)
        .collection('real_time')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => RealtimeMeasurement.fromFirestore(doc))
          .toList();
    });
  }
}
