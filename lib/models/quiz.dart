class Quiz {
  final String id;
  final String lessonId;
  final String question;
  final List<String> options;
  final int correctAnswerIndex;
  final String explanation;
  final int xpReward;

  Quiz({
    required this.id,
    required this.lessonId,
    required this.question,
    required this.options,
    required this.correctAnswerIndex,
    required this.explanation,
    required this.xpReward,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: json['id'] ?? '',
      lessonId: json['lessonId'] ?? '',
      question: json['question'] ?? '',
      options: List<String>.from(json['options'] ?? []),
      correctAnswerIndex: json['correctAnswerIndex'] ?? 0,
      explanation: json['explanation'] ?? '',
      xpReward: json['xpReward'] ?? 5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lessonId': lessonId,
      'question': question,
      'options': options,
      'correctAnswerIndex': correctAnswerIndex,
      'explanation': explanation,
      'xpReward': xpReward,
    };
  }
}

class QuizResult {
  final String quizId;
  final int selectedAnswerIndex;
  final bool isCorrect;
  final int xpEarned;
  final DateTime completedAt;

  QuizResult({
    required this.quizId,
    required this.selectedAnswerIndex,
    required this.isCorrect,
    required this.xpEarned,
    required this.completedAt,
  });

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      quizId: json['quizId'] ?? '',
      selectedAnswerIndex: json['selectedAnswerIndex'] ?? -1,
      isCorrect: json['isCorrect'] ?? false,
      xpEarned: json['xpEarned'] ?? 0,
      completedAt: DateTime.fromMillisecondsSinceEpoch(json['completedAt'] ?? 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quizId': quizId,
      'selectedAnswerIndex': selectedAnswerIndex,
      'isCorrect': isCorrect,
      'xpEarned': xpEarned,
      'completedAt': completedAt.millisecondsSinceEpoch,
    };
  }
}