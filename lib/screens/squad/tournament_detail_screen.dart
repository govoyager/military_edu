import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/tournament.dart';
import 'package:military_edu_app/models/squad.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/services/database_service.dart';

class TournamentDetailScreen extends StatelessWidget {
  final Tournament tournament;

  const TournamentDetailScreen({super.key, required this.tournament});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(tournament.name.toUpperCase(), style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatCard(),
            const SizedBox(height: 24),
            Text("REGISTERED SQUADS (${tournament.participantIds.length}/${tournament.maxTeams})", 
              style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            
            tournament.type == 'solo' 
            ? _buildSoloParticipantsList() 
            : _buildSquadParticipantsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSoloParticipantsList() {
    return FutureBuilder<List<UserProfile>>(
      future: DatabaseService().getTournamentSoloParticipants(tournament.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text("No Pilots Registered Yet.", style: GoogleFonts.outfit(color: Colors.white30))),
          );
        }
        
        final pilots = snapshot.data!;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: pilots.length,
          itemBuilder: (context, index) {
            final pilot = pilots[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                   Container(
                     width: 40, height: 40,
                     decoration: BoxDecoration(color: Colors.orangeAccent.withOpacity(0.2), shape: BoxShape.circle),
                     child: Center(child: Text("${index + 1}", style: GoogleFonts.outfit(color: Colors.orangeAccent, fontWeight: FontWeight.bold))),
                   ),
                   const SizedBox(width: 16),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(pilot.surname, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                         const SizedBox(height: 4),
                         Text("Rank: ${MilitaryRank.ranks[pilot.rankIndex].title}", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
                       ],
                     ),
                   ),
                   Icon(Icons.person_outline, color: Colors.white24),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSquadParticipantsList() {
    return FutureBuilder<List<Squad>>(
      future: DatabaseService().getTournamentParticipants(tournament.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text("No Squads Registered Yet.", style: GoogleFonts.outfit(color: Colors.white30))),
          );
        }
        
        final squads = snapshot.data!;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: squads.length,
          itemBuilder: (context, index) {
            final squad = squads[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                   Container(
                     width: 40, height: 40,
                     decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.2), shape: BoxShape.circle),
                     child: Center(child: Text("${index + 1}", style: GoogleFonts.outfit(color: Colors.blueAccent, fontWeight: FontWeight.bold))),
                   ),
                   const SizedBox(width: 16),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(squad.name, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                         const SizedBox(height: 4),
                         Text("${squad.members.length} Members", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
                       ],
                     ),
                   ),
                   Icon(Icons.shield_outlined, color: Colors.white24),
                ],
              ),
            );
          },
        );
      },
    );
  }


  Widget _buildStatCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primary.withOpacity(0.8), AppColors.primary.withOpacity(0.4)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem("Max Teams", "${tournament.maxTeams}"),
          _buildStatItem("Prize Pool", "${(tournament.prizes['1st'] ?? 0) + (tournament.prizes['2nd'] ?? 0) + (tournament.prizes['3rd'] ?? 0)}"),
          _buildStatItem("Status", tournament.status.toUpperCase()),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
