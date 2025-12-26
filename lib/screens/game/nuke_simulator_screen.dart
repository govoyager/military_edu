import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:military_edu_app/utils/constants.dart';

class NukeSimulatorScreen extends StatefulWidget {
  const NukeSimulatorScreen({super.key});

  @override
  State<NukeSimulatorScreen> createState() => _NukeSimulatorScreenState();
}

class _NukeSimulatorScreenState extends State<NukeSimulatorScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  
  // Simulation State
  String _selectedWarhead = "Tsar Bomba (50MT)";
  String _selectedCity = "New York City";
  bool _isDetonated = false;

  final Map<String, double> _warheads = {
    "Hiroshima (15kt)": 1.0,
    "B-61 (340kt)": 3.4,
    "W-87 (475kt)": 4.5,
    "Trident II (475kt)": 4.5,
    "Minuteman III (350kt)": 3.5,
    "Tsar Bomba (50MT)": 50.0,
  };

  final List<String> _cities = [
    "New York City",
    "London",
    "New Delhi",
    "Beijing",
    "Moscow",
    "Tokyo",
    "Paris",
    "Washington D.C."
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _detonate() {
    setState(() {
      _isDetonated = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("NUKE SIMULATOR", style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 1. Simulation Display
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // City Map Placeholder
                    Opacity(
                      opacity: 0.2,
                      child: Icon(Icons.map, size: 200, color: Colors.blue.shade200),
                    ),
                    
                    if (_isDetonated) 
                      CustomPaint(
                        size: const Size(double.infinity, double.infinity),
                        painter: BlastRadiusPainter(
                          ktValue: _warheads[_selectedWarhead]!,
                          pulseValue: _pulseController.value,
                        ),
                      )
                    else
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.gps_fixed, color: Colors.red.withOpacity(0.5), size: 40),
                          const SizedBox(height: 12),
                          const Text("TARGET ACQUIRED", style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    
                    // Stats overlay
                    Positioned(
                      top: 20,
                      left: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMiniStat("Target", _selectedCity),
                          const SizedBox(height: 8),
                          _buildMiniStat("Yield", _selectedWarhead),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Controls
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(30),
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
                borderRadius: BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropDown("WARHEAD", _selectedWarhead, _warheads.keys.toList(), (v) {
                          setState(() {
                            _selectedWarhead = v!;
                            _isDetonated = false;
                          });
                        }),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _buildDropDown("LOCATION", _selectedCity, _cities, (v) {
                          setState(() {
                            _selectedCity = v!;
                            _isDetonated = false;
                          });
                        }),
                      ),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _detonate,
                    child: Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: _isDetonated 
                          ? LinearGradient(colors: [Colors.grey.shade800, Colors.grey.shade900])
                          : const LinearGradient(colors: [Colors.red, Colors.orange]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          if (!_isDetonated) BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))
                        ]
                      ),
                      child: Center(
                        child: Text(
                          _isDetonated ? "RESET SIMULATION" : "AUTHORIZE DETONATION", 
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                        ),
                      ),
                    ),
                  ),
                  if (_isDetonated)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: TextButton(
                        onPressed: () => setState(() => _isDetonated = false),
                        child: const Text("CANCEL MISSION", style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(color: Colors.white30, fontSize: 8, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildDropDown(String label, String current, List<String> items, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: DropdownButton<String>(
            value: current,
            dropdownColor: const Color(0xFF1E293B),
            isExpanded: true,
            underline: const SizedBox(),
            items: items.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 13)),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class BlastRadiusPainter extends CustomPainter {
  final double ktValue;
  final double pulseValue;

  BlastRadiusPainter({required this.ktValue, required this.pulseValue});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    
    // Scale factor for visualization
    final double scale = math.sqrt(ktValue) * 5;

    // 1. Vaporization Zone (Fireball)
    _drawZone(canvas, center, scale * 1.5, Colors.orange.withOpacity(0.8), "FIREBALL");
    
    // 2. Radiation Zone (Lethality)
    _drawZone(canvas, center, scale * 3.5, Colors.green.withOpacity(0.4), "RADIATION");

    // 3. Blast Zone (Heavy Damage)
    _drawZone(canvas, center, scale * 6.0, Colors.grey.withOpacity(0.3), "BLAST");

    // 4. Thermal Zone (3rd Degree Burns)
    _drawZone(canvas, center, scale * 8.0, Colors.red.withOpacity(0.1), "THERMAL");

    // Pulse effect center
    final pulsePaint = Paint()
      ..color = Colors.white.withOpacity(1.0 - pulseValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, 5 + (pulseValue * 20), pulsePaint);
  }

  void _drawZone(Canvas canvas, Offset center, double radius, Color color, String label) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    
    final borderPaint = Paint()
      ..color = color.withOpacity(1.0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
