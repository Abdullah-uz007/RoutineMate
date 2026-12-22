import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/repositories/routine_repository.dart';
import '../models/routine_item_model.dart';
import '../schemas/firestore_schema.dart';

/// Reads and writes routines in the Firestore `routines` collection.
class FirestoreRoutineDataSource {
  FirestoreRoutineDataSource({
    FirebaseFirestore? firestore,
    this.timeout = const Duration(seconds: 10),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// How long to wait for the server before reporting a connection problem.
  final Duration timeout;

  CollectionReference<Map<String, dynamic>> get _routines =>
      _firestore.collection(FirestoreSchema.routinesCollection);

  /// Reads from the server, not Firestore's cache, so being offline is
  /// reported instead of looking like an empty list.
  Future<List<RoutineItemModel>> fetchRoutines(String userId) {
    return _guard(() async {
      final snapshot = await _routines
          .where(FirestoreSchema.routineUserId, isEqualTo: userId)
          .get(const GetOptions(source: Source.server));
      return snapshot.docs
          .map((doc) => RoutineItemModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Uses a transaction because a plain `set()` waits in an offline queue,
  /// so the user would never be told that the save had failed.
  Future<void> saveRoutine(RoutineItemModel routine) {
    final doc = _routines.doc(
      FirestoreSchema.routineDocId(routine.userId, routine.id),
    );
    return _guard(
      () => _firestore.runTransaction((transaction) async {
        transaction.set(doc, {
          ...routine.toMap(),
          FirestoreSchema.routineUpdatedAt: FieldValue.serverTimestamp(),
        });
      }, timeout: timeout),
    );
  }

  Future<void> deleteRoutine({
    required String userId,
    required String routineId,
  }) {
    final doc = _routines.doc(FirestoreSchema.routineDocId(userId, routineId));
    return _guard(
      () => _firestore.runTransaction((transaction) async {
        transaction.delete(doc);
      }, timeout: timeout),
    );
  }

  /// Runs [operation] and turns any failure into a short readable message.
  Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation().timeout(timeout);
    } on TimeoutException {
      throw const RoutineSyncException(_offlineMessage);
    } on FirebaseException catch (e) {
      throw RoutineSyncException(_mapFirestoreError(e.code));
    }
  }

  static const _offlineMessage =
      'Could not reach the server. Check your internet connection.';

  String _mapFirestoreError(String code) {
    switch (code) {
      case 'unavailable':
      case 'deadline-exceeded':
        return _offlineMessage;
      case 'permission-denied':
      case 'unauthenticated':
        return 'You do not have permission to use these routines. Sign in again.';
      default:
        return 'Something went wrong on the server ($code).';
    }
  }
}
