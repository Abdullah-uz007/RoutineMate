import '../../domain/entities/routine_item.dart';
import '../../domain/repositories/routine_repository.dart';
import '../datasources/firestore_routine_datasource.dart';
import '../models/routine_item_model.dart';

class FirestoreRoutineRepositoryImpl implements RoutineRepository {
  FirestoreRoutineRepositoryImpl({required this.dataSource});

  final FirestoreRoutineDataSource dataSource;

  @override
  Future<List<RoutineItem>> fetchRoutines(String userId) =>
      dataSource.fetchRoutines(userId);

  @override
  Future<void> saveRoutine(RoutineItem routine) =>
      dataSource.saveRoutine(RoutineItemModel.fromEntity(routine));

  @override
  Future<void> deleteRoutine({
    required String userId,
    required String routineId,
  }) => dataSource.deleteRoutine(userId: userId, routineId: routineId);
}
