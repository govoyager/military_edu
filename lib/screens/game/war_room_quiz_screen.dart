import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/models/weapon.dart';

class WarRoomQuizScreen extends StatefulWidget {
  const WarRoomQuizScreen({super.key});

  @override
  State<WarRoomQuizScreen> createState() => _WarRoomQuizScreenState();
}

class _WarRoomQuizScreenState extends State<WarRoomQuizScreen> with SingleTickerProviderStateMixin {
  int _score = 0;
  int _lives = 3;
  int _questionIndex = 0;
  int _timer = 10;
  Timer? _countdownTimer;
  Weapon? _currentWeapon;
  List<String> _options = [];
  bool _isAnswered = false;
  String? _selectedAnswer;
  late AnimationController _shakeController;
  List<Weapon> _allWeapons = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _initQuiz();
  }

  Future<void> _initQuiz() async {
    _allWeapons = await DatabaseService().getAllMachines();
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (_allWeapons.isNotEmpty) {
          _generateQuestion();
        }
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  void _generateQuestion() {
    if (_allWeapons.isEmpty) return;
    final random = Random();
    _currentWeapon = _allWeapons[random.nextInt(_allWeapons.length)];
    
    // Distractors from same type if possible
    List<Weapon> sameType = _allWeapons.where((w) => w.type == _currentWeapon!.type && w.name != _currentWeapon!.name).toList();
    if (sameType.length < 3) sameType = _allWeapons.where((w) => w.name != _currentWeapon!.name).toList();
    
    sameType.shuffle();
    _options = [
      _currentWeapon!.name,
      sameType[0].name,
      sameType[1].name,
      sameType[2].name,
    ];
    _options.shuffle();

    _timer = 10;
    _isAnswered = false;
    _selectedAnswer = null;
    _startTimer();
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timer > 0) {
        setState(() => _timer--);
      } else {
        _onAnswerSelected("TIMEOUT");
      }
    });
  }

  void _onAnswerSelected(String answer) {
    if (_isAnswered) return;
    _countdownTimer?.cancel();
    
    setState(() {
      _isAnswered = true;
      _selectedAnswer = answer;
      if (answer == _currentWeapon!.name) {
        _score += 10 + _timer; // Bonus for speed
      } else {
        _lives--;
        _shakeController.forward(from: 0);
      }
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (_lives > 0) {
        setState(() {
          _questionIndex++;
          _generateQuestion();
        });
      } else {
        _showGameOver();
      }
    });
  }

  void _showGameOver() {
    String rank = "RECRUIT";
    if (_score > 100) rank = "SERGEANT";
    if (_score > 250) rank = "MAJOR";
    if (_score > 500) rank = "GENERAL";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("MISSION COMPLETE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("RANK ACHIEVED", style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(rank, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
            const SizedBox(height: 24),
            Text("FINAL SCORE: $_score", style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("EXIT TO HUB", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _score = 0;
                _lives = 3;
                _questionIndex = 0;
                _generateQuestion();
              });
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text("REDEPLOY"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("WAR ROOM QUIZ", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text("SCORE: $_score", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // 1. Progress & Timer
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: List.generate(3, (index) => Icon(
                    Icons.favorite, 
                    color: index < _lives ? Colors.red : Colors.grey.shade800,
                  )),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _timer < 4 ? Colors.red.withOpacity(0.2) : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _timer < 4 ? Colors.red : Colors.white24),
                  ),
                  child: Text("00:0${_timer}", style: TextStyle(color: _timer < 4 ? Colors.red : Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            
            const SizedBox(height: 40),

            // 2. Question Area
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _currentWeapon == null 
                  ? const Center(child: Text("NO INTEL FOUND", style: TextStyle(color: Colors.white24)))
                  : AnimatedBuilder(
                      animation: _shakeController,
                      builder: (context, child) {
                        final sine = sin(4 * pi * _shakeController.value);
                        return Transform.translate(
                          offset: Offset(sine * 10, 0),
                          child: child,
                        );
                      },
                      child: Column(
                        children: [
                          const Text("IDENTIFY THE INTEL", style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
                          const SizedBox(height: 20),
                          Container(
                            height: 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white10),
                              image: DecorationImage(
                                image: NetworkImage(_currentWeapon!.imageUrl),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          ..._options.map((opt) => _buildOption(opt)),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(String text) {
    bool isCorrect = _isAnswered && text == _currentWeapon!.name;
    bool isWrong = _isAnswered && _selectedAnswer == text && text != _currentWeapon!.name;

    return GestureDetector(
      onTap: () => _onAnswerSelected(text),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isCorrect ? Colors.green.withOpacity(0.2) : (isWrong ? Colors.red.withOpacity(0.2) : Colors.white.withOpacity(0.05)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isCorrect ? Colors.green : (isWrong ? Colors.red : Colors.white10)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            if (isCorrect) const Icon(Icons.check_circle, color: Colors.green),
            if (isWrong) const Icon(Icons.cancel, color: Colors.red),
          ],
        ),
      ),
    );
  }
}
