import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/user_profile.dart'; // Added
import 'package:military_edu_app/services/auth_service.dart'; // Added
import 'package:military_edu_app/services/database_service.dart'; // Added
import 'package:military_edu_app/screens/squad/find_squad_screen.dart';
import 'package:military_edu_app/screens/squad/find_soldier_screen.dart';
import 'package:military_edu_app/screens/squad/tournament_admin_screen.dart';
import 'package:military_edu_app/screens/squad/tournament_list_screen.dart'; // Added

class SquadMenuScreen extends StatelessWidget {
  const SquadMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("OPERATIONS CENTER",
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 2.0)),
        centerTitle: true,
      ),
      body: StreamBuilder<UserProfile>(
        stream: user != null ? DatabaseService().getProfile(user.uid) : Stream.empty(),
        builder: (context, snapshot) {
          final profile = snapshot.data;
          final isAdmin = profile?.isAdmin ?? false;

          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                const SizedBox(height: 20),
                _buildMenuCard(
                  context,
                  title: "FIND A SQUAD",
                  subtitle: "Search for active units and request deployment.",
                  icon: Icons.person_search,
                  color: Colors.blueAccent,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FindSquadScreen()));
                  },
                ),
                const SizedBox(height: 20),
                _buildMenuCard(
                  context,
                  title: "FIND SOLDIER",
                  subtitle: "Locate other commanders and view their dossiers.",
                  icon: Icons.badge,
                  color: Colors.greenAccent,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FindSoldierScreen()));
                  },
                ),
                const SizedBox(height: 20),

                _buildMenuCard(
                  context,
                  title: "TOURNAMENT REGISTRATION",
                  subtitle: "Sign up your squad for the next global conflict.",
                  icon: Icons.emoji_events,
                  color: Colors.orangeAccent,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const TournamentListScreen()));
                  },
                ),
                
                // ADMIN PANEL
                if (isAdmin) ...[
                  const SizedBox(height: 20),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 20),
                  _buildMenuCard(
                    context,
                    title: "TOURNAMENT ADMIN",
                    subtitle: "Manage brackets and start tournaments.",
                    icon: Icons.admin_panel_settings,
                    color: Colors.redAccent,
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const TournamentAdminScreen()));
                    },
                  ),
                ],
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context,
      {required String title,
      required String subtitle,
      required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(subtitle,
                      style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
          ],
        ),
      ),
    );
  }
}
