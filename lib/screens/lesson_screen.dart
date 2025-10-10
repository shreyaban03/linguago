import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../models/quiz.dart';
import '../services/tts_service.dart';
import '../services/stt_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/scoring.dart';
import 'quiz_screen.dart';

class LessonScreen extends StatefulWidget {
  final Lesson lesson;

  const LessonScreen({super.key, required this.lesson});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final TTSService _ttsService = TTSService();
  final STTService _sttService = STTService();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  bool _isPlaying = false;
  bool _isListening = false;
  
  bool _isInitialized = false;
  String _recognizedText = '';
  String _feedbackMessage = '';
  int _pronunciationScore = 0;
  List<Quiz> _quizzes = [];

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    await _ttsService.initialize();
    await _sttService.initialize();
    await _loadQuizzes();
    
    setState(() {
      _isInitialized = true;
    });
  }

  Future<void> _loadQuizzes() async {
    try {
      final quizzes = await _firestoreService.getQuizzesForLesson(widget.lesson.id);
      setState(() {
        _quizzes = quizzes;
      });
    } catch (e) {
      print('Error loading quizzes: $e');
    }
  }

  Future<void> _playAudio() async {
    if (_isPlaying) {
      await _ttsService.stop();
      setState(() {
        _isPlaying = false;
      });
    } else {
      setState(() {
        _isPlaying = true;
      });
      
      await _ttsService.speak(widget.lesson.content);
      
      setState(() {
        _isPlaying = false;
      });
    }
  }

  Future<void> _startListening() async {
    if (!await _sttService.hasMicrophonePermission()) {
      bool granted = await _sttService.requestMicrophonePermission();
      if (!granted) {
        _showSnackBar('Microphone permission is required for pronunciation practice.');
        return;
      }
    }

    setState(() {
      _isListening = true;
      _recognizedText = '';
      _feedbackMessage = '';
      _pronunciationScore = 0;
    });

    try {
      await _sttService.startListening(
        onResult: (result) {
          setState(() {
            _recognizedText = result;
            _isListening = false;
          });
          _evaluatePronunciation(result);
        },
        onPartialResult: (result) {
          setState(() {
            _recognizedText = result;
          });
        },
        listenFor: const Duration(seconds: 10),
      );
    } catch (e) {
      setState(() {
        _isListening = false;
      });
      _showSnackBar('Error starting voice recognition: $e');
    }
  }

  void _evaluatePronunciation(String spokenText) {
    double similarity = ScoringUtils.calculateSimilarity(
      widget.lesson.content,
      spokenText,
    );
    
    int score = ScoringUtils.calculatePronunciationScore(
      widget.lesson.content,
      spokenText,
    );
    
    String feedback = ScoringUtils.getFeedbackMessage(similarity);
    
    setState(() {
      _pronunciationScore = score;
      _feedbackMessage = feedback;
    });

    // Award XP bonus if pronunciation is good
    if (similarity >= 0.7) {
      int bonusXP = ScoringUtils.calculateXPBonus(similarity, widget.lesson.xpReward);
      if (bonusXP > 0) {
        _awardBonusXP(bonusXP);
      }
    }
  }

  Future<void> _awardBonusXP(int bonusXP) async {
    try {
      await _firestoreService.updateUserProgress(
        _authService.currentUser!.uid,
        {'totalXP': FieldValue.increment(bonusXP)},
      );
      _showSnackBar('Great pronunciation! +$bonusXP XP bonus!');
    } catch (e) {
      print('Error awarding bonus XP: $e');
    }
  }

  Future<void> _completeLesson() async {
    try {
      await _firestoreService.markLessonCompleted(
        _authService.currentUser!.uid,
        widget.lesson.id,
        widget.lesson.xpReward,
      );

      _showSnackBar('Lesson completed! +${widget.lesson.xpReward} XP');

      // Navigate to quiz if available
      if (_quizzes.isNotEmpty) {
        if (mounted) {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => QuizScreen(quizzes: _quizzes),
            ),
          );
          
          if (result == true && mounted) {
            Navigator.pop(context, true);
          }
        }
      } else {
        if (mounted) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      _showSnackBar('Error completing lesson: $e');
    }
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _ttsService.stop();
    _sttService.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF58CC02),
        foregroundColor: Colors.white,
        title: Text(widget.lesson.title),
        elevation: 0,
      ),
      body: !_isInitialized
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Lesson content card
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
                                  widget.lesson.difficulty.toUpperCase(),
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
                                      '${widget.lesson.xpReward} XP',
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
                            widget.lesson.content,
                            style: const TextStyle(
                              fontSize: 20,
                              height: 1.5,
                              color: Color(0xFF4B4B4B),
                            ),
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // Audio controls
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _playAudio,
                                  icon: Icon(_isPlaying ? Icons.stop : Icons.play_arrow),
                                  label: Text(_isPlaying ? 'Stop Audio' : 'Play Audio'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF58CC02),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _isListening ? null : _startListening,
                                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                                  label: Text(_isListening ? 'Listening...' : 'Practice Speaking'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Speech recognition results
                  if (_recognizedText.isNotEmpty || _isListening) ...[
                    const SizedBox(height: 16),
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.record_voice_over,
                                  color: _isListening ? Colors.red : Colors.blue,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _isListening ? 'Listening...' : 'You said:',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_isListening)
                              const LinearProgressIndicator()
                            else if (_recognizedText.isNotEmpty) ...[
                              Text(
                                _recognizedText,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              if (_pronunciationScore > 0) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Text(
                                      'Score: $_pronunciationScore/100',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _pronunciationScore >= 70
                                            ? Colors.green
                                            : _pronunciationScore >= 50
                                                ? Colors.orange
                                                : Colors.red,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: LinearProgressIndicator(
                                        value: _pronunciationScore / 100,
                                        backgroundColor: Colors.grey[300],
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          _pronunciationScore >= 70
                                              ? Colors.green
                                              : _pronunciationScore >= 50
                                                  ? Colors.orange
                                                  : Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _feedbackMessage,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Vocabulary section
                  if (widget.lesson.vocabulary.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Vocabulary',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4B4B4B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.lesson.vocabulary.map((word) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.blue.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            word,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Complete lesson button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _completeLesson,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF58CC02),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _quizzes.isNotEmpty ? 'Complete & Take Quiz' : 'Complete Lesson',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}