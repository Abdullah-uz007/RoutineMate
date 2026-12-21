class CreatedPost {
  const CreatedPost({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.statusCode,
  });

  final int id;
  final int userId;
  final String title;
  final String body;
  final int statusCode;
}
