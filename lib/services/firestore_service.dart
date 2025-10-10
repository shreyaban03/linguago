import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/lesson.dart';
import '../models/quiz.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get all lessons
  Future<List<Lesson>> getLessons() async {
    try {
      // First, try to get from cache
      List<Lesson> cachedLessons = await _getCachedLessons();
      
      QuerySnapshot snapshot = await _firestore
          .collection('lessons')
          .orderBy('order')
          .get();

      List<Lesson> lessons = snapshot.docs
          .map((doc) => Lesson.fromJson({
                ...doc.data() as Map<String, dynamic>,
                'id': doc.id,
              }))
          .toList();

      // Cache the lessons
      await _cacheLessons(lessons);

      return lessons.isNotEmpty ? lessons : cachedLessons;
    } catch (e) {
      print('Error fetching lessons: $e');
      // Return cached lessons if available
      return await _getCachedLessons();
    }
  }

  // Get quizzes for a specific lesson
  Future<List<Quiz>> getQuizzesForLesson(String lessonId) async {
    try {
      // First, try to get from cache
      List<Quiz> cachedQuizzes = await _getCachedQuizzes(lessonId);

      QuerySnapshot snapshot = await _firestore
          .collection('quizzes')
          .where('lessonId', isEqualTo: lessonId)
          .get();

      List<Quiz> quizzes = snapshot.docs
          .map((doc) => Quiz.fromJson({
                ...doc.data() as Map<String, dynamic>,
                'id': doc.id,
              }))
          .toList();

      // Cache the quizzes
      await _cacheQuizzes(lessonId, quizzes);

      return quizzes.isNotEmpty ? quizzes : cachedQuizzes;
    } catch (e) {
      print('Error fetching quizzes: $e');
      // Return cached quizzes if available
      return await _getCachedQuizzes(lessonId);
    }
  }

  // Update user progress
  Future<void> updateUserProgress(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .update({
        ...data,
        'lastActiveAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user progress: $e');
    }
  }

  // Mark lesson as completed
  Future<void> markLessonCompleted(String userId, String lessonId, int xpEarned) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'completedLessons': FieldValue.arrayUnion([lessonId]),
        'totalXP': FieldValue.increment(xpEarned),
        'lastActiveAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking lesson as completed: $e');
    }
  }

  // Save quiz result
  Future<void> saveQuizResult(String userId, QuizResult result) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('quizResults')
          .add(result.toJson());

      // Update user XP
      if (result.isCorrect) {
        await _firestore.collection('users').doc(userId).update({
          'totalXP': FieldValue.increment(result.xpEarned),
          'lastActiveAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error saving quiz result: $e');
    }
  }

  // Get user statistics
  Future<Map<String, dynamic>> getUserStats(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      QuerySnapshot quizResults = await _firestore
          .collection('users')
          .doc(userId)
          .collection('quizResults')
          .get();

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>? ?? {};
      
      int correctAnswers = quizResults.docs
    .where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['isCorrect'] == true;
    })
    .length;


      int totalQuizzes = quizResults.docs.length;
      double accuracy = totalQuizzes > 0 ? (correctAnswers / totalQuizzes) * 100 : 0;

      return {
        'totalXP': userData['totalXP'] ?? 0,
        'completedLessons': List<String>.from(userData['completedLessons'] ?? []),
        'currentStreak': userData['currentStreak'] ?? 0,
        'accuracy': accuracy.round(),
        'totalQuizzes': totalQuizzes,
        'correctAnswers': correctAnswers,
      };
    } catch (e) {
      print('Error getting user stats: $e');
      return {};
    }
  }

  // Cache lessons locally
  Future<void> _cacheLessons(List<Lesson> lessons) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String lessonsJson = jsonEncode(lessons.map((l) => l.toJson()).toList());
      await prefs.setString('cached_lessons', lessonsJson);
    } catch (e) {
      print('Error caching lessons: $e');
    }
  }

  // Get cached lessons
  Future<List<Lesson>> _getCachedLessons() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? lessonsJson = prefs.getString('cached_lessons');
      
      if (lessonsJson != null) {
        List<dynamic> lessonsList = jsonDecode(lessonsJson);
        return lessonsList.map((json) => Lesson.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error getting cached lessons: $e');
    }
    return [];
  }

  // Cache quizzes locally
  Future<void> _cacheQuizzes(String lessonId, List<Quiz> quizzes) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String quizzesJson = jsonEncode(quizzes.map((q) => q.toJson()).toList());
      await prefs.setString('cached_quizzes_$lessonId', quizzesJson);
    } catch (e) {
      print('Error caching quizzes: $e');
    }
  }

  // Get cached quizzes
  Future<List<Quiz>> _getCachedQuizzes(String lessonId) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? quizzesJson = prefs.getString('cached_quizzes_$lessonId');
      
      if (quizzesJson != null) {
        List<dynamic> quizzesList = jsonDecode(quizzesJson);
        return quizzesList.map((json) => Quiz.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error getting cached quizzes: $e');
    }
    return [];
  }
}