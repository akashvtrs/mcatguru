import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:mcatguru/quizscreen.dart';
import 'dart:math';

// Import your QuizScreen here
// import 'quiz_screen.dart';

class HomeScreen extends StatefulWidget {
  final User user;

  HomeScreen({required this.user});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<String> availableSections = [];
  Map<String, int> sectionQuestionCounts = {};
  Map<String, Map<String, dynamic>?> userProgress = {};
  bool isLoading = true;
   
  Map<String, dynamic>? randomQuestion;
  bool showAnswer = false;
  bool isLoadingQuestion = true;

  @override
  void initState() {
    super.initState();
    _loadAvailableSections();
    _loadUserProgress();
    _loadRandomQuestion();
  }

  Future<void> _loadRandomQuestion() async {
    try {
      setState(() {
        isLoadingQuestion = true;
        showAnswer = false;
      });

      // Get all questions from Firestore
      final querySnapshot = await _firestore
          .collection('quiz_questions')
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // Select a random question
        final random = Random();
        final randomDoc = querySnapshot.docs[random.nextInt(querySnapshot.docs.length)];
        
        setState(() {
          randomQuestion = randomDoc.data();
          isLoadingQuestion = false;
        });
      } else {
        setState(() {
          randomQuestion = null;
          isLoadingQuestion = false;
        });
      }
    } catch (e) {
      print('Error loading random question: $e');
      setState(() {
        randomQuestion = null;
        isLoadingQuestion = false;
      });
    }
  }

  Future<void> _loadAvailableSections() async {
    try {
      // Get all unique section IDs from quiz_questions
      final querySnapshot = await _firestore
          .collection('quiz_questions')
          .get();

      final sectionsMap = <String, int>{};
      for (var doc in querySnapshot.docs) {
        final sectionId = doc.data()['sectionId'] as String;
        sectionsMap[sectionId] = (sectionsMap[sectionId] ?? 0) + 1;
      }

      setState(() {
        availableSections = sectionsMap.keys.toList()..sort();
        sectionQuestionCounts = sectionsMap;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading sections: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _loadUserProgress() async {
    try {
      // Get user's quiz sessions to show progress
      final querySnapshot = await _firestore
          .collection('quiz_sessions')
          .where('userId', isEqualTo: widget.user.uid)
          .get();

      final progressMap = <String, Map<String, dynamic>>{};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final sectionId = data['sectionId'] as String;
        final percentage = data['percentage'] as int;
        final completedAt = data['completedAt'] as Timestamp;
        
        // Keep only the latest attempt for each section
        if (!progressMap.containsKey(sectionId) || 
            completedAt.compareTo(progressMap[sectionId]!['completedAt']) > 0) {
          progressMap[sectionId] = {
            'percentage': percentage,
            'completedAt': completedAt,
            'correctAnswers': data['correctAnswers'],
            'totalQuestions': data['totalQuestions'],
          };
        }
      }

      setState(() {
        userProgress = progressMap;
      });
    } catch (e) {
      print('Error loading user progress: $e');
    }
  }

  void _navigateToQuiz(String sectionId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizScreen(
          user: widget.user,
          sectionId: sectionId,
        ),
      ),
    ).then((_) {
      // Refresh progress when returning from quiz
      _loadUserProgress();
    });
  }

  void _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pop(); // Return to login screen
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error signing out: $e')),
      );
    }
  }

  void _toggleAnswer() {
    setState(() {
      showAnswer = !showAnswer;
    });
  }

  void _getNewQuestion() {
    _loadRandomQuestion();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFF97316),
        foregroundColor: Colors.white,
        title: Text(
          "QuizMaster",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: CircleAvatar(
              backgroundImage: widget.user.photoURL != null 
                  ? NetworkImage(widget.user.photoURL!)
                  : null,
              backgroundColor: Colors.white,
              child: widget.user.photoURL == null 
                  ? Icon(Icons.person, color: Color(0xFFF97316))
                  : null,
              radius: 16,
            ),
            onSelected: (value) {
              if (value == 'signout') {
                _signOut();
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user.displayName ?? 'User',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    Text(
                      widget.user.email ?? '',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Color(0xFFEF4444)),
                    SizedBox(width: 8),
                    Text('Sign Out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: isLoading 
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Color(0xFFF97316),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Loading quiz sections...',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : _buildHomeContent(),
    );
  }

  Widget _buildRandomQuestionCard() {
    return Container(
      margin: EdgeInsets.only(bottom: 24),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 3,
        shadowColor: Colors.black.withOpacity(0.1),
        child: Container(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Color(0xFF3B82F6).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.lightbulb_outline,
                      color: Color(0xFF3B82F6),
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Learn Something New',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _getNewQuestion,
                    icon: Icon(
                      Icons.refresh,
                      color: Color(0xFF6B7280),
                      size: 20,
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 16),
              
              if (isLoadingQuestion)
                Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: Color(0xFF3B82F6),
                      strokeWidth: 2,
                    ),
                  ),
                )
              else if (randomQuestion != null) ...[
                // Question section
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.help_outline,
                            color: Color(0xFF3B82F6),
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Question',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3B82F6),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        randomQuestion!['question'] ?? 'No question available',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF1F2937),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                
                SizedBox(height: 12),
                
                // Show/Hide Answer Button
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _toggleAnswer,
                    icon: Icon(
                      showAnswer ? Icons.visibility_off : Icons.visibility,
                      size: 18,
                    ),
                    label: Text(showAnswer ? 'Hide Answer' : 'Show Answer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
                
                // Answer section (conditionally shown)
                if (showAnswer) ...[
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: Color(0xFF10B981),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Correct Answer',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF10B981),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          randomQuestion!['correctAnswer'] ?? 'No answer available',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF065F46),
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                        if (randomQuestion!['explanation'] != null && 
                            randomQuestion!['explanation'].toString().isNotEmpty) ...[
                          SizedBox(height: 12),
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Explanation:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF047857),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  randomQuestion!['explanation'],
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF047857),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                
                // Section info
                if (randomQuestion!['sectionId'] != null) ...[
                  SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(0xFFF97316).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'From: ${randomQuestion!['sectionId'].toString().toUpperCase()}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFFF97316),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ]
              else
                Container(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.quiz_outlined,
                        size: 40,
                        color: Color(0xFF6B7280),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No questions available yet',
                        style: TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return RefreshIndicator(
      color: Color(0xFFF97316),
      onRefresh: () async {
        await _loadAvailableSections();
        await _loadUserProgress();
        await _loadRandomQuestion();
      },
      child: SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome section
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFF97316),
                      Color(0xFFEA580C),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFFF97316).withOpacity(0.3),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back,',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            widget.user.displayName?.split(' ').first ?? 'Student',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Ready for today\'s challenge?',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.quiz,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: 24),
              
              // Random Question Card
              _buildRandomQuestionCard(),
              
              // Stats section
              if (userProgress.isNotEmpty) ...[
                Text(
                  'Your Progress',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
                SizedBox(height: 16),
                _buildStatsCards(),
                SizedBox(height: 32),
              ],
              
              // Available sections
              Text(
                'Quiz Sections',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              SizedBox(height: 16),
              
              if (availableSections.isEmpty)
                Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.quiz_outlined,
                        size: 48,
                        color: Color(0xFF6B7280),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'No quiz sections available yet',
                        style: TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...availableSections.map((sectionId) => _buildSectionCard(sectionId)).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCards() {
    final completedSections = userProgress.length;
    final totalSections = availableSections.length;
    final averageScore = userProgress.isEmpty 
        ? 0.0 
        : userProgress.values
            .map((progress) => progress?['percentage'] as int)
            .reduce((a, b) => a + b) / userProgress.length;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Completed',
            '$completedSections/$totalSections',
            Icons.check_circle_outline,
            Color(0xFF10B981),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Average Score',
            '${averageScore.round()}%',
            Icons.trending_up,
            Color(0xFF0EA5E9),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(String sectionId) {
    final questionCount = sectionQuestionCounts[sectionId] ?? 0;
    final progress = userProgress[sectionId];
    final hasCompleted = progress != null;
    final percentage = hasCompleted ? progress['percentage'] as int : 0;
    
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        child: InkWell(
          onTap: () => _navigateToQuiz(sectionId),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.quiz,
                        color: Color(0xFFF97316),
                        size: 24,
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sectionId.toUpperCase(),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                          Text(
                            '$questionCount questions',
                            style: TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasCompleted)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: percentage >= 70 ? Color(0xFFF0FDF4) : Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              percentage >= 70 ? Icons.check_circle : Icons.refresh,
                              size: 16,
                              color: percentage >= 70 ? Color(0xFF10B981) : Color(0xFFEF4444),
                            ),
                            SizedBox(width: 4),
                            Text(
                              '$percentage%',
                              style: TextStyle(
                                color: percentage >= 70 ? Color(0xFF065F46) : Color(0xFF991B1B),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Color(0xFF6B7280),
                      size: 16,
                    ),
                  ],
                ),
                
                if (hasCompleted) ...[
                  SizedBox(height: 16),
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: percentage / 100,
                      child: Container(
                        decoration: BoxDecoration(
                          color: percentage >= 70 ? Color(0xFF10B981) : Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    hasCompleted 
                        ? 'Last attempt: ${progress['correctAnswers']}/${progress['totalQuestions']} correct'
                        : 'Not attempted yet',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}