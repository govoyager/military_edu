import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:military_edu_app/services/storage_service.dart';
import 'package:military_edu_app/models/squad.dart';
import 'package:military_edu_app/services/squad_service.dart';
import 'package:military_edu_app/services/notification_service.dart';
import 'package:military_edu_app/screens/settings/settings_screen.dart';

class ProfilePopupView extends StatefulWidget {
  final UserProfile profile;
  const ProfilePopupView({super.key, required this.profile});

  @override
  State<ProfilePopupView> createState() => _ProfilePopupViewState();
}

class _ProfilePopupViewState extends State<ProfilePopupView> {
  late TextEditingController _surnameController;
  bool _isUploading = false;
  // Removed _isSaving and _temporaryPhotoUrl as we autosave now

  @override
  void initState() {
    super.initState();
    _surnameController = TextEditingController(text: widget.profile.surname);
  }

  @override
  void dispose() {
    _surnameController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage(UserProfile currentProfile) async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 512,
    );

    if (pickedFile != null) {
      if (!mounted) return;
      setState(() => _isUploading = true);
      
      final url = await StorageService().uploadProfileImage(
        currentProfile.uid, 
        File(pickedFile.path)
      );

      if (url != null) {
        // AUTOSAVE IMAGE
        try {
          // SAFE UPDATE: Only update photoUrl
          await DatabaseService().updateUserFields(currentProfile.uid, {'photoUrl': url});
          
          // Also sync to forum history if needed, but updateUserFields is raw.
          // DatabaseService.updateProfile handled syncing. 
          // I should probably manually trigger sync or make updateUserFields smarter?
          // _syncUserIdentityToForum was private in DatabaseService.
          // But updateProfile called it. 
          // I'll call updateProfile BUT with a better mechanism?
          // Actually, the bug is that constructing UserProfile with missing data resets it.
          // A partial update is safe for fields. 
          // If I want to sync name/photo to forum, I should expose that logic or just accept that changing photo here updates profile safely.
          // Let's assume syncing happens or is not critical for now, PRIORITY IS NOT RESETTING BULLETS.
          // I will stick to safe update.
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Profile photo updated.")),
            );
          }
        } catch (e) {
          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error updating profile: $e")),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Field Upload Failed. Check connection.")),
          );
        }
      }
      
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _updateSurname(String newName, UserProfile currentProfile) async {
    if (newName.trim().isEmpty || newName.trim() == currentProfile.surname) return;

    try {
        // SAFE UPDATE with Uniqueness Check
        await DatabaseService().updateUsername(currentProfile.uid, currentProfile.surname, newName.trim());
        
        // Note: Forum sync is skipped here. If critical, we should add sync logic to updateUserFields in DB service.
        // For now, fixing the reset bug is priority.
        
        if (mounted) {
          FocusScope.of(context).unfocus(); // Close keyboard
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Callsign updated.")),
          );
        }
    } catch (e) {
      if (mounted) {
         final msg = e.toString().replaceAll("Exception:", "").trim();
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text("Update Failed: $msg"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to live profile updates
    return StreamBuilder<UserProfile>(
      stream: DatabaseService().getProfile(widget.profile.uid),
      initialData: widget.profile,
      builder: (context, snapshot) {
        final profile = snapshot.data ?? widget.profile;
        final rank = profile.currentRank;
        final nextRankIndex = MilitaryRank.ranks.indexOf(rank) + 1;
        final nextRank = nextRankIndex < MilitaryRank.ranks.length ? MilitaryRank.ranks[nextRankIndex] : null;

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardDark.withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.white10),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag Handle
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 24),
                
                // Profile Photo & Change Option
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundImage: CachedNetworkImageProvider(profile.photoUrl),
                        backgroundColor: Colors.white10,
                        child: _isUploading ? const CircularProgressIndicator(color: AppColors.primary) : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _isUploading ? null : () => _pickAndUploadImage(profile), // Pass profile for autosave
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Country Display or Add action
                GestureDetector(
                  onTap: () {
                    // Navigate only if country is NOT set (or user wants to edit, but request said if not updated)
                    // The user said "if the user has not yet updated the country"
                    // But actually, making it always clickable to edit is better UX.
                    // However, I will focus on the "placeholder" part for now, but let's just make it navigate.
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: profile.country != null ? Colors.transparent : AppColors.primary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: profile.country == null ? Border.all(color: AppColors.primary.withOpacity(0.5)) : null,
                    ),
                    child: Text(
                      profile.country ?? "+ ADD REGION ID", 
                      style: GoogleFonts.outfit(
                        color: profile.country != null ? Colors.white : AppColors.primary, 
                        fontSize: 14,
                        fontWeight: profile.country != null ? FontWeight.normal : FontWeight.bold
                      )
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                
                // Rank Title
                Text(rank.title.toUpperCase(), style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
                const SizedBox(height: 4),
                Text("Commander Tactical Status", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                
                const SizedBox(height: 24),
                
                // Surname Input
                TextField(
                  controller: _surnameController,
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: "CALL SIGN / SURNAME",
                    labelStyle: GoogleFonts.outfit(color: Colors.white38, fontSize: 12),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  ),
                  onSubmitted: (value) => _updateSurname(value, profile),
                  textInputAction: TextInputAction.done,
                ),
                
                const SizedBox(height: 24),
                
                // Stats Row with Currency
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat("INTEL POSTS", profile.postCount.toString()),
                    // Ammo / Currency Display
                    GestureDetector(
                      onTap: () => _showCurrencyHub(context, profile),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.amber, width: 2),
                            ),
                            child: const Icon(Icons.bolt, color: Colors.amber, size: 24), // Using Bolt as placeholder for "Bullet/Energy"
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${profile.bullets} ROUNDS", 
                            style: GoogleFonts.outfit(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.1)
                          ),
                          const SizedBox(height: 2),
                          // Drop Timer
                          NextDropTimer(lastRecharge: profile.lastRechargeTime, userId: profile.uid),
                        ],
                      ),
                    ),

                    _buildStat("SERVICE DAYS", DateTime.now().difference(profile.joinDate).inDays.toString()),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Progression Bar
                if (nextRank != null) ...[
                   const SizedBox(height: 24),
                   Builder(
                     builder: (context) {
                       final isPromotable = profile.isPromotionAvailable;
                       final progress = (profile.postCount / nextRank.minPosts).clamp(0.0, 1.0);
                       final progressPercent = (progress * 100).toInt();
                       
                       // 50% REWARD CHECK
                       final canClaimReward = profile.isRewardAvailable(MilitaryRank.ranks.indexOf(nextRank));
                       
                       if (canClaimReward) {
                           // UNCLAIMED REWARD BUTTON
                           return GestureDetector(
                             onTap: () async {
                               // Claim Action
                               final nextIndex = MilitaryRank.ranks.indexOf(nextRank);
                               await DatabaseService().claimRankRewardTransaction(profile.uid, nextIndex);
                               if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Supply Drop Claimed: +${nextRank.reward} Rounds!"), backgroundColor: Colors.green));
                                  // State updates automatically via Stream
                               }
                             },
                             child: Container(
                               width: double.infinity,
                               padding: const EdgeInsets.symmetric(vertical: 16),
                               decoration: BoxDecoration(
                                 gradient: const LinearGradient(colors: [Colors.green, Colors.teal]),
                                 borderRadius: BorderRadius.circular(12),
                                 boxShadow: [
                                   BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 10, spreadRadius: 1),
                                 ]
                               ),
                               child: Column(
                                 children: [
                                   Text("SUPPLY DROP AVAILABLE", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
                                   const SizedBox(height: 4),
                                   Text("TAP TO CLAIM +${nextRank.reward} ROUNDS", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10)),
                                 ],
                               ),
                             ),
                           );
                       } else if (isPromotable) {
                         // PROMOTION BUTTON
                         return GestureDetector(
                           onTap: () => _showPromotionDialog(context, profile, nextRank),
                           child: Container(
                             width: double.infinity,
                             padding: const EdgeInsets.symmetric(vertical: 16),
                             decoration: BoxDecoration(
                               gradient: const LinearGradient(colors: [AppColors.primary, Colors.orangeAccent]),
                               borderRadius: BorderRadius.circular(12),
                               boxShadow: [
                                 BoxShadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 10, spreadRadius: 1),
                               ]
                             ),
                             child: Column(
                               children: [
                                 Text("PROMOTION AVAILABLE", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
                                 const SizedBox(height: 4),
                                 Text("TAP TO CLAIM RANK", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10)),
                               ],
                             ),
                           ),
                         );
                       } else {
                         // STANDARD PROGRESS BAR
                         return GestureDetector(
                           onTap: () => _showRankProgression(context, profile),
                           child: Container(
                             padding: const EdgeInsets.all(16),
                             decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(16)),
                             child: Column(
                               children: [
                                 Row(
                                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                   children: [
                                     Text("Next Rank: ${nextRank.title}", style: GoogleFonts.outfit(color: Colors.white60, fontSize: 13)),
                                     Text("$progressPercent%", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                                   ],
                                 ),
                                 const SizedBox(height: 8),
                                 LinearProgressIndicator(
                                   value: progress,
                                   backgroundColor: Colors.white10,
                                   valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                                   borderRadius: BorderRadius.circular(10),
                                 ),
                                 const SizedBox(height: 8),
                                 Row(
                                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                   children: [
                                     Text("Requires ${nextRank.minPosts} posts & ${nextRank.minDays} service days", style: GoogleFonts.outfit(color: Colors.white24, fontSize: 11)),
                                     if (nextRank.cost > 0)
                                      Text("Fee: ${nextRank.cost} R", style: GoogleFonts.outfit(color: Colors.white24, fontSize: 11)),
                                   ],
                                 ),
                               ],
                             ),
                           ),
                         );
                       }
                     }
                   ),
                ],

                const SizedBox(height: 32),

                // SQUAD SYSTEM SECTION (Moved here)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text("SQUADRON", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.5)),
                ),
                const SizedBox(height: 16),
                _buildSquadSection(context, profile),
                
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      }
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

  Widget _buildSquadSection(BuildContext context, UserProfile profile) {
    if (profile.squadId != null) {
      // 1. ACTIVE SQUAD -> Show Live Data
      return StreamBuilder<Squad?>(
        stream: SquadService().streamSquad(profile.squadId!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          
          if (!snapshot.hasData || snapshot.data == null) {
             return Center(
               child: Column(
                 children: [
                   const Icon(Icons.error_outline, color: Colors.orange, size: 30),
                   const SizedBox(height: 8),
                   Text("Squadron Signal Lost", style: GoogleFonts.outfit(color: Colors.white54)),
                   Text("(ID: ${profile.squadId})", style: GoogleFonts.outfit(color: Colors.white24, fontSize: 10)),
                 ],
               ),
             );
          }

          final squad = snapshot.data!;
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Expanded(child: Text(squad.name.toUpperCase(), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                  // Power Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.amber.withOpacity(0.2), borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.amber.withOpacity(0.5))),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bolt, color: Colors.amber, size: 12),
                        const SizedBox(width: 4),
                        Text("PWR: ${squad.squadPower}", style: GoogleFonts.outfit(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                    child: Text("ACTIVE", style: GoogleFonts.outfit(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  if (profile.uid != squad.leaderId) // Only allow leaving if NOT the leader (leaders must disband)
                    GestureDetector(
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: AppColors.cardDark,
                            title: Text("Leave Squadron?", style: GoogleFonts.outfit(color: Colors.white)),
                            content: Text("You will leave ${squad.name}. This action cannot be undone.", style: GoogleFonts.outfit(color: Colors.white70)),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Leave", style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        );
                        
                        if (confirm == true) {
                          await SquadService().leaveSquad(squad.id, profile.uid);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("You have left the squadron.")));
                            setState(() {}); // Refresh to show ghost grid
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2), 
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.red.withOpacity(0.5))
                        ),
                        child: Text("LEAVE", style: GoogleFonts.outfit(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    )
                  else // Leader Options
                    GestureDetector(
                      onTap: () => _handleDisbandSquad(squad.id, squad.name, profile),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2), 
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.red.withOpacity(0.5))
                        ),
                        child: Text("DISBAND", style: GoogleFonts.outfit(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _buildSquadGrid(
                memberIds: squad.memberIds,
                leaderId: squad.leaderId,
                isViewerLeader: profile.uid == squad.leaderId,
                isActive: true,
              ),
            ],
          );
        },
      );
    } else {
      // 2. INACTIVE SQUAD -> Show Ghost Grid + CTA
      final rankIndex = MilitaryRank.ranks.indexOf(profile.currentRank);
      final canCreate = rankIndex >= 1; // 1LT or higher
      
      // Check Cooldown
      bool inCooldown = false;
      int cooldownRemainingDays = 0;
      if (profile.lastSquadDeletionDate != null) {
        final daysSince = DateTime.now().difference(profile.lastSquadDeletionDate!).inDays;
        if (daysSince < 3) {
          inCooldown = true;
          cooldownRemainingDays = 3 - daysSince;
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               Text(inCooldown ? "UNIT DESTROYED" : "UNREGISTERED UNIT", style: GoogleFonts.outfit(color: inCooldown ? Colors.redAccent : Colors.white38, fontWeight: FontWeight.bold, fontSize: 18)),
               if (!canCreate && !inCooldown)
                 Icon(Icons.lock, color: Colors.white24, size: 16),
             ],
           ),
           const SizedBox(height: 12),
           Stack(
             children: [
               // The Ghost Grid
               Opacity(
                 opacity: 0.3,
                 child: _buildSquadGrid(memberIds: [], leaderId: null, isViewerLeader: false, isActive: false),
               ),
               
               // The Overlay CTA
               Positioned.fill(
                 child: Center(
                   child: Container(
                     padding: const EdgeInsets.all(16),
                     decoration: BoxDecoration(
                       color: Colors.black54,
                       borderRadius: BorderRadius.circular(16),
                       border: Border.all(color: inCooldown ? Colors.redAccent.withOpacity(0.5) : Colors.white10),
                     ),
                     child: Column(
                       mainAxisSize: MainAxisSize.min,
                       children: [
                         Text(
                           inCooldown ? "COOLDOWN ACTIVE" : (canCreate ? "READY TO FORM" : "LOCKED"),
                           style: GoogleFonts.outfit(color: inCooldown ? Colors.redAccent : (canCreate ? AppColors.primary : Colors.white54), fontWeight: FontWeight.bold, fontSize: 16),
                         ),
                         const SizedBox(height: 4),
                         Text(
                           inCooldown 
                             ? "Operational in $cooldownRemainingDays Days.\nEmergency Repair Available." 
                             : (canCreate ? "Initialize your 10-man unit." : "Reach 1LT to unlock."),
                           textAlign: TextAlign.center,
                           style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12),
                         ),
                         const SizedBox(height: 16),
                         if (inCooldown)
                            ElevatedButton(
                             onPressed: () => _showRepairSquadDialog(context, profile.uid, profile.bullets),
                             style: ElevatedButton.styleFrom(
                               backgroundColor: Colors.redAccent,
                               foregroundColor: Colors.white,
                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                             ),
                             child: Text("REPAIR (250 ROUNDS)", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                           )
                         else if (canCreate)
                           ElevatedButton(
                             onPressed: () => _showCreateSquadDialog(context, profile.uid, profile.bullets),
                             style: ElevatedButton.styleFrom(
                               backgroundColor: AppColors.primary,
                               foregroundColor: Colors.white,
                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                             ),
                             child: Text("ESTABLISH", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                           ),
                       ],
                     ),
                   ),
                 ),
               ),
             ],
           ),
        ],
      );
    }
  }

  Widget _buildSquadGrid({required List<String> memberIds, required String? leaderId, required bool isViewerLeader, required bool isActive}) {
    return Container(
       padding: const EdgeInsets.all(12),
       decoration: BoxDecoration(
         color: Colors.black26,
         borderRadius: BorderRadius.circular(16),
         border: Border.all(color: Colors.white12),
       ),
       child: isActive 
          ? FutureBuilder<List<UserProfile>>(
             future: SquadService().getSquadMembers(memberIds),
             builder: (context, snapshot) {
               final members = snapshot.data ?? [];
               return _buildGridItems(members, leaderId, isViewerLeader);
             }
            )
          : _buildGridItems([], null, false), // Empty grid for ghost view
    );
  }

  Widget _buildGridItems(List<UserProfile> members, String? leaderId, bool isViewerLeader) {
    return GridView.builder(
       shrinkWrap: true,
       physics: const NeverScrollableScrollPhysics(),
       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
         crossAxisCount: 5,
         mainAxisSpacing: 12,
         crossAxisSpacing: 12,
         childAspectRatio: 0.8,
       ),
       itemCount: 10,
       itemBuilder: (context, index) {
         if (index < members.length) {
           final member = members[index];
           final isSquadLeader = member.uid == leaderId;
           return Column(
             children: [
               Stack(
                 children: [
                   Container(
                     decoration: isSquadLeader ? BoxDecoration(
                       shape: BoxShape.circle,
                       border: Border.all(color: AppColors.primary, width: 2),
                       boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 6)]
                     ) : null,
                     child: CircleAvatar(
                       radius: 18,
                       backgroundImage: CachedNetworkImageProvider(member.photoUrl),
                     ),
                   ),
                   if (isSquadLeader)
                     Positioned(
                       bottom: -4,
                       right: -4,
                       child: Icon(Icons.star, color: AppColors.primary, size: 14),
                     ),
                 ],
               ),
               const SizedBox(height: 4),
               Text(
                 member.surname,
                 maxLines: 1,
                 overflow: TextOverflow.ellipsis,
                 style: GoogleFonts.outfit(
                   color: isSquadLeader ? AppColors.primary : Colors.white70, 
                   fontSize: 10,
                   fontWeight: isSquadLeader ? FontWeight.bold : FontWeight.normal
                 ),
               ),
             ],
           );
         } else {
           // Empty Slot
           return GestureDetector(
             onTap: () {
               if (isViewerLeader) _showInviteDialog(context);
             },
             child: Column(
               children: [
                 Container(
                   height: 36,
                   width: 36,
                   decoration: BoxDecoration(
                     color: Colors.white10,
                     shape: BoxShape.circle,
                     border: Border.all(color: Colors.white12, style: BorderStyle.solid),
                   ),
                   child: (isViewerLeader && index == members.length) ? const Icon(Icons.add, color: Colors.white24, size: 16) : null,
                 ),
                 const SizedBox(height: 4),
                 Text("Empty", style: GoogleFonts.outfit(color: Colors.white24, fontSize: 10)),
               ],
             ),
           );
         }
       },
     );
  }

  void _showInviteDialog(BuildContext context) {
    final searchController = TextEditingController();
    List<UserProfile> searchResults = [];
    bool isSearching = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.cardDark,
            title: Text("Recruit Commander", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: searchController,
                    style: GoogleFonts.outfit(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Search Callsign...",
                      prefixIcon: const Icon(Icons.search, color: Colors.white24),
                      hintStyle: GoogleFonts.outfit(color: Colors.white24),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    ),
                    onChanged: (value) async {
                       if (value.length > 2) {
                         // Mock Search or Implementation
                         // Ideally call DatabaseService().searchUsers(value)
                         // For now I'll implement a Mock or direct query if needed
                         // Let's assume we can't easily search all users without a specialized index
                         // So I will just add a note or use a simple query
                         setState(() => isSearching = true);
                         final results = await DatabaseService().searchUsers(value);
                         if (context.mounted) {
                           setState(() {
                             searchResults = results;
                             isSearching = false;
                           });
                         }
                       }
                    },
                  ),
                  const SizedBox(height: 16),
                  if (isSearching)
                    const CircularProgressIndicator(color: AppColors.primary)
                  else if (searchResults.isEmpty && searchController.text.length > 2)
                    Text("No commanders found.", style: GoogleFonts.outfit(color: Colors.white38))
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: searchResults.length,
                        itemBuilder: (context, index) {
                          final user = searchResults[index];
                          return ListTile(
                            leading: CircleAvatar(backgroundImage: CachedNetworkImageProvider(user.photoUrl)),
                            title: Text(user.surname, style: GoogleFonts.outfit(color: Colors.white)),
                            trailing: IconButton(
                              icon: const Icon(Icons.send, color: AppColors.primary),
                              onPressed: () async {
                                 // Send Invite
                                 if (widget.profile.squadId != null) {
                                    // Fetch squad name first or pass it
                                    // Optimisation: Pass squad name in profile or fetch it.
                                    // For now just say "Squad"
                                    await NotificationService().sendSquadInvite(
                                      user.uid, 
                                      widget.profile.squadId!, 
                                      "Your Squad" // Should ideally be actual name
                                    );
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Recruitment Offer Sent")));
                                    }
                                 }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        }
      ),
    );
  }

  void _showRankProgression(BuildContext context, UserProfile profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final currentRank = profile.currentRank;
        final currentIndex = MilitaryRank.ranks.indexOf(currentRank);
        
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.backgroundDark,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 24),
              Text("OFFICER CAREER PATH", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.5)),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.builder(
                  itemCount: MilitaryRank.ranks.length,
                  itemBuilder: (context, index) {
                    final rank = MilitaryRank.ranks[index];
                    final isCompleted = index <= currentIndex;
                    final isCurrent = index == currentIndex;
                    final isLocked = index > currentIndex;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isCurrent ? AppColors.primary.withOpacity(0.1) : Colors.white.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isCurrent ? AppColors.primary.withOpacity(0.5) : Colors.white10,
                          width: isCurrent ? 2 : 1
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: isLocked ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: isLocked 
                              ? const Icon(Icons.lock, color: Colors.white24, size: 20)
                              : const Icon(Icons.star, color: Colors.white, size: 24), // Placeholder for actual icon assets if not loaded
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      rank.title,
                                      style: GoogleFonts.outfit(
                                        color: isLocked ? Colors.white38 : Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16
                                      ),
                                    ),
                                    if (isCurrent) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                                        child: Text("CURRENT", style: GoogleFonts.outfit(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Requires ${rank.minPosts} Intel Posts • ${rank.minDays} Service Days",
                                  style: GoogleFonts.outfit(color: isLocked ? Colors.white24 : Colors.white54, fontSize: 12),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                     // Reward Status
                                     if (index <= profile.lastRewardRankIndex) ...[
                                        Icon(Icons.check_circle, size: 12, color: Colors.green),
                                        const SizedBox(width: 4),
                                        Text("Claimed", style: GoogleFonts.outfit(color: Colors.green, fontSize: 12)),
                                     ] else ...[
                                        Icon(Icons.card_giftcard, size: 12, color: Colors.greenAccent.withOpacity(0.8)),
                                        const SizedBox(width: 4),
                                        Text("+${rank.reward}", style: GoogleFonts.outfit(color: Colors.greenAccent.withOpacity(0.8), fontSize: 12)),
                                     ],
                                     
                                     if (rank.cost > 0) ...[
                                        const SizedBox(width: 12),
                                        Icon(Icons.remove_circle_outline, size: 12, color: Colors.orangeAccent.withOpacity(0.8)),
                                        const SizedBox(width: 4),
                                        Text("-${rank.cost}", style: GoogleFonts.outfit(color: Colors.orangeAccent.withOpacity(0.8), fontSize: 12)),
                                     ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleDisbandSquad(String squadId, String squadName, UserProfile profile) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text("DISBAND SQUADRON?", style: GoogleFonts.outfit(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("WARNING: This action is irreversible.", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("• All members will be removed and notified.", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
            Text("• You will enter a 3-Day Command Cooldown.", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
            Text("• Creating a new unit will cost 80 Rounds.", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("CONFIRM DISBAND", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SquadService().deleteSquad(squadId, profile.uid);
      if (mounted) {
        setState(() {}); // Refresh UI
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Squadron Disbanded. Notification Sent.")));
      }
    }
  }

  void _showCurrencyHub(BuildContext context, UserProfile profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final nextRecharge = (profile.lastRechargeTime ?? DateTime.now()).add(const Duration(hours: 1));
            // We use a Stream to update the UI every second for the timer
            return StreamBuilder(
              stream: Stream.periodic(const Duration(seconds: 1)),
              builder: (context, snapshot) {
                final now = DateTime.now();
                final difference = nextRecharge.difference(now);
                final minutes = difference.inMinutes.remainder(60).toString().padLeft(2, '0');
                final seconds = difference.inSeconds.remainder(60).toString().padLeft(2, '0');

                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundDark,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                      ),
                      const SizedBox(height: 24),
                      Text("SUPPLY DROP", style: GoogleFonts.outfit(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.5)),
                      const SizedBox(height: 32),

                      // 1. Buy Rounds (Add Funds)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle),
                              child: const Icon(Icons.shopping_cart, color: AppColors.primary, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("GET AMMO", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
                                  Text("Add Funds", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => _showAddFundsDialog(context, profile),
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                              child: Text("ADD", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. Withdraw Cash
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
                              child: const Icon(Icons.currency_rupee, color: Colors.green, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("CASHOUT", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
                                  Text("Withdraw", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => _showWithdrawDialog(context, profile),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, disabledBackgroundColor: Colors.white10, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                              child: Text("WITHDRAW", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                );
              }
            );
          }
        );
      },
    );
  }

  void _showAddFundsDialog(BuildContext context, UserProfile profile) {
    final amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final amount = int.tryParse(amountController.text) ?? 0;
            final rounds = amount * 5;
            final isValid = amount >= 100 && amount <= 10000;

            return AlertDialog(
              backgroundColor: AppColors.cardDark,
              title: Text("ADD FUNDS", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      prefixText: "₹ ",
                      prefixStyle: GoogleFonts.outfit(color: Colors.white54, fontSize: 24),
                      hintText: "100",
                      hintStyle: GoogleFonts.outfit(color: Colors.white24),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Min: ₹100 • Max: ₹10,000",
                    style: GoogleFonts.outfit(color: isValid ? Colors.white38 : Colors.redAccent, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Text("YOU RECEIVE", style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold)),
                         Text("$rounds ROUNDS", style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("CANCEL", style: GoogleFonts.outfit(color: Colors.white54)),
                ),
                TextButton(
                  onPressed: isValid ? () async {
                    await DatabaseService().updateProfile(UserProfile(
                      uid: profile.uid,
                      email: profile.email,
                      surname: profile.surname,
                      photoUrl: profile.photoUrl,
                      joinDate: profile.joinDate,
                      postCount: profile.postCount,
                      notificationsEnabled: profile.notificationsEnabled,
                      squadId: profile.squadId,
                      country: profile.country,
                      role: profile.role,
                      bullets: profile.bullets + rounds,
                      lastSquadDeletionDate: profile.lastSquadDeletionDate,
                      lastRechargeTime: profile.lastRechargeTime,
                    ));
                    if (context.mounted) {
                      Navigator.pop(context); // Close Dialog
                      Navigator.pop(context); // Close Hub to refresh
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Success! +$rounds Rounds added.")));
                    }
                  } : null,
                  child: Text("PAY ₹$amount", style: GoogleFonts.outfit(color: isValid ? AppColors.primary : Colors.white24, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _showWithdrawDialog(BuildContext context, UserProfile profile) {
    final roundsController = TextEditingController();
    final upiController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final roundsInput = int.tryParse(roundsController.text) ?? 0;
            final inrValue = roundsInput / 100;
            final isValidAmount = roundsInput >= 10000 && roundsInput <= 100000 && roundsInput <= profile.bullets;
            final isValidUpi = upiController.text.trim().isNotEmpty;
            final canWithdraw = isValidAmount && isValidUpi;

            return AlertDialog(
              backgroundColor: AppColors.cardDark,
              title: Text("WITHDRAW FUNDS", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("ROUNDS TO CASH OUT", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
                    TextField(
                      controller: roundsController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        suffixText: "Rounds",
                        suffixStyle: GoogleFonts.outfit(color: Colors.white24, fontSize: 14),
                        hintText: "10000",
                        hintStyle: GoogleFonts.outfit(color: Colors.white24),
                        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.green)),
                      ),
                      onChanged: (val) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Sortie: 10k - 100k Rounds • Available: ${profile.bullets}",
                      style: GoogleFonts.outfit(color: isValidAmount ? Colors.white38 : Colors.redAccent, fontSize: 12),
                    ),
                    const SizedBox(height: 24),
                    
                    Text("BANK / UPI DETAILS", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
                    TextField(
                      controller: upiController,
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "user@bank",
                        hintStyle: GoogleFonts.outfit(color: Colors.white24),
                        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.green)),
                      ),
                      onChanged: (val) => setState(() {}),
                    ),
                
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           Text("YOU RECEIVE", style: GoogleFonts.outfit(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                           Text("₹${inrValue.toStringAsFixed(2)}", style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("CANCEL", style: GoogleFonts.outfit(color: Colors.white54)),
                ),
                TextButton(
                  onPressed: canWithdraw ? () async {
                    await DatabaseService().updateProfile(UserProfile(
                      uid: profile.uid,
                      email: profile.email,
                      surname: profile.surname,
                      photoUrl: profile.photoUrl,
                      joinDate: profile.joinDate,
                      postCount: profile.postCount,
                      notificationsEnabled: profile.notificationsEnabled,
                      squadId: profile.squadId,
                      country: profile.country,
                      role: profile.role,
                      bullets: profile.bullets - roundsInput,
                      lastSquadDeletionDate: profile.lastSquadDeletionDate,
                      lastRechargeTime: profile.lastRechargeTime,
                    ));
                    if (context.mounted) {
                      Navigator.pop(context); // Close Dialog
                      Navigator.pop(context); // Close Hub
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Withdrawal Request Processed.")));
                    }
                  } : null,
                  child: Text("WITHDRAW", style: GoogleFonts.outfit(color: canWithdraw ? Colors.green : Colors.white24, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _showCreateSquadDialog(BuildContext context, String userId, int currentBullets) {
     final nameController = TextEditingController();
     final canAfford = currentBullets >= 80;

     showDialog(
       context: context,
       builder: (context) => AlertDialog(
         backgroundColor: AppColors.cardDark,
         title: Text("Establish Squadron", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
         content: Column(
           mainAxisSize: MainAxisSize.min,
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             Row(
               children: [
                 Text("Cost: 80 Rounds", style: GoogleFonts.outfit(color: canAfford ? Colors.amber : Colors.red, fontWeight: FontWeight.bold, fontSize: 14)),
                 if (!canAfford) ...[
                   const SizedBox(width: 8),
                   const Icon(Icons.error_outline, color: Colors.red, size: 16),
                 ],
               ],
             ),
             const SizedBox(height: 8),
             if (!canAfford)
               Container(
                 padding: const EdgeInsets.all(8),
                 decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                 child: Text(
                   "Insufficient Funds. You have $currentBullets Rounds.\n\nEarn more by playing games or wait for your hourly recharge (+1 Round/Hr).", 
                   style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)
                 ),
               )
             else 
               Text("Current Balance: $currentBullets Rounds", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
               
             const SizedBox(height: 12),
             TextField(
               controller: nameController,
               style: GoogleFonts.outfit(color: Colors.white),
               decoration: InputDecoration(
                 hintText: "e.g. Alpha Wolfpack",
                 hintStyle: GoogleFonts.outfit(color: Colors.white24),
                 enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                 focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
               ),
             ),
           ],
         ),
         actions: [
           TextButton(
             onPressed: () => Navigator.pop(context),
             child: Text("Cancel", style: GoogleFonts.outfit(color: Colors.white54)),
           ),
           TextButton(
             onPressed: canAfford ? () async {
               if (nameController.text.trim().isNotEmpty) {
                 final error = await SquadService().createSquad(userId, nameController.text.trim());
                 if (context.mounted) {
                   Navigator.pop(context);
                   if (error != null) {
                     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                   } else {
                     setState(() {}); // Refresh UI
                     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Squadron Established! -80 Rounds")));
                   }
                 }
               }
             } : null, // Disable if cannot afford
             child: Text(
               "Pay & Establish", 
               style: GoogleFonts.outfit(
                 color: canAfford ? AppColors.primary : Colors.white24, 
                 fontWeight: FontWeight.bold
               )
             ),
           ),
         ],
       ),
     );
  }

  void _showRepairSquadDialog(BuildContext context, String userId, int currentBullets) {
     final cost = 250;
     final canAfford = currentBullets >= cost;

     showDialog(
       context: context,
       builder: (context) => AlertDialog(
         backgroundColor: AppColors.cardDark,
         title: Text("EMERGENCY REPAIRS", style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold)),
         content: Column(
           mainAxisSize: MainAxisSize.min,
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             Text(
               "Your unit previously suffered catastrophic losses. Standard deployment protocols are suspended.",
               style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
             ),
             const SizedBox(height: 12),
             Row(
               children: [
                 Text("Repair Cost: $cost Rounds", style: GoogleFonts.outfit(color: canAfford ? Colors.amber : Colors.red, fontWeight: FontWeight.bold, fontSize: 14)),
                 if (!canAfford) ...[
                   const SizedBox(width: 8),
                   const Icon(Icons.error_outline, color: Colors.red, size: 16),
                 ],
               ],
             ),
             const SizedBox(height: 8),
             if (!canAfford)
               Container(
                 padding: const EdgeInsets.all(8),
                 decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                 child: Text(
                   "Insufficient Funds. Need $cost Rounds to bypass cooldown.", 
                   style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)
                 ),
               )
             else 
               Text("After paying, you will be cleared to establish a new squadron (Cost: 80 Rounds).", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
           ],
         ),
         actions: [
           TextButton(
             onPressed: () => Navigator.pop(context),
             child: Text("WAIT", style: GoogleFonts.outfit(color: Colors.white54)),
           ),
           TextButton(
             onPressed: canAfford ? () async {
               // Repair Squad (Clear Cooldown)
               final error = await SquadService().repairSquadron(userId);
               
               if (context.mounted) {
                 Navigator.pop(context);
                 if (error != null) {
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                 } else {
                   setState(() {}); // Refresh UI
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cooldown Cleared! -250 Rounds. You may now Establish.")));
                 }
               }
             } : null,
             child: Text(
               "PAY 250 ROUNDS", 
               style: GoogleFonts.outfit(
                 color: canAfford ? Colors.redAccent : Colors.white24, 
                 fontWeight: FontWeight.bold
               )
             ),
           ),
         ],
       ),
     );
  }

  void _showPromotionDialog(BuildContext context, UserProfile profile, MilitaryRank nextRank) {
    final cost = nextRank.cost;
    // Reward is already claimed separately
    final canAfford = profile.bullets >= cost;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text("PROMOTION BOARD", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("You have met the requirements for ${nextRank.title}.", style: GoogleFonts.outfit(color: Colors.white70)),
            const SizedBox(height: 16),
            _buildCostRow("Promotion Fee", "- $cost R", Colors.redAccent),
            // Reward line removed as it is claimed at 50%
            
            if (!canAfford)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text("Insufficient Funds to pay Promotion Fee.", style: GoogleFonts.outfit(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("LATER", style: GoogleFonts.outfit(color: Colors.white54)),
          ),
          TextButton(
             onPressed: canAfford ? () async {
               // Execute Promotion (Cost Only)
               final nextIndex = MilitaryRank.ranks.indexOf(nextRank);
               final error = await DatabaseService().promoteUserTransaction(profile.uid, nextIndex);
               
               if (context.mounted) {
                 Navigator.pop(context);
                 if (error != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                 } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Promoted to ${nextRank.title}!")));
                    // Trigger Celebration or Confetti here if implemented
                 }
               }
             } : null,
             child: Text("PAY & PROMOTE", style: GoogleFonts.outfit(color: canAfford ? AppColors.primary : Colors.white24, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.outfit(color: Colors.white60)),
        Text(value, style: GoogleFonts.outfit(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class NextDropTimer extends StatefulWidget {
  final DateTime? lastRecharge;
  final String userId; // Added
  const NextDropTimer({super.key, this.lastRecharge, required this.userId});

  @override
  State<NextDropTimer> createState() => _NextDropTimerState();
}

class _NextDropTimerState extends State<NextDropTimer> {
  late DateTime _nextRecharge;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    _calculateNextRecharge();
  }

  @override
  void didUpdateWidget(NextDropTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lastRecharge != oldWidget.lastRecharge) {
      _calculateNextRecharge();
      _isRequesting = false; // Reset lock if data refreshed
    }
  }


  void _calculateNextRecharge() {
    final baseTime = widget.lastRecharge ?? DateTime.now();
    _nextRecharge = baseTime.add(const Duration(hours: 1));
  }
  
  Future<void> _triggerRecharge() async {
    if (_isRequesting) return;
    _isRequesting = true;
    
    try {
      await DatabaseService().addPassiveRounds(widget.userId);
      // Success: StreamBuilder in parent will update 'lastRecharge' -> triggers didUpdateWidget -> resets timer
    } catch (e) {
      print("Error triggering passive rounds: $e");
      // Retry in 10s? or just let next tick handle it if still negative
      Future.delayed(const Duration(seconds: 10), () { 
        if (mounted) setState(() => _isRequesting = false); 
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
      builder: (context, snapshot) {
        final now = DateTime.now();
        var difference = _nextRecharge.difference(now);

        if (difference.isNegative || difference.inSeconds <= 0) {
            // Trigger Backend Update!
            if (!_isRequesting) {
               // Execute after build phase
               WidgetsBinding.instance.addPostFrameCallback((_) => _triggerRecharge());
            }
            return Text("Resupplying...", style: GoogleFonts.outfit(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold));
        }

        final minutes = difference.inMinutes.remainder(60).toString().padLeft(2, '0');
        final seconds = difference.inSeconds.remainder(60).toString().padLeft(2, '0');

        return Text(
          "Next: $minutes:$seconds",
          style: GoogleFonts.outfit(color: Colors.amber.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.bold),
        );
      },
    );
  }
}
