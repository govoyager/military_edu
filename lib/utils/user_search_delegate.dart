import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';

class UserSearchDelegate extends SearchDelegate<UserProfile?> {
  @override
  ThemeData appBarTheme(BuildContext context) {
    return ThemeData(
      scaffoldBackgroundColor: AppColors.backgroundDark,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cardDark,
        elevation: 0,
        titleTextStyle: GoogleFonts.outfit(color: Colors.white, fontSize: 18),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.outfit(color: Colors.white38),
        border: InputBorder.none,
      ),
      textTheme: TextTheme(
        labelLarge: GoogleFonts.outfit(color: Colors.white, fontSize: 16),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_search, size: 48, color: Colors.white30),
            SizedBox(height: 16),
            Text("Search by username", style: GoogleFonts.outfit(color: Colors.white54)),
          ],
        ),
      );
    }
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    return FutureBuilder<List<UserProfile>>(
      future: DatabaseService().searchUsers(query),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        
        final users = snapshot.data!;
        
        if (users.isEmpty) {
          return Center(
            child: Text("No commanders found", style: GoogleFonts.outfit(color: Colors.white38)),
          );
        }

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: CachedNetworkImageProvider(user.photoUrl),
                radius: 18,
              ),
              title: Text(user.surname, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: Text(user.currentRank.title, style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
              onTap: () {
                close(context, user);
              },
            );
          },
        );
      },
    );
  }
}
