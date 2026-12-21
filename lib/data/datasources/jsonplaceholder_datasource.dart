import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/created_post_model.dart';
import '../models/todo_item_model.dart';

class JsonPlaceholderDataSource {
  JsonPlaceholderDataSource({http.Client? client})
    : _client = client ?? http.Client();

  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';
  final http.Client _client;

  Future<TodoItemModel> getSampleTodo() async {
    final response = await _client.get(Uri.parse('$_baseUrl/todos/1'));

    if (response.statusCode != 200) {
      throw Exception('GET request failed with status ${response.statusCode}.');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return TodoItemModel.fromJson(json);
  }

  Future<List<TodoItemModel>> getTodos({int limit = 5}) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl/todos?_limit=$limit'),
    );

    if (response.statusCode != 200) {
      throw Exception('GET request failed with status ${response.statusCode}.');
    }

    final json = jsonDecode(response.body) as List<dynamic>;
    return json
        .take(limit)
        .map((item) => TodoItemModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CreatedPostModel> createPost({
    required String title,
    required String body,
    required int userId,
  }) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/posts'),
      headers: const {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'title': title, 'body': body, 'userId': userId}),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(
        'POST request failed with status ${response.statusCode}.',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return CreatedPostModel.fromJson(json, statusCode: response.statusCode);
  }
}
