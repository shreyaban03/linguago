class Lesson {
  final String id;
  final String title;
  final String content;
  final String audioUrl;
  final int xpReward;
  final List<String> vocabulary;
  final String difficulty;
  final bool isCompleted;

  Lesson({
    required this.id,
    required this.title,
    required this.content,
    required this.audioUrl,
    required this.xpReward,
    required this.vocabulary,
    required this.difficulty,
    this.isCompleted = false,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      audioUrl: json['audioUrl'] ?? '',
      xpReward: json['xpReward'] ?? 10,
      vocabulary: List<String>.from(json['vocabulary'] ?? []),
      difficulty: json['difficulty'] ?? 'beginner',
      isCompleted: json['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'audioUrl': audioUrl,
      'xpReward': xpReward,
      'vocabulary': vocabulary,
      'difficulty': difficulty,
      'isCompleted': isCompleted,
    };
  }

  Lesson copyWith({
    String? id,
    String? title,
    String? content,
    String? audioUrl,
    int? xpReward,
    List<String>? vocabulary,
    String? difficulty,
    bool? isCompleted,
  }) {
    return Lesson(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      audioUrl: audioUrl ?? this.audioUrl,
      xpReward: xpReward ?? this.xpReward,
      vocabulary: vocabulary ?? this.vocabulary,
      difficulty: difficulty ?? this.difficulty,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}