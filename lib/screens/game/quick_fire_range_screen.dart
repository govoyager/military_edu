import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:military_edu_app/utils/constants.dart';

class QuickFireRangeScreen extends StatefulWidget {
  const QuickFireRangeScreen({super.key});

  @override
  State<QuickFireRangeScreen> createState() => _QuickFireRangeScreenState();
}

class _QuickFireRangeScreenState extends State<QuickFireRangeScreen> {
  int _score = 0;
  int _timeLeft = 30;
  bool _isPlaying = false;
  Timer? _gameTimer;
  final List<Target> _targets = [];
  final Random _random = Random();
  late Size _screenSize;

  void _startGame() {
    setState(() {
      _score = 0;
      _timeLeft = 30;
      _isPlaying = true;
      _targets.clear();
    });
    
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft--;
          if (_random.nextDouble() > 0.3) {
            _spawnTarget();
          }
        });
      } else {
        _stopGame();
      }
    });

    // Sub-second timer for spawning targets faster
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!_isPlaying) {
        timer.cancel();
        return;
      }
      if (_random.nextDouble() > 0.6) {
        setState(() => _spawnTarget());
      }
    });
  }

  void _spawnTarget() {
    final id = DateTime.now().millisecondsSinceEpoch;
    final x = _random.nextDouble() * (_screenSize.width - 100) + 50;
    final y = _random.nextDouble() * (_screenSize.height - 300) + 100;
    
    setState(() {
      _targets.add(Target(id: id, x: x, y: y));
    });

    // Target disappears after 1.5 seconds if not tapped
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _targets.removeWhere((t) => t.id == id);
        });
      }
    });
  }

  void _onTargetTapped(int id) {
    setState(() {
      _score += 10;
      _targets.removeWhere((t) => t.id == id);
    });
  }

  void _stopGame() {
    _gameTimer?.cancel();
    setState(() => _isPlaying = false);
    _showScoreDialog();
  }

  void _showScoreDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("CEASE FIRE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text("Range Score: $_score", style: const TextStyle(color: Colors.white70, fontSize: 24, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CLOSE")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _startGame();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text("REPEAT COURSE"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // Background UI
          Positioned.fill(
              child: Opacity(
                opacity: 0.1,
                child: Icon(Icons.gps_fixed, size: 400, color: Colors.white.withOpacity(0.05)),
              )
          ),

          // HUD
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Column(
                        children: [
                          const Text("TIME", style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold)),
                          Text("$_timeLeft", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Column(
                        children: [
                          const Text("SCORE", style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold)),
                          Text("$_score", style: const TextStyle(color: Colors.orange, fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Targets Area
          if (_isPlaying)
            ..._targets.map((target) => Positioned(
              left: target.x - 40,
              top: target.y - 40,
              child: GestureDetector(
                onTapDown: (_) => _onTargetTapped(target.id),
                child: TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 200),
                  builder: (context, double val, child) {
                    return Transform.scale(
                      scale: val,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red.withOpacity(0.2),
                          border: Border.all(color: Colors.red, width: 2),
                        ),
                        child: Center(
                          child: Icon(Icons.gps_fixed, color: Colors.red.shade900, size: 40),
                        ),
                      ),
                    );
                  },
                ),
              ),
            )),

          // Start / End UI
          if (!_isPlaying)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("WEAPONS LIVE", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2)),
                  const SizedBox(height: 8),
                  const Text("TAPPING REFLEX DRILL", style: TextStyle(color: Colors.white30, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _startGame,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text("START COURSE", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class Target {
  final int id;
  final double x;
  final double y;
  Target({required this.id, required this.x, required this.y});
}
