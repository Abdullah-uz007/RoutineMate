import '../../domain/entities/created_post.dart';
import '../../domain/entities/todo_item.dart';
import '../../domain/repositories/api_practice_repository.dart';
import '../datasources/jsonplaceholder_datasource.dart';

class ApiPracticeRepositoryImpl implements ApiPracticeRepository {
  ApiPracticeRepositoryImpl({required this.dataSource});

  final JsonPlaceholderDataSource dataSource;

  @override
  Future<TodoItem> fetchSampleTodo() {
    return dataSource.getSampleTodo();
  }

  @override
  Future<List<TodoItem>> fetchTodos() {
    return dataSource.getTodos(limit: 5);
  }

  @override
  Future<CreatedPost> createSamplePost({
    required String title,
    required String body,
    required int userId,
  }) {
    return dataSource.createPost(title: title, body: body, userId: userId);
  }
}
