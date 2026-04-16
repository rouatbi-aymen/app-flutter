import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import '../models/measurement_models.dart';

class FirestoreMeasurementService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _basePath(String userId, String installationId) {
    return 'users/$userId/installations/$installationId';
  }

  /// Sauvegarde une mesure individuelle toutes les 30 min.
  Future<void> saveMeasurement({
    required String userId,
    required String installationId,
    required double consoAC,
    required double prodAC,
    required double prodDC,
  }) async {
    try {
      final now = DateTime.now();
      final docId = DateFormat('yyyyMMdd_HHmm').format(now);
      final periode = DateFormat('HH:mm').format(now);
      
      double rendement = 0.0;
      if (prodDC > 0) {
        rendement = (prodAC / prodDC) * 100;
      }

      final measurement = {
        'consommationAC': consoAC,
        'productionAC': prodAC,
        'productionDC': prodDC,
        'rendement': rendement,
        'timestamp': Timestamp.fromDate(now),
        'periode': periode,
      };

      await _firestore
          .doc(_basePath(userId, installationId))
          .collection('real_time')
          .doc(docId)
          .set(measurement, SetOptions(merge: true));

      debugPrint('[FirestoreMeasurementService] ✅ Mesure sauvegardée: $docId');
    } catch (e) {
      debugPrint('[FirestoreMeasurementService] ❌ Erreur saveMeasurement: $e');
    }
  }

  /// Agrège les mesures de l'heure spécifiée (00 et 30 min).
  Future<void> aggregateHour({
    required String userId,
    required String installationId,
    required DateTime hourToAggregate,
  }) async {
    try {
      final dateStr = DateFormat('yyyyMMdd').format(hourToAggregate);
      final hourPrefix = '${dateStr}_${hourToAggregate.hour.toString().padLeft(2, '0')}';
      
      final snapshot = await _firestore
          .doc(_basePath(userId, installationId))
          .collection('real_time')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: '${hourPrefix}00')
          .where(FieldPath.documentId, isLessThanOrEqualTo: '${hourPrefix}59')
          .get();

      if (snapshot.docs.isEmpty) {
        debugPrint('[FirestoreMeasurementService] ⚠️ Aucune donnée pour l\'heure: $hourPrefix');
        return;
      }

      double totalConsAC = 0;
      double totalProdAC = 0;
      double totalProdDC = 0;
      int count = snapshot.docs.length;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        totalConsAC += (data['consommationAC'] as num?)?.toDouble() ?? 0.0;
        totalProdAC += (data['productionAC'] as num?)?.toDouble() ?? 0.0;
        totalProdDC += (data['productionDC'] as num?)?.toDouble() ?? 0.0;
      }

      final avgConsAC = totalConsAC / count;
      final avgProdAC = totalProdAC / count;
      final avgProdDC = totalProdDC / count;
      
      double rendementMoyen = 0;
      if (avgProdDC > 0) {
        rendementMoyen = (avgProdAC / avgProdDC) * 100;
      }

      final year = hourToAggregate.year.toString();
      final month = hourToAggregate.month.toString().padLeft(2, '0');
      final day = hourToAggregate.day.toString().padLeft(2, '0');
      final hourLabel = '${hourToAggregate.hour.toString().padLeft(2, '0')}h';

      final agg = HourlyAggregation(
        heure: hourToAggregate.hour,
        consommationAC_moyenne: avgConsAC,
        productionAC_moyenne: avgProdAC,
        productionDC_moyenne: avgProdDC,
        rendement_moyen: rendementMoyen,
        nbMesures: count,
      );

      final path = 'users/$userId/installations/$installationId/historique/annees/docs/$year/mois/$month/jours/$day/heures/$hourLabel';
      
      await _firestore.doc(path).set(agg.toMap(), SetOptions(merge: true));
      debugPrint('[FirestoreMeasurementService] ✅ Agrégation terminée pour l\'heure: $hourLabel');
    } catch (e) {
      debugPrint('[FirestoreMeasurementService] ❌ Erreur aggregateHour: $e');
    }
  }

  /// Récupère la toute dernière mesure effectuée.
  Future<RealtimeMeasurement?> getLastMeasurement(String userId, String installationId) async {
    final snapshot = await _firestore
        .doc(_basePath(userId, installationId))
        .collection('real_time')
        .get();

    if (snapshot.docs.isEmpty) return null;
    
    // Tri par le champ timestamp réel (plus récent en premier)
    final docs = snapshot.docs.toList();
    docs.sort((a, b) {
      final tA = (a.data()['timestamp'] as Timestamp?)?.toDate() ?? DateTime(2000);
      final tB = (b.data()['timestamp'] as Timestamp?)?.toDate() ?? DateTime(2000);
      return tB.compareTo(tA);
    });
    
    return RealtimeMeasurement.fromFirestore(docs.first);
  }

  /// Récupère les agrégations horaires d'une journée précise.
  Future<List<HourlyAggregation>> getHourlyAggregations(String userId, String installationId, DateTime date) async {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    final path = 'users/$userId/installations/$installationId/historique/annees/docs/$year/mois/$month/jours/$day/heures';
    
    final snapshot = await _firestore.collection(path).get();
    
    final aggs = snapshot.docs.map((doc) => HourlyAggregation.fromFirestore(doc)).toList();
    // Tri local par heure
    aggs.sort((a, b) => a.heure.compareTo(b.heure));
    
    return aggs;
  }

  /// Stream de la toute dernière mesure effectuée (pour mise à jour temps réel UI).
  Stream<RealtimeMeasurement?> getLastMeasurementStream(String userId, String installationId) {
    return _firestore
        .doc(_basePath(userId, installationId))
        .collection('real_time')
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) {
            debugPrint('[FirestoreService] 📭 Collection real_time vide.');
            return null;
          }
          
          try {
            final docs = snapshot.docs.toList();
            // Tri par le champ timestamp (plus récent en premier)
            docs.sort((a, b) {
              final tA = (a.data()['timestamp'] as Timestamp?)?.toDate() ?? DateTime(2000);
              final tB = (b.data()['timestamp'] as Timestamp?)?.toDate() ?? DateTime(2000);
              return tB.compareTo(tA);
            });
            
            final latestDoc = docs.first;
            debugPrint('[FirestoreService] 🕒 Tri chronologique effectué. ID: ${latestDoc.id}');
            
            return RealtimeMeasurement.fromFirestore(latestDoc);
          } catch (e) {
            debugPrint('[FirestoreService] ❌ Erreur dans le flux .map(): $e');
            return null;
          }
        });
  }

  /// Flux de mesures pour les graphiques (fenêtre de temps glissante)
  Stream<List<RealtimeMeasurement>> getRecentMeasurementsStream(String userId, String installationId, Duration window) {
    final cutoff = DateTime.now().subtract(window);
    
    return _firestore
        .doc(_basePath(userId, installationId))
        .collection('real_time')
        .snapshots()
        .map((snapshot) {
          final all = snapshot.docs.map((doc) => RealtimeMeasurement.fromFirestore(doc)).toList();
          // Filtrage local par date
          final filtered = all.where((m) => m.timestamp.isAfter(cutoff)).toList();
          // Tri chronologique
          filtered.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          return filtered;
        });
  }

  /// Récupère les agrégations journalières d'un mois précis.
  Future<List<Map<String, dynamic>>> getDailyAggregations(String userId, String installationId, DateTime date) async {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');

    final path = 'users/$userId/installations/$installationId/historique/annees/docs/$year/mois/$month/jours';
    
    final snapshot = await _firestore.collection(path).get();
    
    final results = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'label': '${doc.id}/$month',
        'productionAC': (data['total_production'] ?? data['productionAC'] ?? 0.0).toDouble(),
        'productionDC': (data['total_productionDC'] ?? data['productionDC'] ?? 0.0).toDouble(),
        'consommationAC': (data['total_consommation'] ?? data['consommationAC'] ?? 0.0).toDouble(),
      };
    }).toList();

    results.sort((a, b) => a['label'].compareTo(b['label']));
    return results;
  }

  /// Récupère les agrégations mensuelles d'une année précise.
  Future<List<Map<String, dynamic>>> getMonthlyAggregations(String userId, String installationId, DateTime date) async {
    final year = date.year.toString();
    const monthNames = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];

    final path = 'users/$userId/installations/$installationId/historique/annees/docs/$year/mois';
    
    final snapshot = await _firestore.collection(path).get();
    
    final results = snapshot.docs.map((doc) {
      final data = doc.data();
      final monthIdx = int.tryParse(doc.id) ?? 1;
      return {
        'label': monthNames[monthIdx - 1],
        'productionAC': (data['total_production'] ?? data['productionAC'] ?? 0.0).toDouble(),
        'productionDC': (data['total_productionDC'] ?? data['productionDC'] ?? 0.0).toDouble(),
        'consommationAC': (data['total_consommation'] ?? data['consommationAC'] ?? 0.0).toDouble(),
      };
    }).toList();

    return results;
  }
}
