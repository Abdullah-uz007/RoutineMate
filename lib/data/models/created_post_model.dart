import '../../domain/entities/created_post.dart';

class CreatedPostModel extends CreatedPost {
  const CreatedPostModel({
    required super.id,
    required super.userId,
    required super.title,
    required super.body,
    required super.statusCode,
  });

  factory CreatedPostModel.fromJson(
    Map<String, dynamic> json, {
    required int statusCode,
  }) {
    return CreatedPostModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      statusCode: statusCode,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'userId': userId, 'title': title, 'body': body};
  }
}
