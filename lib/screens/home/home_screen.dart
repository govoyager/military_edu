import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/dummy_data.dart';
import 'package:military_edu_app/screens/home/category_list_screen.dart';
import 'package:military_edu_app/screens/favorites/favorites_screen.dart';
import 'package:military_edu_app/screens/game/game_hub_screen.dart';
import 'package:military_edu_app/services/notification_service.dart';
import 'package:military_edu_app/services/recommendation_service.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/screens/details/weapon_details_screen.dart';
import 'package:military_edu_app/screens/home/weapon_search_delegate.dart';
import 'package:military_edu_app/screens/forum/forum_hub_screen.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/screens/home/profile_popup_view.dart';
import 'package:military_edu_app/models/notification.dart';
import 'package:military_edu_app/screens/forum/notification_center_screen.dart';
import 'package:military_edu_app/services/news_service.dart';
import 'package:military_edu_app/models/news_article.dart';
import 'package:timeago/timeago.dart' as timeago_full;
import 'package:url_launcher/url_launcher.dart';
import 'package:military_edu_app/screens/home/news_library_screen.dart';
import 'package:military_edu_app/utils/nuclear_data.dart';
import 'package:military_edu_app/screens/squad/squad_menu_screen.dart';
import 'package:military_edu_app/screens/settings/settings_screen.dart';
import 'package:military_edu_app/screens/squad/global_war_room_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Weapon>> _machineOfTheDayFuture;
  late Stream<List<NewsArticle>> _newsStream;
  bool _isNuclearExpanded = false;
  bool _isFabExpanded = false;

  @override
  void initState() {
    super.initState();
    _initNotifications();
    _syncNews();
    _machineOfTheDayFuture = RecommendationService().getMachineOfTheDay();
    _newsStream = NewsService().getNewsStream(limit: 5);
  }

  void _syncNews() async {
    final newsService = NewsService();
    await newsService.cleanupDuplicates();
    await newsService.checkAndSyncNews();
  }

  void _initNotifications() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user != null) {
      await NotificationService().initialize(user.uid, user.email ?? 'No Email');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Icons moved to clean white
    final categories = [
      {'name': 'Guns', 'icon': Icons.security, 'color': const Color(0xFF4F46E5)},
      {'name': 'Missiles', 'icon': Icons.rocket_launch, 'color': const Color(0xFFEC4899)},
      {'name': 'Jets', 'icon': Icons.airplanemode_active, 'color': const Color(0xFF8B5CF6)},
      {'name': 'Helicopters', 'icon': Icons.toys, 'color': const Color(0xFF10B981)},
      {'name': 'Tanks', 'icon': Icons.commute, 'color': const Color(0xFFF59E0B)},
      {'name': 'Submarines', 'icon': Icons.water, 'color': const Color(0xFF06B6D4)},
      {'name': 'Ships', 'icon': Icons.directions_boat, 'color': const Color(0xFF3B82F6)},
      {'name': 'Grenades', 'icon': Icons.brightness_high, 'color': const Color(0xFFD97706)},
    ];

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.mainGradient,
            ),
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // 1. Header with Search Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: StreamBuilder<UserProfile>(
                            stream: DatabaseService().getProfile(Provider.of<AuthService>(context).currentUser?.uid ?? ''),
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return const Text("Sync Error", style: TextStyle(color: Colors.red, fontSize: 10));
                              }
                              
                              final profile = snapshot.data;
                              final displayName = profile?.surname ?? "Commander";
                              final photoUrl = profile?.photoUrl ?? "https://i.pravatar.cc/150?img=11";
                              final rankTitle = profile?.currentRank.title ?? "Second Lieutenant";
                  
                              // Tactical Log
                              if (profile != null) {
                                 // print("🖼️ [Dashboard] Rendering Photo: $photoUrl"); // Commented out to reduce noise
                              }
                  
                              return Row(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      if (profile != null) {
                                        showModalBottomSheet(
                                          context: context,
                                          backgroundColor: Colors.transparent,
                                          isScrollControlled: true,
                                          builder: (_) => ProfilePopupView(profile: profile),
                                        );
                                      }
                                    },
                                    child: Stack(
                                      children: [
                                        CircleAvatar(
                                          key: ValueKey(photoUrl),
                                          radius: 20,
                                          backgroundImage: CachedNetworkImageProvider(photoUrl),
                                          backgroundColor: Colors.white10,
                                        ),
                                        if (snapshot.connectionState == ConnectionState.waiting)
                                          const Positioned.fill(
                                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          rankTitle.toUpperCase(), 
                                          style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          displayName, 
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                              child: IconButton(
                                icon: const Icon(Icons.search, color: Colors.white, size: 20),
                                onPressed: () async {
                                  final allWeapons = await DatabaseService().getAllMachines();
                                  if (!context.mounted) return;
                                  final weapon = await showSearch<Weapon?>(
                                    context: context,
                                    delegate: WeaponSearchDelegate(weapons: allWeapons),
                                  );
                                  if (weapon != null && context.mounted) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => WeaponDetailsScreen(weapon: weapon)),
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            StreamBuilder<List<AppNotification>>(
                              stream: NotificationService().streamNotifications(Provider.of<AuthService>(context).currentUser?.uid ?? ''),
                              builder: (context, snapshot) {
                                final hasUnread = snapshot.hasData && snapshot.data!.any((n) => !n.isRead);
                                return Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                  child: Stack(
                                    children: [
                                      IconButton(
                                        icon: Icon(hasUnread ? Icons.notifications_active : Icons.notifications_none, color: hasUnread ? AppColors.primary : Colors.white, size: 20),
                                        onPressed: () {
                                          Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationCenterScreen()));
                                        },
                                      ),
                                      if (hasUnread)
                                        Positioned(
                                          right: 8,
                                          top: 8,
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                              child: IconButton(
                                icon: const Icon(Icons.logout, color: Colors.white, size: 20),
                                onPressed: () {
                                  Provider.of<AuthService>(context, listen: false).signOut();
                                },
                              ),
                            )
                          ],
                        )
                      ],
                    ),
                    
                    const SizedBox(height: 30),
                    
                    // 2. Tactical Forum Entry Card
                    GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const ForumHubScreen()));
                      },
                      child: Container(
                          padding: const EdgeInsets.all(24),
                          width: double.infinity,
                          decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                  BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))
                              ]
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                       Row(
                                         children: [
                                           const Icon(Icons.forum_rounded, color: Colors.white70, size: 20),
                                           const SizedBox(width: 8),
                                           Text("TACTICAL FORUM", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                         ],
                                       ),
                                       const SizedBox(height: 8),
                                       Text("Join the Conversation", style: GoogleFonts.outfit(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                                       const SizedBox(height: 4),
                                       Text("Discuss machines & tag intel with commanders", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
                                   ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 20),
                            ],
                          ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // 3. Categories Grid
                    // 3. Categories Grid
                    LayoutBuilder(
                      builder: (context, constraints) {
                        // Responsive Grid: 4 columns in portrait, 8 in landscape
                        final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
                        final crossAxisCount = isLandscape ? 8 : 4;
                        
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 0.85,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryListScreen(category: cat['name'] as String)));
                              },
                              child: Column(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (cat['color'] as Color).withOpacity(0.2),
                                      border: Border.all(color: (cat['color'] as Color), width: 2),
                                    ),
                                    child: Icon(cat['icon'] as IconData, color: Colors.white, size: 24),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    cat['name'] as String, 
                                    style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      }
                    ),
                    
                    const SizedBox(height: 32),
                    
                    // --- 🤖 AI: MACHINE OF THE DAY ---
                    // --- SQUAD OPERATIONS & WAR ROOM (Replaces Machine of the Day) ---
                    _buildOperationsCard(context),
                    const SizedBox(height: 32),

                    // 4. Daily Feed Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Daily News Feed", 
                          style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewsLibraryScreen())),
                          child: Text(
                            "READ MORE",
                            style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    StreamBuilder<List<NewsArticle>>(
                      stream: _newsStream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                        }
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return Center(child: Text("No Tactical Intel Available", style: GoogleFonts.outfit(color: Colors.white38)));
                        }

                        final news = snapshot.data!;
                        return ListView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          itemCount: news.length,
                          itemBuilder: (context, index) {
                            final article = news[index];
                            return GestureDetector(
                              onTap: () async {
                                final url = Uri.parse(article.link);
                                try {
                                  if (await canLaunchUrl(url)) {
                                    await launchUrl(url, mode: LaunchMode.externalApplication);
                                  } else {
                                    // Fallback: try launching anyway if canLaunchUrl fails
                                    await launchUrl(url, mode: LaunchMode.externalApplication);
                                  }
                                } catch (e) {
                                  debugPrint('Could not launch ${article.link}: $e');
                                }
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      if (article.imageUrl != null)
                                        ClipRRect(
                                          borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                                          child: CachedNetworkImage(
                                            imageUrl: article.imageUrl!, 
                                            width: 100, 
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) => Container(color: Colors.white10),
                                            errorWidget: (context, url, error) => Container(width: 100, color: Colors.grey.withOpacity(0.1), child: const Icon(Icons.broken_image, color: Colors.white24)),
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 100,
                                          decoration: const BoxDecoration(
                                            color: Colors.white10,
                                            borderRadius: BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                                          ),
                                          child: const Icon(Icons.newspaper, color: Colors.white24),
                                        ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                article.title, 
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                article.description, 
                                                style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 12), 
                                                maxLines: 2, 
                                                overflow: TextOverflow.ellipsis
                                              ),
                                              const SizedBox(height: 8),
                                              const Spacer(),
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      article.sourceId.toUpperCase(), 
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold)
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    timeago_full.format(article.pubDate), 
                                                    style: GoogleFonts.outfit(color: Colors.white24, fontSize: 10),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }
                    ),

                    const SizedBox(height: 32),
                    _buildNuclearArsenal(),
                    const SizedBox(height: 50), // Footer spacer
                  ],
                ),
              ),
            ),
          ),
          
          // Blur Overlay
          if (_isFabExpanded)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _isFabExpanded = false;
                  });
                },
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: Container(
                    color: Colors.black.withOpacity(0.5),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isFabExpanded) ...[
            FloatingActionButton(
              heroTag: 'settings',
              onPressed: () {
                setState(() { _isFabExpanded = false; });
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsScreen()),
                );
              },
              backgroundColor: const Color(0xFF6366F1), // Indigo for Settings
              child: const Icon(Icons.settings, color: Colors.white),
            ),
            const SizedBox(height: 16),

            FloatingActionButton(
              heroTag: 'game_hub',
              onPressed: () {
                setState(() { _isFabExpanded = false; });
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GameHubScreen()),
                );
              },
              backgroundColor: const Color(0xFFEF4444), // Tactical Red
              child: const Icon(Icons.videogame_asset, color: Colors.white),
            ),
            const SizedBox(height: 16),
            FloatingActionButton(
              heroTag: 'favorites',
              onPressed: () {
                setState(() { _isFabExpanded = false; });
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                );
              },
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.favorite, color: Colors.white),
            ),
            const SizedBox(height: 16),
            
            // ADMIN ONLY FEATURE
            StreamBuilder<UserProfile>(
              stream: DatabaseService().getProfile(Provider.of<AuthService>(context).currentUser?.uid ?? ''),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isAdmin) {
                  return Column(
                    children: [
                      FloatingActionButton(
                        heroTag: 'upload_data',
                        onPressed: () async {
                          setState(() { _isFabExpanded = false; });
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Starting upload of ${dummyWeapons.length} items...')),
                            );
                          }
                          try {
                            await DatabaseService().uploadDummyData(dummyWeapons);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Data Uploaded Successfully!')),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error uploading data: $e')),
                                );
                              }
                          }
                        },
                        backgroundColor: const Color(0xFF10B981), // Emeral Green for Upload
                        child: const Icon(Icons.cloud_upload, color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }
                return const SizedBox.shrink();
              }
            ),

            // WAR PLAYGROUND BUTTON
             FloatingActionButton(
              heroTag: 'war_playground',
              onPressed: () {
                setState(() { _isFabExpanded = false; });
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GlobalWarRoomScreen()),
                );
              },
              backgroundColor: Colors.amber[800], // Warning/War Color
              child: const Icon(Icons.public, color: Colors.white),
            ),
            const SizedBox(height: 16),

            const SizedBox(height: 8), // Replaced hardcoded 24 with 8 + 16 inside if not ideal, let's fix spacing
          ],
          
          FloatingActionButton(
            onPressed: () {
              setState(() {
                _isFabExpanded = !_isFabExpanded;
              });
            },
            backgroundColor: AppColors.cardDark,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.white.withOpacity(0.2))),
            child: Icon(_isFabExpanded ? Icons.close : Icons.menu, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildOperationsCard(BuildContext context) {
    // Check if there's an active war (mocked for now, or from config)
    bool activeWar = true; 

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const SquadMenuScreen()));
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 1000),
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: activeWar ? Colors.redAccent.withOpacity(0.6) : Colors.white12,
            width: activeWar ? 2 : 1,
          ),
          boxShadow: activeWar ? [
            BoxShadow(
              color: Colors.redAccent.withOpacity(0.3),
              blurRadius: 15,
              spreadRadius: 2,
            )
          ] : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("⚔️", style: TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "SQUAD OPERATIONS & WAR ROOM",
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  letterSpacing: 1.2,
                ),
              ),
            ),
             const SizedBox(width: 12),
            const Text("⚔️", style: TextStyle(fontSize: 20)),
          ],
        ),
      ),
    );
  }

  Widget _buildNuclearArsenal() {
    final displayedData = _isNuclearExpanded ? nuclearArsenalData : nuclearArsenalData.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "GLOBAL NUCLEAR ARSENAL", 
          style: GoogleFonts.outfit(
            color: Colors.white, 
            fontSize: 20, 
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2
          )
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  ...displayedData.map((country) => Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Row(
                      children: [
                        Text(country.flag, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                country.name, 
                                style: GoogleFonts.outfit(
                                  color: Colors.white, 
                                  fontWeight: FontWeight.bold, 
                                  fontSize: 16
                                )
                              ),
                              Text(
                                country.description, 
                                style: GoogleFonts.outfit(
                                  color: Colors.white54, 
                                  fontSize: 12
                                )
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              country.warheads.toString(), 
                              style: GoogleFonts.outfit(
                                color: Colors.white, 
                                fontWeight: FontWeight.bold, 
                                fontSize: 20
                              )
                            ),
                            Text(
                              "WARHEADS", 
                              style: GoogleFonts.outfit(
                                color: AppColors.primary, 
                                fontWeight: FontWeight.bold, 
                                fontSize: 8,
                                letterSpacing: 0.5
                              )
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
                  
                  // Expand/Collapse Button
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isNuclearExpanded = !_isNuclearExpanded;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isNuclearExpanded ? "COLLAPSE INTEL" : "VIEW FULL ARSENAL",
                            style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _isNuclearExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                            color: AppColors.primary,
                            size: 16,
                          )
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    "Estimates based on Federation of American Scientists (2024)",
                    style: GoogleFonts.outfit(color: Colors.white24, fontSize: 10, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
