import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/screens/details/weapon_details_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;
    final dbService = DatabaseService();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.mainGradient,
        ),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    Text("FAVORITES", style: AppTextStyles.header),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                ),
                child: user == null
                    ? Center(child: Text("Please login to see favorites", style: GoogleFonts.outfit(color: Colors.white70)))
                    : StreamBuilder<List<Weapon>>(
                        stream: dbService.getFavoriteWeapons(user.uid),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError) {
                            return Center(child: Text("Error: ${snapshot.error}"));
                          }
                          final favorites = snapshot.data ?? [];

                          if (favorites.isEmpty) {
                            return Center(
                                child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.favorite_border,
                                    size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 16),
                                Text("No Favorites Yet",
                                    style: AppTextStyles.subHeader
                                        .copyWith(color: AppColors.textGrey)),
                                const SizedBox(height: 8),
                                Text("Items you heart will appear here",
                                    style: AppTextStyles.body
                                        .copyWith(color: AppColors.textGrey)),
                              ],
                            ));
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: favorites.length,
                            itemBuilder: (context, index) {
                              final weapon = favorites[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                      decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: Colors.white.withOpacity(0.1)),
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(16),
                                          onTap: () {
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        WeaponDetailsScreen(
                                                            weapon: weapon)));
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Row(
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: CachedNetworkImage(
                                                    imageUrl: weapon.imageUrl,
                                                    width: 80,
                                                    height: 80,
                                                    fit: BoxFit.cover,
                                                    placeholder: (c, u) => Container(color: Colors.white10),
                                                    errorWidget: (c, u, e) =>
                                                        Container(
                                                            width: 80,
                                                            height: 80,
                                                            color: Colors.white10,
                                                            child: const Icon(
                                                                Icons
                                                                    .image_not_supported,
                                                                color: Colors.white24)),
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Text(weapon.name,
                                                          style: GoogleFonts.outfit(
                                                              color: Colors.white,
                                                              fontWeight: FontWeight.bold,
                                                              fontSize: 16)),
                                                      const SizedBox(height: 4),
                                                      Text("${weapon.country} • ${weapon.role}".toUpperCase(),
                                                          style: GoogleFonts.outfit(
                                                              fontSize: 11,
                                                              fontWeight: FontWeight.bold,
                                                              color: AppColors.primary)),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.favorite,
                                                      color: Colors.redAccent),
                                                  onPressed: () {
                                                    dbService.removeFavorite(
                                                        user.uid, weapon.id);
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
