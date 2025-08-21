import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class QuizQuestion {
  final String id;
  final String questionText;
  final List<String> options;
  final String correctAnswerText;
  final String explanation;
  final String sectionId;
  final List<String> topics;

  QuizQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctAnswerText,
    required this.explanation,
    required this.sectionId,
    required this.topics,
  });

  factory QuizQuestion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return QuizQuestion(
      id: doc.id,
      questionText: data['questionText'] ?? '',
      options: List<String>.from(data['options'] ?? []),
      correctAnswerText: data['correctAnswerText'] ?? '',
      explanation: data['explanation'] ?? '',
      sectionId: data['sectionId'] ?? '',
      topics: List<String>.from(data['topics'] ?? []),
    );
  }
}

class UserAnswer {
  final String userId;
  final String questionId;
  final String selectedAnswer;
  final bool isCorrect;
  final DateTime timestamp;
  final String sectionId;

  UserAnswer({
    required this.userId,
    required this.questionId,
    required this.selectedAnswer,
    required this.isCorrect,
    required this.timestamp,
    required this.sectionId,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'questionId': questionId,
      'selectedAnswer': selectedAnswer,
      'isCorrect': isCorrect,
      'timestamp': timestamp,
      'sectionId': sectionId,
    };
  }
}

class QuizScreen extends StatefulWidget {
  final User user;
  final String sectionId;

  QuizScreen({required this.user, required this.sectionId});

  @override
  _QuizScreenState createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int currentQuestionIndex = 0;
  String? selectedAnswer;
  bool showExplanation = false;
  List<UserAnswer> userAnswers = [];
  List<QuizQuestion> quizQuestions = [];
  bool isLoading = true;
  String? error;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      final querySnapshot = await _firestore
          .collection('quiz_questions')
          .where('sectionId', isEqualTo: widget.sectionId)
          .get();

      final questions = querySnapshot.docs
          .map((doc) => QuizQuestion.fromFirestore(doc))
          .toList();

      setState(() {
        quizQuestions = questions;
        isLoading = false;
      });

      if (questions.isEmpty) {
        setState(() {
          error = 'No questions found for this section';
        });
      }
    } catch (e) {
      setState(() {
        error = 'Failed to load questions: $e';
        isLoading = false;
      });
    }
  }

  void _selectAnswer(String answer) {
    if (showExplanation) return; // Prevent changing answer after submission
    
    setState(() {
      selectedAnswer = answer;
    });
  }

  Future<void> _submitAnswer() async {
    if (selectedAnswer == null) return;

    final currentQuestion = quizQuestions[currentQuestionIndex];
    final isCorrect = selectedAnswer == currentQuestion.correctAnswerText;

    final userAnswer = UserAnswer(
      userId: widget.user.uid,
      questionId: currentQuestion.id,
      selectedAnswer: selectedAnswer!,
      isCorrect: isCorrect,
      timestamp: DateTime.now(),
      sectionId: widget.sectionId,
    );

    userAnswers.add(userAnswer);

    setState(() {
      showExplanation = true;
    });

    // Save to Firestore
    await _saveUserAnswer(userAnswer);
  }

  Future<void> _saveUserAnswer(UserAnswer answer) async {
    try {
      await _firestore
          .collection('user_answers')
          .add(answer.toFirestore());
      print('Answer saved successfully');
    } catch (e) {
      print('Error saving answer: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save answer: $e')),
      );
    }
  }

  void _nextQuestion() {
    if (currentQuestionIndex < quizQuestions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        selectedAnswer = null;
        showExplanation = false;
      });
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    final correctAnswers = userAnswers.where((a) => a.isCorrect).length;
    final totalQuestions = userAnswers.length;
    final percentage = (correctAnswers / totalQuestions * 100).round();

    // Save quiz session summary
    await _saveQuizSession(correctAnswers, totalQuestions, percentage);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          'Quiz Complete!',
          style: TextStyle(
            color: Color(0xFF1E3A8A),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Container(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                percentage >= 70 ? Icons.emoji_events : Icons.info_outline,
                size: 48,
                color: percentage >= 70 ? Color(0xFFF97316) : Color(0xFF6B7280),
              ),
              SizedBox(height: 16),
              Text(
                'Score: $correctAnswers/$totalQuestions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Percentage: $percentage%',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: percentage >= 70 ? Color(0xFF10B981) : Color(0xFFEF4444),
                ),
              ),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Section: ${widget.sectionId.toUpperCase()}',
                  style: TextStyle(
                    color: Color(0xFFF97316),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              'Continue',
              style: TextStyle(
                color: Color(0xFFF97316),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveQuizSession(int correctAnswers, int totalQuestions, int percentage) async {
    try {
      await _firestore.collection('quiz_sessions').add({
        'userId': widget.user.uid,
        'sectionId': widget.sectionId,
        'correctAnswers': correctAnswers,
        'totalQuestions': totalQuestions,
        'percentage': percentage,
        'completedAt': DateTime.now(),
        'questionIds': quizQuestions.map((q) => q.id).toList(),
      });
    } catch (e) {
      print('Error saving quiz session: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFF97316),
        foregroundColor: Colors.white,
        title: Text(
          '${widget.sectionId.toUpperCase()} Quiz',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (!isLoading && quizQuestions.isNotEmpty)
            Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  '${currentQuestionIndex + 1}/${quizQuestions.length}',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Color(0xFFF97316),
            ),
            SizedBox(height: 16),
            Text(
              'Loading questions...',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Color(0xFFEF4444),
            ),
            SizedBox(height: 16),
            Text(
              error!,
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadQuestions,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFF97316),
                foregroundColor: Colors.white,
              ),
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (quizQuestions.isEmpty) {
      return Center(
        child: Text(
          'No questions available',
          style: TextStyle(
            color: Color(0xFF6B7280),
            fontSize: 16,
          ),
        ),
      );
    }

    return _buildQuizContent();
  }

  Widget _buildQuizContent() {
    final currentQuestion = quizQuestions[currentQuestionIndex];
    
    return SafeArea(
      child: Column(
        children: [
          // Progress indicator
          Container(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(
              value: (currentQuestionIndex + 1) / quizQuestions.length,
              backgroundColor: Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFF97316)),
              minHeight: 6,
            ),
          ),
          
          // Topics tags
          if (currentQuestion.topics.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: currentQuestion.topics.map((topic) => 
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Color(0xFFF97316).withOpacity(0.3)),
                    ),
                    child: Text(
                      topic,
                      style: TextStyle(
                        color: Color(0xFFF97316),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ).toList(),
              ),
            ),
          
          // Question content
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      currentQuestion.questionText,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  
                  SizedBox(height: 24),
                  
                  // Answer options
                  ...currentQuestion.options.asMap().entries.map((entry) {
                    final index = entry.key;
                    final option = entry.value;
                    final isSelected = selectedAnswer == option;
                    final isCorrect = option == currentQuestion.correctAnswerText;
                    
                    Color cardColor = Colors.white;
                    Color borderColor = Color(0xFFE5E7EB);
                    Color textColor = Color(0xFF1F2937);
                    
                    if (showExplanation) {
                      if (isCorrect) {
                        cardColor = Color(0xFFF0FDF4);
                        borderColor = Color(0xFF10B981);
                        textColor = Color(0xFF065F46);
                      } else if (isSelected && !isCorrect) {
                        cardColor = Color(0xFFFEF2F2);
                        borderColor = Color(0xFFEF4444);
                        textColor = Color(0xFF991B1B);
                      }
                    } else if (isSelected) {
                      cardColor = Color(0xFFFFF7ED);
                      borderColor = Color(0xFFF97316);
                      textColor = Color(0xFF9A3412);
                    }
                    
                    return Container(
                      margin: EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () => _selectAnswer(option),
                        child: Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor, width: 2),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected ? Color(0xFFF97316) : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected ? Color(0xFFF97316) : Color(0xFFD1D5DB),
                                    width: 2,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    String.fromCharCode(65 + index), // A, B, C, D
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : Color(0xFF6B7280),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: textColor,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (showExplanation)
                                Icon(
                                  isCorrect ? Icons.check_circle : (isSelected ? Icons.cancel : null),
                                  color: isCorrect ? Color(0xFF10B981) : Color(0xFFEF4444),
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                  
                  // Explanation
                  if (showExplanation)
                    Container(
                      margin: EdgeInsets.only(top: 24),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFF0F9FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Color(0xFF0EA5E9).withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.lightbulb_outline,
                                color: Color(0xFF0EA5E9),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Explanation',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0EA5E9),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            currentQuestion.explanation,
                            style: TextStyle(
                              color: Color(0xFF0F172A),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          
          // Action buttons
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                if (!showExplanation)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: selectedAnswer != null ? _submitAnswer : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFF97316),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        disabledBackgroundColor: Color(0xFFD1D5DB),
                      ),
                      child: Text(
                        'Submit Answer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                
                if (showExplanation)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _nextQuestion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFF97316),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        currentQuestionIndex < quizQuestions.length - 1 
                            ? 'Next Question' 
                            : 'Finish Quiz',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}