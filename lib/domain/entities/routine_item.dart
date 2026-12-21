/// Domain entity for a RoutineMate routine item (from Lab 10 plan).
class RoutineItem {
  const RoutineItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.time,
    required this.repeatDays,
    required this.category,
    this.isActive = true,
  });

  final String id;
  final String userId;
  final String title;
  final String time;
  final List<String> repeatDays;
  final String category;
  final bool isActive;
}
