import 'package:flutter/material.dart';
import '../models/quiz.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class QuizScreen extends StatefulWidget {
  final List<Quiz> quizzes;

  const QuizScreen({super.key, required this.quizzes});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;

  int _currentQuestionIndex = 0;
  int? _selectedAnswerIndex;
  bool _isAnswered = false;
  bool _isCorrect = false;
  int _totalScore = 0;
  int _correctAnswers = 0;
  List<QuizResult> _results = [];

  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _selectAnswer(int answerIndex) {
    if (_isAnswered) return;

    setState(() {
      _selectedAnswerIndex = answerIndex;
      _isAnswered = true;
      _isCorrect = answerIndex == widget.quizzes[_currentQuestionIndex].correctAnswerIndex;
    });

    // Create quiz result
    QuizResult result = QuizResult(
      quizId: widget.quizzes[_currentQuestionIndex].id,
      selectedAnswerIndex: answerIndex,
      isCorrect: _isCorrect,
      xpEarned: _isCorrect ? widget.quizzes[_currentQuestionIndex].xpReward : 0,
      completedAt: DateTime.now(),
    );

    _results.add(result);

    // Update scores
    if (_isCorrect) {
      _correctAnswers++;
      _totalScore += widget.quizzes[_currentQuestionIndex].xpReward;
    }

    // Save result to Firestore
    _saveQuizResult(result);

    // Show feedback briefly, then move to next question
    Future.delayed(const Duration(seconds: 2), () {
      _nextQuestion();
    });
  }

  Future<void> _saveQuizResult(QuizResult result) async {
    try {
      await _firestoreService.saveQuizResult(_authService.currentUser!.uid, result);
    } catch (e) {
      print('Error saving quiz result: $e');
    }
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < widget.quizzes.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedAnswerIndex = null;
        _isAnswered = false;
        _isCorrect = false;
      });

      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );

      // Update progress animation
      _animationController.reset();
      _animationController.forward();
    } else {
      _showResults();
    }
  }

  void _showResults() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildResultsSheet(),
    );
  }

  Widget _buildResultsSheet() {
    double accuracy = (_correctAnswers / widget.quizzes.length) * 100;
    Color scoreColor = accuracy >= 80
        ? Colors.green
        : accuracy >= 60
            ? Colors.orange
            : Colors.red;

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Handle bar
            Container(
              width: 50,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Results header
            Text(
              'Quiz Complete!',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4B4B4B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              accuracy >= 80
                  ? 'Excellent work! 🌟'
                  : accuracy >= 60
                      ? 'Good job! 👏'
                      : 'Keep practicing! 💪',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 32),

            // Score circle
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: scoreColor.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: scoreColor, width: 4),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${accuracy.round()}%',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    Text(
                      'Accuracy',
                      style: TextStyle(
                        fontSize: 12,
                        color: scoreColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem('Correct', '$_correctAnswers/${widget.quizzes.length}', Colors.green),
                _buildStatItem('XP Earned', '$_totalScore', Colors.orange),
                _buildStatItem('Time', '${(_currentQuestionIndex + 1) * 10}s', Colors.blue),
              ],
            ),

            const SizedBox(height: 32),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context); // Close results
                      Navigator.pop(context, false); // Back to lesson
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: Color(0xFF58CC02)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Review Lesson',
                      style: TextStyle(color: Color(0xFF58CC02)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context); // Close results
                      Navigator.pop(context, true); // Back to home with success
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF58CC02),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Continue'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF58CC02),
        foregroundColor: Colors.white,
        title: Text('Quiz ${_currentQuestionIndex + 1}/${widget.quizzes.length}'),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return LinearProgressIndicator(
                value: (_currentQuestionIndex + _progressAnimation.value) / widget.quizzes.length,
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                minHeight: 4,
              );
            },
          ),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: widget.quizzes.length,
        itemBuilder: (context, index) {
          final quiz = widget.quizzes[index];
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Question card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF58CC02).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Question ${index + 1}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF58CC02),
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.star,
                                    size: 16,
                                    color: Colors.orange,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${quiz.xpReward} XP',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          quiz.question,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4B4B4B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Answer options
                Expanded(
                  child: ListView.builder(
                    itemCount: quiz.options.length,
                    itemBuilder: (context, optionIndex) {
                      bool isSelected = _selectedAnswerIndex == optionIndex;
                      bool isCorrect = optionIndex == quiz.correctAnswerIndex;
                      
                      Color cardColor = Colors.white;
                      Color borderColor = Colors.grey.shade300;
                      IconData? icon;
                      
                      if (_isAnswered) {
                        if (isSelected) {
                          if (_isCorrect) {
                            cardColor = Colors.green.shade50;
                            borderColor = Colors.green;
                            icon = Icons.check_circle;
                          } else {
                            cardColor = Colors.red.shade50;
                            borderColor = Colors.red;
                            icon = Icons.cancel;
                          }
                        } else if (isCorrect) {
                          cardColor = Colors.green.shade50;
                          borderColor = Colors.green;
                          icon = Icons.check_circle;
                        }
                      } else if (isSelected) {
                        cardColor = const Color(0xFF58CC02).withOpacity(0.1);
                        borderColor = const Color(0xFF58CC02);
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          elevation: isSelected && !_isAnswered ? 4 : 2,
                          color: cardColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: borderColor, width: 1),
                          ),
                          child: InkWell(
                            onTap: () => _selectAnswer(optionIndex),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: borderColor,
                                        width: 2,
                                      ),
                                      color: isSelected || (_isAnswered && isCorrect)
                                          ? borderColor
                                          : Colors.transparent,
                                    ),
                                    child: Center(
                                      child: Text(
                                        String.fromCharCode(65 + optionIndex), // A, B, C, D
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isSelected || (_isAnswered && isCorrect)
                                              ? Colors.white
                                              : borderColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      quiz.options[optionIndex],
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: _isAnswered && isCorrect
                                            ? Colors.green.shade700
                                            : _isAnswered && isSelected && !_isCorrect
                                                ? Colors.red.shade700
                                                : const Color(0xFF4B4B4B),
                                      ),
                                    ),
                                  ),
                                  if (_isAnswered && icon != null) ...[
                                    const SizedBox(width: 8),
                                    Icon(
                                      icon,
                                      color: isSelected
                                          ? _isCorrect ? Colors.green : Colors.red
                                          : isCorrect ? Colors.green : null,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Explanation (shown after answer)
                if (_isAnswered && quiz.explanation.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.blue.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.blue.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: Colors.blue.shade600,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Explanation',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  quiz.explanation,
                                  style: TextStyle(
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}