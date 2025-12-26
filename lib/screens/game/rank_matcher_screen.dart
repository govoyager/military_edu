import 'package:flutter/material.dart';
import 'package:military_edu_app/utils/constants.dart';

class RankMatcherScreen extends StatefulWidget {
  const RankMatcherScreen({super.key});

  @override
  State<RankMatcherScreen> createState() => _RankMatcherScreenState();
}

class _RankMatcherScreenState extends State<RankMatcherScreen> {
  int _score = 0;
  int _questionCount = 0;
  final int _totalQuestions = 10;
  
  late RankItem _currentRank;
  late List<RankItem> _options;
  bool _isAnswered = false;
  String? _selectedName;

  final List<RankItem> _ranks = [
    RankItem("Private", "https://upload.wikimedia.org/wikipedia/commons/4/47/US_Army_OR-1.svg"),
    RankItem("Corporal", "https://upload.wikimedia.org/wikipedia/commons/4/4b/US_Army_OR-4.svg"),
    RankItem("Sergeant", "https://upload.wikimedia.org/wikipedia/commons/d/df/US_Army_OR-5.svg"),
    RankItem("Staff Sergeant", "https://upload.wikimedia.org/wikipedia/commons/e/e0/US_Army_OR-6.svg"),
    RankItem("Captain", "https://upload.wikimedia.org/wikipedia/commons/d/df/US_Army_O-3.svg"),
    RankItem("Major", "https://upload.wikimedia.org/wikipedia/commons/1/15/US_Army_O-4.svg"),
    RankItem("Lieutenant Colonel", "https://upload.wikimedia.org/wikipedia/commons/6/6c/US_Army_O-5.svg"),
    RankItem("Colonel", "https://upload.wikimedia.org/wikipedia/commons/e/ec/US_Army_O-6.svg"),
    RankItem("General", "https://upload.wikimedia.org/wikipedia/commons/4/4b/US_Army_O-10.svg"),
  ];

  @override
  void initState() {
    super.initState();
    _nextQuestion();
  }

  void _nextQuestion() {
    if (_questionCount >= _totalQuestions) {
      _showResults();
      return;
    }

    setState(() {
      _isAnswered = false;
      _selectedName = null;
      _ranks.shuffle();
      _currentRank = _ranks[0];
      
      _options = [_currentRank];
      final others = _ranks.where((r) => r.name != _currentRank.name).toList();
      others.shuffle();
      _options.addAll(others.take(3));
      _options.shuffle();
      
      _questionCount++;
    });
  }

  void _onAnswer(String name) {
    if (_isAnswered) return;
    setState(() {
      _isAnswered = true;
      _selectedName = name;
      if (name == _currentRank.name) _score++;
    });

    Future.delayed(const Duration(seconds: 1), _nextQuestion);
  }

  void _showResults() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("RANK ASSESSMENT COMPLETE", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text("Accurate Identification: $_score/$_totalQuestions", style: const TextStyle(color: Colors.white70, fontSize: 18)),
        actions: [
          TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text("EXIT")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _score = 0;
                _questionCount = 0;
                _nextQuestion();
              });
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text("RE-TEST"),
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
        title: const Text("RANK MATCHER", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          children: [
            Text("QUESTION $_questionCount OF $_totalQuestions", style: const TextStyle(color: Colors.white30, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            
            // Rank Insignia Card
            Container(
              height: 180,
              width: 140,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white10),
              ),
              child: Image.network(_currentRank.imageUrl, errorBuilder: (c,o,s) => const Icon(Icons.military_tech, size: 60, color: Colors.white24)),
            ),
            
            const SizedBox(height: 60),
            const Text("IDENTIFY INSIGNIA", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 30),
            
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 2.5,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: _options.map((opt) => _buildOption(opt.name)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(String name) {
    bool isCorrect = _isAnswered && name == _currentRank.name;
    bool isWrong = _isAnswered && _selectedName == name && name != _currentRank.name;

    return GestureDetector(
      onTap: () => _onAnswer(name),
      child: Container(
        decoration: BoxDecoration(
          color: isCorrect ? Colors.green.withOpacity(0.2) : (isWrong ? Colors.red.withOpacity(0.2) : Colors.white.withOpacity(0.03)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isCorrect ? Colors.green : (isWrong ? Colors.red : Colors.white10)),
        ),
        child: Center(
          child: Text(name.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

class RankItem {
  final String name;
  final String imageUrl;
  RankItem(this.name, this.imageUrl);
}
