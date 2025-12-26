import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/screens/forum/commander_profile_sheet.dart';

class FindSoldierScreen extends StatefulWidget {
  const FindSoldierScreen({super.key});

  @override
  State<FindSoldierScreen> createState() => _FindSoldierScreenState();
}

class _FindSoldierScreenState extends State<FindSoldierScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  final DatabaseService _dbService = DatabaseService();

  @override
  Widget build(BuildContext context) {
    final currentUser = Provider.of<AuthService>(context).currentUser;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: GoogleFonts.outfit(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Search Soldiers...",
            hintStyle: GoogleFonts.outfit(color: Colors.white54),
            border: InputBorder.none,
            prefixIcon: const Icon(Icons.search, color: Colors.white54),
          ),
          onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
        ),
      ),
      body: StreamBuilder<List<UserProfile>>(
        stream: _dbService.getAllUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (snapshot.hasError) {
             return Center(child: Text("Error loading intel.", style: GoogleFonts.outfit(color: Colors.red)));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text("No soldiers found in database.", style: GoogleFonts.outfit(color: Colors.white54)),
            );
          }

          // Filter Users
          final allUsers = snapshot.data!;
          final filteredUsers = allUsers.where((user) {
            if (user.uid == currentUser?.uid) return false; // Exclude self
            if (_searchQuery.isNotEmpty) {
               final name = user.surname.toLowerCase();
               return name.contains(_searchQuery);
            }
            return true;
          }).toList();

          if (filteredUsers.isEmpty) {
             return Center(
               child: Text("No matching soldiers found.", style: GoogleFonts.outfit(color: Colors.white54)),
             );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filteredUsers.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final user = filteredUsers[index];
              return _SoldierListItem(user: user);
            },
          );
        },
      ),
    );
  }
}

class _SoldierListItem extends StatelessWidget {
  final UserProfile user;

  const _SoldierListItem({required this.user});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (context) => CommanderProfileSheet(
            userId: user.uid,
            userName: user.surname,
            userAvatar: user.photoUrl,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.white10,
              backgroundImage: CachedNetworkImageProvider(user.photoUrl),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.surname, 
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)
                  ),
                  Text(
                    user.currentRank.title,
                    style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white24),
          ],
        ),
      ),
    );
  }
}
