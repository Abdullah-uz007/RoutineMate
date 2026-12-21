/// Domain entity for a daily routine completion record (from Lab 10 plan).
class RoutineCompletion {
  const RoutineCompletion({
    required this.id,
    required this.routineId,
    required this.userId,
    required this.date,
    required this.isDone,
  });

  final String id;
  final String routineId;
  final String userId;
  final String date;
  final bool isDone;
}
