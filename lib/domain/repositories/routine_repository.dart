import '../entities/routine_item.dart';

/// Where a signed-in user's routines are stored in the cloud.
///
/// Every method throws a [RoutineSyncException] when the backend call fails.
abstract class RoutineRepository {
  /// All routines that belong to [userId].
  Future<List<RoutineItem>> fetchRoutines(String userId);

  /// Creates the routine, or replaces it if it already exists.
  Future<void> saveRoutine(RoutineItem routine);

  Future<void> deleteRoutine({
    required String userId,
    required String routineId,
  });
}

/// A failed backend call. [message] is short and safe to show to the user.
class RoutineSyncException implements Exception {
  const RoutineSyncException(this.message);

  final String message;

  @override
  String toString() => message;
}
