import '../entities/created_post.dart';
import '../entities/todo_item.dart';

abstract class ApiPracticeRepository {
  Future<TodoItem> fetchSampleTodo();

  Future<List<TodoItem>> fetchTodos();

  Future<CreatedPost> createSamplePost({
    required String title,
    required String body,
    required int userId,
  });
}
