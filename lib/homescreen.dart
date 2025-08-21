import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:mcatguru/quizscreen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadAvailableSections();
    _loadUserProgress();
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

  Widget _buildHomeContent() {
    return RefreshIndicator(
      color: Color(0xFFF97316),
      onRefresh: () async {
        await _loadAvailableSections();
        await _loadUserProgress();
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
              
              SizedBox(height: 32),
              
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
class StudySection {
  final String id;
  final String title;
  final String subtitle;
  final int avgScore;
  final int quizzesCompleted;
  final double change;
  final bool isPositive;
  final Icon icon;

  StudySection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.avgScore,
    required this.quizzesCompleted,
    required this.change,
    required this.isPositive,
    required this.icon,
  });
}

class StudyProgressScreen extends StatefulWidget {
  @override
  _StudyProgressScreenState createState() => _StudyProgressScreenState();
}

class _StudyProgressScreenState extends State<StudyProgressScreen> {
  int _selectedIndex = 0;

  final List<StudySection> studySections = [
    StudySection(
      id: 'bbfl',
      title: 'BBFL',
      subtitle: 'Biological & Biochemical Foundations of Living Systems',
      avgScore: 89,
      quizzesCompleted: 12,
      change: 3.5,
      isPositive: true,
      icon: Icon(
        Icons.book,
        size: 24,
        color: Color(0xFFF97316), // orange-500
      ),
    ),
    StudySection(
      id: 'cpbs',
      title: 'CPBS',
      subtitle: 'Chemical & Physical Foundations of Biological Systems',
      avgScore: 91,
      quizzesCompleted: 15,
      change: 1.2,
      isPositive: true,
      icon:  Icon(
        Icons.timer,
        size: 24,
        color: Color(0xFFF97316), // orange-500
      ),
    ),
    StudySection(
      id: 'cars',
      title: 'CARS',
      subtitle: 'Critical Analysis & Reasoning Skills',
      avgScore: 95,
      quizzesCompleted: 10,
      change: 2.1,
      isPositive: false,
      icon:  Icon(
        Icons.lightbulb_outline,
        size: 24,
        color: Color(0xFFF97316), // orange-500
      ),
    ),
    StudySection(
      id: 'psbb',
      title: 'PSBB',
      subtitle: 'Psychological, Social & Biological Foundations of Behavior',
      avgScore: 85,
      quizzesCompleted: 13,
      change: 4.7,
      isPositive: true,
      icon:  Icon(
        Icons.people_outline,
        size: 24,
        color: Color(0xFFF97316), // orange-500
      ),
    ),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient( 
            colors: [
              Color(0xFFcf581d), 
              Color(0xFFFF7A2B),  
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [ 
              _buildHeader(),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(0xFFF9FAFB), 
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(0),
                      topRight: Radius.circular(0),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 24, 16, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProgressSection(),
                        SizedBox(height: 24),
                        _buildSummaryCards(),
                        SizedBox(height: 24),
                        _buildStudySections(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }
 
  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Color(0xFFcf581d), width: 2), // orange-200
                  image: DecorationImage(
                    image: NetworkImage(
                      'https://api.builder.io/api/v1/image/assets/TEMP/9533017ffa7da0d8530a530b2d81220e7fbbbf64?width=90',
                    ),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SizedBox(width: 12),
              Text(
                'Hi Ryan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Color(0xFFdf7934), width: 2), // orange-200
              image: DecorationImage(
                image: NetworkImage(
                  'https://api.builder.io/api/v1/image/assets/TEMP/46961593e4fb7eb04f533d551c53d718711ac819?width=92',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'YOUR PROGRESS',
          style: TextStyle(
            color: Color(0xFF1E3A8A), // blue-800
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        Container(
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Score',
                          style: TextStyle(
                            color: Color(0xFF6B7280), // gray-500
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '90%',
                              style: TextStyle(
                                color: Color(0xFF1E3A8A), // blue-900
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8),
                               Icon(
                                    Icons.trending_up ,
                                  size: 12,
                                  color : Color(0xFF10B981)  , // green-500 or red-500
                                ),
                            Text(
                              '3.2%',
                              style: TextStyle(
                                color: Color(0xFF10B981), // green-500
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Questions Answered',
                          style: TextStyle(
                            color: Color(0xFF6B7280), // gray-500
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 4),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '450',
                              style: TextStyle(
                                color: Color(0xFF1E3A8A), // blue-900
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'out of 500',
                              style: TextStyle(
                                color: Color(0xFF9CA3AF), // gray-400
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFFcf581d), // orange-600
                    foregroundColor:  Colors.white, // orange-100
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'View Detailed Analytics',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.chevron_right, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.all(16),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: Colors.green, // gray-500
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Quizzes Completed',
                      style: TextStyle(
                        color: Color(0xFF4B5563), // gray-600
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  '50',
                  style: TextStyle(
                    color: Color(0xFF1E3A8A), // blue-800
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: EdgeInsets.all(16),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color:Colors.blue, // gray-500
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Last Quiz',
                      style: TextStyle(
                        color: Color(0xFF4B5563), // gray-600
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'BBFL',
                  style: TextStyle(
                    color: Color(0xFF1E3A8A), // blue-800
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '91%',
                      style: TextStyle(
                        color: Color(0xFFF97316), // orange-500
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Jun 5, 2:30 PM',
                      style: TextStyle(
                        color: Color(0xFF9CA3AF), // gray-400
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudySections() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'STUDY SECTIONS',
          style: TextStyle(
            color: Color(0xFF1E3A8A), // blue-800
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: studySections.length,
          separatorBuilder: (context, index) => SizedBox(height: 16),
          itemBuilder: (context, index) {
            final section = studySections[index];
            return Container(
              padding: EdgeInsets.all(16),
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
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Color(0xFFFFF7ED), // orange-50
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: section.icon),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              section.title,
                              style: TextStyle(
                                color: Color(0xFF1E3A8A), // blue-800
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  'Avg. score:',
                                  style: TextStyle(
                                    color: Color(0xFF6B7280), // gray-500
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '${section.avgScore}%',
                                  style: TextStyle(
                                    color: Color(0xFF1D4ED8), // blue-700
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          section.subtitle,
                          style: TextStyle(
                            color: Color(0xFF6B7280), // gray-500
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 12),
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: Color(0xFFE5E7EB), // gray-200
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: section.avgScore / 100,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Color(0xFFF97316), // orange-500
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${section.quizzesCompleted} quizzes completed',
                              style: TextStyle(
                                color: Color(0xFF6B7280), // gray-500
                                fontSize: 14,
                              ),
                            ),
                            Row(
                              children: [
                                Icon(
                                  section.isPositive ? Icons.trending_up : Icons.trending_down,
                                  size: 12,
                                  color: section.isPositive ? Color(0xFF10B981) : Color(0xFFEF4444), // green-500 or red-500
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '${section.isPositive ? '+' : '-'}${section.change}%',
                                  style: TextStyle(
                                    color: section.isPositive ? Color(0xFF10B981) : Color(0xFFEF4444), // green-500 or red-500
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    color: Color(0xFF9CA3AF), // gray-400
                    size: 20,
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE5E7EB), width: 1), // gray-200
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home, 'Home', 0),
              _buildNavItem(Icons.bar_chart, 'Dashboard', 1),
              _buildNavItem(Icons.settings, 'Settings', 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;
    final color = isSelected ? Color(0xFFF97316) : Color(0xFF9CA3AF); // orange-500 or gray-400

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 24,
            color: color,
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
