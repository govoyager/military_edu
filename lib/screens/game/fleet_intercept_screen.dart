import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:military_edu_app/utils/constants.dart';

class FleetInterceptScreen extends StatefulWidget {
  const FleetInterceptScreen({super.key});

  @override
  State<FleetInterceptScreen> createState() => _FleetInterceptScreenState();
}

class _FleetInterceptScreenState extends State<FleetInterceptScreen> {
  int _score = 0;
  int _fleetHealth = 100;
  bool _isPlaying = false;
  Timer? _gameTimer;
  final List<Missile> _missiles = [];
  final Random _random = Random();
  late Size _screenSize;

  void _startGame() {
    setState(() {
      _score = 0;
      _fleetHealth = 100;
      _isPlaying = true;
      _missiles.clear();
    });

    _gameTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted || _fleetHealth <= 0) {
        timer.cancel();
        _stopGame();
        return;
      }

      setState(() {
        // Spawn missiles
        if (_random.nextDouble() > 0.95) {
          _missiles.add(Missile(
            id: DateTime.now().millisecondsSinceEpoch,
            x: _random.nextDouble() * (_screenSize.width - 40) + 20,
            y: 0,
            speed: 2 + _random.nextDouble() * 3,
          ));
        }

        // Update missiles
        for (var i = _missiles.length - 1; i >= 0; i--) {
          _missiles[i].y += _missiles[i].speed;
          
          if (_missiles[i].y > _screenSize.height - 150) {
            _fleetHealth -= 10;
            _missiles.removeAt(i);
          }
        }
      });
    });
  }

  void _intercept(int id) {
    setState(() {
      _score += 15;
      _missiles.removeWhere((m) => m.id == id);
    });
  }

  void _stopGame() {
    setState(() => _isPlaying = false);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("FLEET COMPROMISED", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Text("Defense Score: $_score", style: const TextStyle(color: Colors.white70, fontSize: 24)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CLOSE")),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _startGame(); },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text("RE-ESTABLISH PERIMETER"),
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
          // Fleet Area
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.blue.shade900.withOpacity(0.5), Colors.blue.shade900],
                ),
              ),
              child: const Center(
                child: Icon(Icons.directions_boat, color: Colors.white24, size: 80),
              ),
            ),
          ),

          // HUD
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
                      _buildHUDItem("FLEET INTEGRITY", "$_fleetHealth%", color: _fleetHealth < 40 ? Colors.red : Colors.green),
                      _buildHUDItem("SCORE", "$_score", color: Colors.orange),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Health Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: _fleetHealth / 100,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(_fleetHealth < 40 ? Colors.red : Colors.green),
                      minHeight: 4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Missiles
          if (_isPlaying)
            ..._missiles.map((m) => Positioned(
              left: m.x - 15,
              top: m.y,
              child: GestureDetector(
                onTapDown: (_) => _intercept(m.id),
                child: Column(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.red),
                      ),
                      child: const Center(child: Icon(Icons.close, color: Colors.red, size: 20)),
                    ),
                    Container(width: 2, height: 40, color: Colors.orange.withOpacity(0.3)),
                  ],
                ),
              ),
            )),

          // Start UI
          if (!_isPlaying)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shield, color: Colors.blue, size: 80),
                  const SizedBox(height: 20),
                  const Text("FLEET INTERCEPT", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                  const Text("TAB INCOMING MISSILES TO DEFEND FLEET", style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _startGame,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15)),
                    child: const Text("ENGAGE DEFENSE"),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHUDItem(String label, String value, {required Color color}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white30, fontSize: 8, fontWeight: FontWeight.bold)),
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class Missile {
  final int id;
  double x;
  double y;
  final double speed;
  Missile({required this.id, required this.x, required this.y, required this.speed});
}
