import '../../domain/entities/routine_item.dart';
import '../schemas/firestore_schema.dart';

class RoutineItemModel extends RoutineItem {
  const RoutineItemModel({
    required super.id,
    required super.userId,
    required super.title,
    required super.time,
    required super.repeatDays,
    required super.category,
    super.isActive,
  });

  factory RoutineItemModel.fromMap(String id, Map<String, dynamic> map) {
    return RoutineItemModel(
      id: id,
      userId: map[FirestoreSchema.routineUserId] as String? ?? '',
      title: map[FirestoreSchema.routineTitle] as String? ?? '',
      time: map[FirestoreSchema.routineTime] as String? ?? '',
      repeatDays: List<String>.from(
        map[FirestoreSchema.routineRepeatDays] as List? ?? const [],
      ),
      category: map[FirestoreSchema.routineCategory] as String? ?? 'Study',
      isActive: map[FirestoreSchema.routineIsActive] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreSchema.routineUserId: userId,
      FirestoreSchema.routineTitle: title,
      FirestoreSchema.routineTime: time,
      FirestoreSchema.routineRepeatDays: repeatDays,
      FirestoreSchema.routineCategory: category,
      FirestoreSchema.routineIsActive: isActive,
    };
  }
}
