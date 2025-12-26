import 'package:flutter/material.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/screens/game/nuke_simulator_screen.dart';
import 'package:military_edu_app/screens/game/war_room_quiz_screen.dart';
import 'package:military_edu_app/screens/game/quick_fire_range_screen.dart';
import 'package:military_edu_app/screens/game/rank_matcher_screen.dart';
import 'package:military_edu_app/screens/game/carrier_landing_screen.dart';
import 'package:military_edu_app/screens/game/fleet_intercept_screen.dart';

class GameHubScreen extends StatelessWidget {
  const GameHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final games = [
      {
        'title': 'WAR ROOM QUIZ',
        'subtitle': 'Test your tactical intelligence.',
        'icon': Icons.psychology,
        'color': const Color(0xFF4F46E5),
        'tag': 'INTEL',
      },
      {
        'title': 'NUKE SIMULATOR',
        'subtitle': 'Visualize strategic devastation.',
        'icon': Icons.dangerous,
        'color': const Color(0xFFEF4444),
        'tag': 'ALPHA',
      },
      {
        'title': 'TARGET RANGE',
        'subtitle': 'Reflex-based shooting range.',
        'icon': Icons.gps_fixed,
        'color': const Color(0xFF10B981),
        'tag': 'SKILL',
      },
      {
        'title': 'CARRIER LANDING',
        'subtitle': 'High-stakes naval aviation.',
        'icon': Icons.flight_land,
        'color': const Color(0xFF3B82F6),
        'tag': 'PILOT',
      },
      {
        'title': 'RANK MATCHER',
        'subtitle': 'Master the chain of command.',
        'icon': Icons.military_tech,
        'color': const Color(0xFFF59E0B),
        'tag': 'RANK',
      },
      {
        'title': 'FLEET INTERCEPT',
        'subtitle': 'Defend against missile volleys.',
        'icon': Icons.shield,
        'color': const Color(0xFF8B5CF6),
        'tag': 'STRATEGY',
      },
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.mainGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("SIMULATION HUB", 
                          style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                        Text("MISSION CONTROL", 
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F172A), // Darker Navy for Hub
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
                  ),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.85,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: games.length,
                    itemBuilder: (context, index) {
                      final game = games[index];
                      return _buildGameCard(context, game);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameCard(BuildContext context, Map<String, dynamic> game) {
    return GestureDetector(
      onTap: () {
        if (game['title'] == 'NUKE SIMULATOR') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NukeSimulatorScreen()),
          );
        } else if (game['title'] == 'WAR ROOM QUIZ') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const WarRoomQuizScreen()),
          );
        } else if (game['title'] == 'RANK MATCHER') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RankMatcherScreen()),
          );
        } else if (game['title'] == 'CARRIER LANDING') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CarrierLandingScreen()),
          );
        } else if (game['title'] == 'TARGET RANGE') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const QuickFireRangeScreen()),
          );
        } else if (game['title'] == 'FLEET INTERCEPT') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FleetInterceptScreen()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Initializing ${game['title']}...'))
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: (game['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: (game['color'] as Color).withOpacity(0.3)),
                  ),
                  child: Text(game['tag'], style: TextStyle(color: game['color'], fontSize: 10, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 16),
                Icon(game['icon'] as IconData, color: Colors.white, size: 32),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(game['title'], 
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(game['subtitle'], 
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
