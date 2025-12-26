import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/models/squad.dart';
import 'package:military_edu_app/services/squad_service.dart';

class CommanderProfileSheet extends StatelessWidget {
  final String userId;
  final String userName;
  final String userAvatar;

  const CommanderProfileSheet({
    super.key,
    required this.userId,
    required this.userName,
    required this.userAvatar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardDark.withOpacity(0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(color: Colors.white10),
      ),
      child: StreamBuilder<UserProfile>(
        stream: DatabaseService().getProfile(userId),
        builder: (context, snapshot) {
          final profile = snapshot.data;
          
          // Fallback data if loading or error
          final rank = profile?.currentRank ?? MilitaryRank.ranks.first;
          final postCount = profile?.postCount ?? 0;
          final joinDate = profile?.joinDate ?? DateTime.now();
          final nextRankIndex = MilitaryRank.ranks.indexOf(rank) + 1;
          final nextRank = nextRankIndex < MilitaryRank.ranks.length ? MilitaryRank.ranks[nextRankIndex] : null;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 24),
              
              // Profile Photo
              CircleAvatar(
                radius: 50,
                backgroundImage: CachedNetworkImageProvider(profile?.photoUrl ?? userAvatar),
                backgroundColor: Colors.white10,
              ),
              
              const SizedBox(height: 16),
              
              // Rank Title
              Text(rank.title.toUpperCase(), style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
              const SizedBox(height: 4),
              Text("Verified Commander", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
              
              const SizedBox(height: 24),
              
              // Name Display
              Text(
                (profile?.surname ?? userName).toUpperCase(),
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24),
              ),
              
              const SizedBox(height: 24),
              
              // Stats Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat("INTEL POSTS", postCount.toString()),
                  _buildStat("SERVICE DAYS", DateTime.now().difference(joinDate).inDays.toString()),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Progression Bar (Read Only)
              if (nextRank != null) ...[
                 Row(
                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                   children: [
                     Text("Next Rank: ${nextRank.title}", style: GoogleFonts.outfit(color: Colors.white60, fontSize: 13)),
                     Text("${((postCount / nextRank.minPosts) * 100).clamp(0, 100).toInt()}%", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                   ],
                 ),
                 const SizedBox(height: 8),
                 LinearProgressIndicator(
                   value: (postCount / nextRank.minPosts).clamp(0, 1),
                   backgroundColor: Colors.white10,
                   valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                   borderRadius: BorderRadius.circular(10),
                 ),
              ],
              
              const SizedBox(height: 32),

            ],
          );
        }
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
        Text(label, style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, letterSpacing: 1.1)),
      ],
    );
  }

}
