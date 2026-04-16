import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/mesure_model.dart';

/// Service métier pour récupérer les données d'historique pré-agrégées 
/// depuis la nouvelle structure hiérarchique Firestore.
class MesureService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── JOUR (Lecture de la collection 'heures') ────────────────────────────────
  Future<List<MesureAgregee>> getAggregatedDataByHour(String userId, String installationId, DateTime date) async {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    try {
      final snapshot = await _firestore
          .collection('users').doc(userId)
          .collection('installations').doc(installationId)
          .collection('historique').doc('annees')
          .collection('docs').doc(year)
          .collection('mois').doc(month)
          .collection('jours').doc(day)
          .collection('heures')
          .orderBy(FieldPath.documentId) // "00h" à "23h"
          .get();

      if (snapshot.docs.isEmpty) return [];

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return MesureAgregee(
          periodeLabel: doc.id, // "08h"
          productionTotale: (data['productionAC'] ?? data['production'] ?? 0.0).toDouble(),
          productionDCTotale: (data['productionDC'] ?? 0.0).toDouble(),
          consommationTotale: (data['consommationAC'] ?? data['consommation'] ?? 0.0).toDouble(),
        );
      }).toList();
    } catch (e) {
      debugPrint('[MesureService] Erreur getAggregatedDataByHour: $e');
      return [];
    }
  }

  // ── MOIS (Lecture de la collection 'jours') ────────────────────────────────
  Future<List<MesureAgregee>> getAggregatedDataByDay(String userId, String installationId, DateTime date) async {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');

    try {
      final snapshot = await _firestore
          .collection('users').doc(userId)
          .collection('installations').doc(installationId)
          .collection('historique').doc('annees')
          .collection('docs').doc(year)
          .collection('mois').doc(month)
          .collection('jours')
          .orderBy(FieldPath.documentId)
          .get();

      if (snapshot.docs.isEmpty) return [];

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return MesureAgregee(
          periodeLabel: '${doc.id}/$month', // "05/04"
          productionTotale: (data['total_production'] ?? 0.0).toDouble(),
          productionDCTotale: (data['total_productionDC'] ?? 0.0).toDouble(),
          consommationTotale: (data['total_consommation'] ?? 0.0).toDouble(),
        );
      }).toList();
    } catch (e) {
      debugPrint('[MesureService] Erreur getAggregatedDataByDay: $e');
      return [];
    }
  }

  // ── ANNÉE (Lecture de la collection 'mois') ────────────────────────────────
  Future<List<MesureAgregee>> getAggregatedDataByMonth(String userId, String installationId, DateTime date) async {
    final year = date.year.toString();

    try {
      final snapshot = await _firestore
          .collection('users').doc(userId)
          .collection('installations').doc(installationId)
          .collection('historique').doc('annees')
          .collection('docs').doc(year)
          .collection('mois')
          .orderBy(FieldPath.documentId)
          .get();

      if (snapshot.docs.isEmpty) return [];

      const List<String> monthNames = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];

      return snapshot.docs.map((doc) {
        final data = doc.data();
        int monthIdx = int.tryParse(doc.id) ?? 1;
        return MesureAgregee(
          periodeLabel: monthNames[monthIdx - 1], // "Avr"
          productionTotale: (data['total_production'] ?? 0.0).toDouble(),
          productionDCTotale: (data['total_productionDC'] ?? 0.0).toDouble(),
          consommationTotale: (data['total_consommation'] ?? 0.0).toDouble(),
        );
      }).toList();
    } catch (e) {
      debugPrint('[MesureService] Erreur getAggregatedDataByMonth: $e');
      return [];
    }
  }
}
