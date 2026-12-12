import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../data/mock/mock_data.dart';
import '../../../data/models/trainer.dart';

/// Instructores activos del club — Firestore `trainers` con
/// `is_on_duty == true`. En modo demo devuelve los mocks.
final instructorsProvider = StreamProvider<List<Trainer>>((ref) {
  if (!AppConfig.firebaseActive) return Stream.value(mockTrainers);
  return FirebaseFirestore.instance
      .collection('trainers')
      .where('is_on_duty', isEqualTo: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((doc) => Trainer.fromMap(doc.id, doc.data()))
            .toList(),
      );
});
