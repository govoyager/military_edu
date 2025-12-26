import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:military_edu_app/utils/constants.dart';

class CarrierLandingScreen extends StatefulWidget {
  const CarrierLandingScreen({super.key});

  @override
  State<CarrierLandingScreen> createState() => _CarrierLandingScreenState();
}

class _CarrierLandingScreenState extends State<CarrierLandingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _jetX = 0;
  double _jetY = 0;
  double _velocity = 0;
  double _altitude = 1000;
  bool _isGameOver = false;
  String _message = "STABILIZE APPROACH";
  Color _messageColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
    _startGame();
  }

  void _startGame() {
    setState(() {
      _jetX = 0;
      _jetY = 0;
      _velocity = 200;
      _altitude = 1000;
      _isGameOver = false;
      _message = "STABILIZE APPROACH";
      _messageColor = Colors.white;
    });

    Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted || _isGameOver) {
        timer.cancel();
        return;
      }

      setState(() {
        _altitude -= 2.5; 
        _velocity += (_jetY * 0.5); // Tilt affects speed
        
        // Boundaries and Gravity
        _jetX = _jetX.clamp(-1.0, 1.0);
        _jetY = _jetY.clamp(-1.0, 1.0);

        if (_altitude <= 0) {
          _isGameOver = true;
          _checkLanding();
        }
      });
    });
  }

  void _checkLanding() {
    bool onDeck = _jetX.abs() < 0.2;
    bool safeSpeed = _velocity < 250;
    
    if (onDeck && safeSpeed) {
      _message = "MISSION SUCCESS - TRAP 3";
      _messageColor = Colors.green;
    } else if (!onDeck) {
      _message = "BOLTER - MISSED DECK";
      _messageColor = Colors.orange;
    } else {
      _message = "CRASH - TOO FAST";
      _messageColor = Colors.red;
    }
    
    _showResultDialog();
  }

  void _showResultDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Text(_message, style: TextStyle(color: _messageColor, fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Final Altitude: 0ft", style: const TextStyle(color: Colors.white70)),
            Text("Landing Speed: ${_velocity.toInt()} knots", style: const TextStyle(color: Colors.white70)),
            Text("Alignment Error: ${(_jetX * 10).abs().toStringAsFixed(1)}ft", style: const TextStyle(color: Colors.white70)),
          ],
        ),
        actions: [
          TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text("EXIT")),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _startGame(); },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text("RETRY APPROACH"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // Horizon & Sea
          Column(
            children: [
              Expanded(flex: 3, child: Container(color: Colors.blue.shade900.withOpacity(0.3))),
              Expanded(flex: 2, child: Container(color: Colors.blue.shade900)),
            ],
          ),

          // Carrier Deck (Perspective)
          Align(
            alignment: Alignment.bottomCenter,
            child: CustomPaint(
              size: const Size(200, 400),
              painter: CarrierPainter(),
            ),
          ),

          // HUD
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildHUDItem("SPD", "${_velocity.toInt()} KT"),
                      _buildHUDItem("ALT", "${_altitude.toInt()} FT"),
                      _buildHUDItem("V/S", "-1200"),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(_message, style: TextStyle(color: _messageColor, fontWeight: FontWeight.bold, letterSpacing: 2)),
                ],
              ),
            ),
          ),

          // ILS (Instrument Landing System)
          Center(
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green.withOpacity(0.3)),
                shape: BoxShape.circle,
              ),
              child: Stack(
                children: [
                  // Horizontal bar (Altitude/Slope)
                  Align(
                    alignment: Alignment(0, _jetY),
                    child: Container(width: 150, height: 1, color: Colors.green),
                  ),
                  // Vertical bar (Alignment)
                  Align(
                    alignment: Alignment(_jetX, 0),
                    child: Container(width: 1, height: 150, color: Colors.green),
                  ),
                ],
              ),
            ),
          ),

          // Controls (Touch areas)
          GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _jetX += details.delta.dx / 100;
                _jetY += details.delta.dy / 100;
              });
            },
            child: Container(color: Colors.transparent),
          ),
          
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Text("SWIPE TO ADJUST NOSE & ALIGNMENT", 
                style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHUDItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Colors.green, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      ],
    );
  }
}

class CarrierPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade800
      ..style = PaintingStyle.fill;
    
    final path = Path()
      ..moveTo(size.width * 0.4, 0)
      ..lineTo(size.width * 0.6, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    
    canvas.drawPath(path, paint);

    // Landing wires
    final wirePaint = Paint()..color = Colors.white24..strokeWidth = 2;
    for (int i = 1; i <= 4; i++) {
       canvas.drawLine(
         Offset(size.width * 0.1, size.height * (0.1 + i * 0.1)),
         Offset(size.width * 0.9, size.height * (0.1 + i * 0.1)),
         wirePaint
       );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
