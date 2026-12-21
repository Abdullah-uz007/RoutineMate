import '../../domain/entities/routine_completion.dart';
import '../schemas/firestore_schema.dart';

class RoutineCompletionModel extends RoutineCompletion {
  const RoutineCompletionModel({
    required super.id,
    required super.routineId,
    required super.userId,
    required super.date,
    required super.isDone,
  });

  factory RoutineCompletionModel.fromMap(String id, Map<String, dynamic> map) {
    return RoutineCompletionModel(
      id: id,
      routineId: map[FirestoreSchema.completionRoutineId] as String? ?? '',
      userId: map[FirestoreSchema.completionUserId] as String? ?? '',
      date: map[FirestoreSchema.completionDate] as String? ?? '',
      isDone: map[FirestoreSchema.completionIsDone] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreSchema.completionRoutineId: routineId,
      FirestoreSchema.completionUserId: userId,
      FirestoreSchema.completionDate: date,
      FirestoreSchema.completionIsDone: isDone,
    };
  }
}
