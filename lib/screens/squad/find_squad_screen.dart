import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/models/squad.dart';
import 'package:military_edu_app/models/user_profile.dart';

class FindSquadScreen extends StatefulWidget {
  const FindSquadScreen({super.key});

  @override
  State<FindSquadScreen> createState() => _FindSquadScreenState();
}

class _FindSquadScreenState extends State<FindSquadScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  final DatabaseService _dbService = DatabaseService();

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;
    // We need the full profile to check if user is already in a squad (if we store squadId in profile, 
    // but typically we check squad members). For now, we'll assume we can search and request.
    
    return StreamBuilder<UserProfile>(
      stream: DatabaseService().getProfile(user?.uid ?? ''),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data;

        return Scaffold(
          backgroundColor: AppColors.backgroundDark,
          appBar: AppBar(
             backgroundColor: AppColors.backgroundDark,
             title: TextField(
               controller: _searchController,
               autofocus: true,
               style: GoogleFonts.outfit(color: Colors.white),
               decoration: InputDecoration(
                 hintText: "Search Squad Name...",
                 hintStyle: GoogleFonts.outfit(color: Colors.white54),
                 border: InputBorder.none,
                 prefixIcon: const Icon(Icons.search, color: Colors.white54),
               ),
               onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
             ),
          ),
          body: StreamBuilder<List<Squad>>(
            stream: _dbService.searchSquads(_searchQuery),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                 return Center(
                   child: Text("No squads found.", style: GoogleFonts.outfit(color: Colors.white54)),
                 );
              }

              final squads = snapshot.data!;
              
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: squads.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return _SquadListItem(
                    squad: squads[index], 
                    currentUser: profile, 
                    dbService: _dbService
                  );
                },
              );
            },
          ),
        );
      }
    );
  }
}

class _SquadListItem extends StatelessWidget {
  final Squad squad;
  final UserProfile? currentUser;
  final DatabaseService dbService;

  const _SquadListItem({
    required this.squad, 
    required this.currentUser,
    required this.dbService,
  });

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) return const SizedBox.shrink();

    final bool isMember = squad.memberIds.contains(currentUser!.uid);
    final bool isFull = squad.isFull;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          // Squad Icon / Avatar Placeholder
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(child: Icon(Icons.shield, color: AppColors.primary)),
          ),
          const SizedBox(width: 16),
          
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  squad.name, 
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)
                ),
                Text(
                  "${squad.memberIds.length}/10 Active Members",
                  style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),

          // Action Button
           if (isMember)
             Container(
               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
               decoration: BoxDecoration(
                 color: Colors.green.withOpacity(0.2),
                 borderRadius: BorderRadius.circular(20),
                 border: Border.all(color: Colors.green.withOpacity(0.5)),
               ),
               child: Text("MEMBER", style: GoogleFonts.outfit(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
             )
           else if (isFull)
              Container(
               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
               decoration: BoxDecoration(
                 color: Colors.red.withOpacity(0.2),
                 borderRadius: BorderRadius.circular(20),
                 border: Border.all(color: Colors.red.withOpacity(0.5)),
               ),
               child: Text("FULL", style: GoogleFonts.outfit(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
             )
           else
             StreamBuilder<bool>(
               stream: dbService.hasPendingRequest(squad.id, currentUser!.uid),
               builder: (context, snapshot) {
                 final isPending = snapshot.data ?? false;
                 
                 return ElevatedButton(
                   onPressed: () async {
                     if (isPending) {
                       await dbService.cancelJoinRequest(squad.id, currentUser!.uid);
                     } else {
                       // Check if user is already in a different squad
                       if (currentUser!.squadId != null && currentUser!.squadId != squad.id) {
                         // Show Switch Squad Dialog
                         final confirm = await showDialog<bool>(
                           context: context,
                           builder: (context) => AlertDialog(
                             backgroundColor: AppColors.cardDark,
                             title: Text("Switch Squad?", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                             content: Text(
                               "You are already in a squad. To request to join ${squad.name}, you must leave your current squad first.",
                               style: GoogleFonts.outfit(color: Colors.white70),
                             ),
                             actions: [
                               TextButton(
                                 onPressed: () => Navigator.pop(context, false), // Stay
                                 child: Text("Stay", style: GoogleFonts.outfit(color: Colors.white54)),
                               ),
                               TextButton(
                                 onPressed: () => Navigator.pop(context, true), // Leave & Request
                                 child: Text("Leave & Request", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold)),
                               ),
                             ],
                           ),
                         );

                         if (confirm == true) {
                           // User chose to leave and request
                           await dbService.leaveSquad(currentUser!.squadId!, currentUser!.uid);
                           await dbService.requestJoinSquad(squad.id, currentUser!);
                           if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Left previous squad and sent new request!")),
                              );
                           }
                         }
                       } else {
                         // Normal Request
                         await dbService.requestJoinSquad(squad.id, currentUser!);
                         if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Request sent to squad commander!")),
                            );
                         }
                       }
                     }
                   },
                   style: ElevatedButton.styleFrom(
                     backgroundColor: isPending ? Colors.grey.withOpacity(0.2) : AppColors.primary,
                     foregroundColor: isPending ? Colors.white70 : Colors.white,
                     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                     elevation: 0,
                   ),
                   child: Text(
                     isPending ? "CANCEL" : "JOIN",
                     style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
                   ),
                 );
               },
             ),
        ],
      ),
    );
  }
}
