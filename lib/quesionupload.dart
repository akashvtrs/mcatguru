import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class QuestionUploadScreen extends StatefulWidget {
  @override
  _QuestionUploadScreenState createState() => _QuestionUploadScreenState();
}

class _QuestionUploadScreenState extends State<QuestionUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Form controllers
  final TextEditingController _questionController = TextEditingController();
  final TextEditingController _explanationController = TextEditingController();
  final List<TextEditingController> _optionControllers = 
      List.generate(4, (index) => TextEditingController());

  // Form data
  String _selectedSection = 'cars';
  String _correctAnswer = '';
  List<String> _selectedTopics = [];
  bool _isUploading = false;

  // Available sections
  final List<Map<String, String>> _sections = [
    {'id': 'cars', 'name': 'CARS - Critical Analysis & Reasoning Skills'},
    {'id': 'bbfl', 'name': 'BBFL - Biological & Biochemical Foundations of Living Systems'},
    {'id': 'cpbs', 'name': 'CPBS - Chemical & Physical Foundations of Biological Systems'},
    {'id': 'psbb', 'name': 'PSBB - Psychological, Social & Biological Foundations of Behavior'},
  ];

  // Available topics by section
  final Map<String, List<String>> _topicsBySection = {
    'cars': [
      'Comprehension & Identifying the Main Idea',
      'Reasoning Within the Text',
      'Reasoning Beyond the Text',
      'Tone, Bias & Perspective',
      'Author\'s Purpose & Intent',
      'Logical Structure & Organization',
    ],
    'bbfl': [
      'Biomolecules',
      'Molecular Biology',
      'Cell Biology',
      'Genetics',
      'Evolution',
      'Biological Systems',
    ],
    'cpbs': [
      'Chemical Foundations',
      'Physical Foundations',
      'Biochemical Processes',
      'Thermodynamics',
      'Kinetics',
      'Equilibrium',
    ],
    'psbb': [
      'Psychological Foundations',
      'Social Processes',
      'Biological Foundations',
      'Behavior',
      'Learning & Memory',
      'Cognition',
    ],
  };

  @override
  void dispose() {
    _questionController.dispose();
    _explanationController.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _uploadQuestion() async {
    if (!_formKey.currentState!.validate()) return;

    if (_correctAnswer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select the correct answer'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    if (_selectedTopics.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select at least one topic'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final questionData = {
        'questionText': _questionController.text.trim(),
        'options': _optionControllers.map((controller) => controller.text.trim()).toList(),
        'correctAnswerText': _correctAnswer,
        'explanation': _explanationController.text.trim(),
        'sectionId': _selectedSection,
        'topics': _selectedTopics,
        'createdAt': FieldValue.serverTimestamp(),
        'difficulty': 'medium', // You can add difficulty selection
      };

      await _firestore.collection('quiz_questions').add(questionData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Question uploaded successfully!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );

      _clearForm();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error uploading question: $e'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _clearForm() {
    _questionController.clear();
    _explanationController.clear();
    for (var controller in _optionControllers) {
      controller.clear();
    }
    setState(() {
      _correctAnswer = '';
      _selectedTopics.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFF97316),
        foregroundColor: Colors.white,
        title: Text(
          'Upload Question',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: _clearForm,
            child: Text(
              'Clear',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section Selection
              _buildSectionHeader('Select Section'),
              _buildSectionSelector(),
              
              SizedBox(height: 24),
              
              // Question Text
              _buildSectionHeader('Question Text'),
              _buildQuestionTextInput(),
              
              SizedBox(height: 24),
              
              // Answer Options
              _buildSectionHeader('Answer Options'),
              _buildAnswerOptions(),
              
              SizedBox(height: 24),
              
              // Correct Answer Selection
              _buildSectionHeader('Correct Answer'),
              _buildCorrectAnswerSelector(),
              
              SizedBox(height: 24),
              
              // Topics Selection
              _buildSectionHeader('Topics'),
              _buildTopicsSelector(),
              
              SizedBox(height: 24),
              
              // Explanation
              _buildSectionHeader('Explanation'),
              _buildExplanationInput(),
              
              SizedBox(height: 32),
              
              // Upload Button
              _buildUploadButton(),
              
              SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1E3A8A),
        ),
      ),
    );
  }

  Widget _buildSectionSelector() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE5E7EB)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSection,
          isExpanded: true,
          onChanged: (String? newValue) {
            setState(() {
              _selectedSection = newValue!;
              _selectedTopics.clear(); // Clear topics when section changes
            });
          },
          items: _sections.map<DropdownMenuItem<String>>((section) {
            return DropdownMenuItem<String>(
              value: section['id'],
              child: Text(
                section['name']!,
                style: TextStyle(fontSize: 16),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildQuestionTextInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE5E7EB)),
      ),
      child: TextFormField(
        controller: _questionController,
        maxLines: 8,
        decoration: InputDecoration(
          hintText: 'Enter your question text here...',
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(16),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Question text is required';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildAnswerOptions() {
    return Column(
      children: List.generate(4, (index) {
        return Container(
          margin: EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Color(0xFFE5E7EB)),
          ),
          child: TextFormField(
            controller: _optionControllers[index],
            decoration: InputDecoration(
              labelText: 'Option ${String.fromCharCode(65 + index)}',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16),
              prefixIcon: Container(
                margin: EdgeInsets.all(12),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFF97316).withOpacity(0.1),
                  border: Border.all(color: Color(0xFFF97316)),
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + index),
                    style: TextStyle(
                      color: Color(0xFFF97316),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Option ${String.fromCharCode(65 + index)} is required';
              }
              return null;
            },
          ),
        );
      }),
    );
  }

  Widget _buildCorrectAnswerSelector() {
    return Column(
      children: List.generate(4, (index) {
        final optionLabel = String.fromCharCode(65 + index);
        final isSelected = _correctAnswer == _optionControllers[index].text;
        
        return Container(
          margin: EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () {
              setState(() {
                _correctAnswer = _optionControllers[index].text;
              });
            },
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected ? Color(0xFFF0FDF4) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? Color(0xFF10B981) : Color(0xFFE5E7EB),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? Color(0xFF10B981) : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? Color(0xFF10B981) : Color(0xFFD1D5DB),
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? Icon(Icons.check, size: 12, color: Colors.white)
                        : null,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Option $optionLabel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Color(0xFF065F46) : Color(0xFF374151),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _optionControllers[index].text.isNotEmpty 
                          ? _optionControllers[index].text 
                          : 'Enter option $optionLabel first',
                      style: TextStyle(
                        color: _optionControllers[index].text.isNotEmpty 
                            ? Color(0xFF6B7280) 
                            : Color(0xFF9CA3AF),
                        fontStyle: _optionControllers[index].text.isNotEmpty 
                            ? FontStyle.normal 
                            : FontStyle.italic,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildTopicsSelector() {
    final availableTopics = _topicsBySection[_selectedSection] ?? [];
    
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select relevant topics:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableTopics.map((topic) {
              final isSelected = _selectedTopics.contains(topic);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedTopics.remove(topic);
                    } else {
                      _selectedTopics.add(topic);
                    }
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Color(0xFFF97316) : Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? Color(0xFFF97316) : Color(0xFFD1D5DB),
                    ),
                  ),
                  child: Text(
                    topic,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Color(0xFF374151),
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildExplanationInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFE5E7EB)),
      ),
      child: TextFormField(
        controller: _explanationController,
        maxLines: 5,
        decoration: InputDecoration(
          hintText: 'Enter detailed explanation for the correct answer...',
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(16),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Explanation is required';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildUploadButton() {
    return Container(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isUploading ? null : _uploadQuestion,
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFF97316),
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          disabledBackgroundColor: Color(0xFFD1D5DB),
        ),
        child: _isUploading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Uploading...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_upload, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Upload Question',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}