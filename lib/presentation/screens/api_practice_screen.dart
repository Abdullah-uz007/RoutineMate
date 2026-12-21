import 'package:flutter/material.dart';

import '../../domain/entities/created_post.dart';
import '../../domain/entities/todo_item.dart';
import '../../domain/repositories/api_practice_repository.dart';
import '../widgets/status_banner.dart';

class ApiPracticeScreen extends StatefulWidget {
  const ApiPracticeScreen({super.key, required this.repository});

  final ApiPracticeRepository repository;

  @override
  State<ApiPracticeScreen> createState() => _ApiPracticeScreenState();
}

class _ApiPracticeScreenState extends State<ApiPracticeScreen> {
  bool _isLoadingGet = false;
  bool _isLoadingPost = false;

  TodoItem? _todoResult;
  String? _getError;

  CreatedPost? _postResult;
  String? _postError;

  Future<void> _sendGetRequest() async {
    setState(() {
      _isLoadingGet = true;
      _todoResult = null;
      _getError = null;
    });

    try {
      final todo = await widget.repository.fetchSampleTodo();
      if (!mounted) return;
      setState(() {
        _todoResult = todo;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _getError =
            'Could not complete GET request. Check your internet connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingGet = false;
        });
      }
    }
  }

  Future<void> _sendPostRequest() async {
    setState(() {
      _isLoadingPost = true;
      _postResult = null;
      _postError = null;
    });

    try {
      final created = await widget.repository.createSamplePost(
        title: 'Morning Routine Check',
        body: 'RoutineMate Lab 11 POST practice',
        userId: 1,
      );
      if (!mounted) return;
      setState(() {
        _postResult = created;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _postError =
            'Could not complete POST request. Check your internet connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingPost = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Part C — Step 1: GET Request',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Fetches a sample item from JSONPlaceholder (/todos/1).',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isLoadingGet ? null : _sendGetRequest,
                  icon: _isLoadingGet
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    _isLoadingGet ? 'Loading...' : 'Send GET Request',
                  ),
                ),
                if (_todoResult != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(
                    message:
                        'Status: 200 OK\n'
                        'ID: ${_todoResult!.id}\n'
                        'Title: ${_todoResult!.title}\n'
                        'Completed: ${_todoResult!.completed}',
                  ),
                ],
                if (_getError != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(message: _getError!, isError: true),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Part C — Step 2: POST Request',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Sends a small JSON object to JSONPlaceholder (/posts) and displays the returned ID.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isLoadingPost ? null : _sendPostRequest,
                  icon: _isLoadingPost
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload),
                  label: Text(
                    _isLoadingPost ? 'Sending...' : 'Send POST Request',
                  ),
                ),
                if (_postResult != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(
                    message:
                        'Status: ${_postResult!.statusCode} (Created)\n'
                        'Returned Item ID: ${_postResult!.id}\n'
                        'Title: ${_postResult!.title}',
                  ),
                ],
                if (_postError != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(message: _postError!, isError: true),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
