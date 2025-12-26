import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/services/recommendation_service.dart';

class WeaponDetailsScreen extends StatelessWidget {
  final Weapon weapon;

  const WeaponDetailsScreen({super.key, required this.weapon});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    final dbService = DatabaseService();

    // AI interest tracking: Log view for this category
    RecommendationService().trackView(weapon.type);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: CustomScrollView(
        slivers: [
          // 1. Immersive Image Header
          SliverAppBar(
            expandedHeight: 400, // Taller image area
            pinned: true,
            backgroundColor: AppColors.backgroundDark,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black.withOpacity(0.4),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              if (user != null)
                StreamBuilder<bool>(
                  stream: dbService.isFavorite(user.uid, weapon.id),
                  builder: (context, snapshot) {
                    final isFav = snapshot.data ?? false;
                    return Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.black.withOpacity(0.4),
                        child: IconButton(
                          icon: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav ? Colors.redAccent : Colors.white),
                          onPressed: () {
                            if (isFav) {
                              dbService.removeFavorite(user.uid, weapon.id);
                            } else {
                              dbService.addFavorite(user.uid, weapon);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: weapon.id, // Add Hero animation
                    child: CachedNetworkImage(
                      imageUrl: weapon.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(color: AppColors.backgroundDark),
                      errorWidget: (context, url, error) => Container(
                          color: AppColors.backgroundDark,
                          child: const Icon(Icons.broken_image, color: Colors.white24)),
                    ),
                  ),
                  // Gradient Overlay for Text Readability
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black87, // Darker bottom
                          Colors.black,
                        ],
                        stops: [0.0, 0.6, 0.9, 1.0],
                      ),
                    ),
                  ),
                  // Title on Image
                  Positioned(
                    bottom: 30,
                    left: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Row(
                           children: [
                             _buildTag(weapon.country, Colors.white.withOpacity(0.2), Colors.white),
                             const SizedBox(width: 8),
                             _buildTag(weapon.role, AppColors.primary.withOpacity(0.2), AppColors.primary),
                           ],
                         ),
                         const SizedBox(height: 12),
                        Text(
                          weapon.name.toUpperCase(),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.0,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Content Body
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                 color: Colors.black, // Seamless transition from gradient
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    
                    // --- Quick Stats Row ---
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white.withOpacity(0.1)),
                        ),
                      ),
                      child: _buildQuickStatsRow(weapon),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // --- Description --- 
                     Text("OPERATIONAL BRIEFING",
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: AppColors.textGrey)),
                    const SizedBox(height: 12),
                    Text(
                      weapon.description,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 16,
                        height: 1.6,
                      ),
                    ),

                    if (weapon.ammo != null) ...[
                      const SizedBox(height: 30),
                      Text("ARMAMENT",
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: AppColors.textGrey)),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                           color: const Color(0xFF1A1A1A),
                           borderRadius: BorderRadius.circular(16),
                           border: Border.all(color: Colors.white.withOpacity(0.1)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.emergency, color: Colors.redAccent, size: 20),
                             const SizedBox(width: 12),
                             Expanded(
                               child: Text(
                                 weapon.ammo!,
                                 style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, height: 1.4),
                               ),
                             )
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 30),
                    
                    // --- Specs Grid ---
                    Text("TECHNICAL SPECS",
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: AppColors.textGrey)),
                    const SizedBox(height: 16),
                    _buildSpecsUnorderedGrid(weapon.specs),

                    const SizedBox(height: 40),
                    
                    // --- Similar Machines ---
                    Text("RELATED INTEL",
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: AppColors.primary)),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 240, // Increased height
                      child: FutureBuilder<List<Weapon>>(
                        future: RecommendationService().getSimilarMachines(weapon),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                          final similarMachines = snapshot.data!;
                          
                          return ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: similarMachines.length,
                            separatorBuilder: (context, index) => const SizedBox(width: 16),
                            itemBuilder: (context, index) {
                              final similar = similarMachines[index];
                              return GestureDetector(
                                onTap: () => Navigator.pushReplacement(
                                  context, 
                                  MaterialPageRoute(builder: (_) => WeaponDetailsScreen(weapon: similar))
                                ),
                                child: Container(
                                  width: 160,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A1A1A),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                        child: CachedNetworkImage(
                                          imageUrl: similar.imageUrl,
                                          height: 120,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(similar.name,
                                              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                              maxLines: 2, overflow: TextOverflow.ellipsis
                                            ),
                                            const SizedBox(height: 4),
                                            Text(similar.country.toUpperCase(),
                                               style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)
                                            ),
                                          ],
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 60),

                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildQuickStatsRow(Weapon weapon) {
    // Attempt to extract key stats more robustly or fallback
    String speed = "Classified";
    String range = "Classified";
    
    weapon.specs.forEach((key, value) {
      final k = key.toLowerCase();
      if (k.contains('speed')) speed = value;
      if (k.contains('range')) range = value;
    });

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildStatItem("TYPE", weapon.type, Icons.category_outlined),
        _buildStatItem("SPEED", speed, Icons.speed),
        _buildStatItem("RANGE", range, Icons.map_outlined),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.outfit(color: AppColors.textGrey, fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, 
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
          maxLines: 1, overflow: TextOverflow.ellipsis
        ),
      ],
    );
  }


  Widget _buildTag(String text, Color bg, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(text.toUpperCase(),
          style: GoogleFonts.outfit(
              color: color, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.5)),
    );
  }

  Widget _buildSpecsUnorderedGrid(Map<String, String> specs) {
    // A Masonry-like or Staggered approach is hard without plugins, so we use a clean wrap/column
    return Column(
      children: specs.entries.map((e) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
           decoration: BoxDecoration(
             color: Colors.white.withOpacity(0.03),
             borderRadius: BorderRadius.circular(12),
             border: Border.all(color: Colors.white.withOpacity(0.05)),
           ),
           child: Row(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
                Expanded(
                  flex: 2,
                  child: Text(e.key, style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13)),
                ),
                Expanded(
                  flex: 3,
                  child: Text(e.value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold), textAlign: TextAlign.right,),
                ),
             ],
           ),
        );
      }).toList(),
    );
  }
}

