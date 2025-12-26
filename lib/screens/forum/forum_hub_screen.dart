import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/forum_models.dart';
import 'package:military_edu_app/services/forum_service.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/services/notification_service.dart';
import 'package:military_edu_app/screens/forum/forum_thread_screen.dart';
import 'package:military_edu_app/screens/home/weapon_search_delegate.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/screens/forum/commander_profile_sheet.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:military_edu_app/services/storage_service.dart';
import 'package:military_edu_app/utils/user_search_delegate.dart';

class ForumHubScreen extends StatefulWidget {
  const ForumHubScreen({super.key});

  @override
  State<ForumHubScreen> createState() => _ForumHubScreenState();
}
class _ForumHubScreenState extends State<ForumHubScreen> {
  @override
  void initState() {
    super.initState();
  }

  String _searchQuery = "";
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final forumService = ForumService();
    final user = Provider.of<AuthService>(context).currentUser;

    return StreamBuilder<UserProfile>(
      stream: DatabaseService().getProfile(user?.uid ?? ''),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data;

        return Scaffold(
          backgroundColor: AppColors.backgroundDark,
          appBar: AppBar(
            title: _isSearching 
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: GoogleFonts.outfit(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Search intel, commanders...",
                    hintStyle: GoogleFonts.outfit(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                  onChanged: (val) {
                    setState(() => _searchQuery = val.toLowerCase());
                  },
                )
              : Text("TACTICAL FORUM", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            centerTitle: true,
            actions: [
               IconButton(
                icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) {
                      _searchQuery = "";
                      _searchController.clear();
                    }
                  });
                },
              ),
            ],
          ),
          body: StreamBuilder<List<ForumPost>>(
            stream: forumService.getRecentPosts(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return _buildEmptyState();
              }

              final allPosts = snapshot.data!;
              final posts = _searchQuery.isEmpty 
                  ? allPosts 
                  : allPosts.where((p) => 
                      p.content.toLowerCase().contains(_searchQuery) ||
                      p.userName.toLowerCase().contains(_searchQuery) ||
                      (p.taggedMachineName?.toLowerCase().contains(_searchQuery) ?? false)
                    ).toList();

              if (posts.isEmpty) {
                 return const Center(child: Text("No intel found matching parameters.", style: TextStyle(color: Colors.white54)));
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: posts.length,
                separatorBuilder: (context, index) => Divider(color: Colors.white.withOpacity(0.05), height: 32),
                itemBuilder: (context, index) {
                  return _ForumPostCard(post: posts[index]);
                },
              );
            },
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showCreatePostSheet(context, profile),
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.add_comment_rounded, color: Colors.white),
          ),
        );
      }
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.forum_outlined, size: 80, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          Text(
            "The front lines are quiet...",
            style: GoogleFonts.outfit(color: Colors.white54, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            "Start a conversation about a machine!",
            style: GoogleFonts.outfit(color: Colors.white30, fontSize: 14),
          ),
        ],
      ),
    );
  }

  void _showCreatePostSheet(BuildContext context, UserProfile? profile) {
    Weapon? selectedWeapon;
    File? selectedImage;
    bool isUploading = false;
    final List<String> taggedUserIds = [];
    final contentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: AppColors.backgroundDark,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("POST NEW INTEL", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  IconButton(icon: const Icon(Icons.close, color: Colors.white54), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const Divider(color: Colors.white10),
              const SizedBox(height: 16),
              // Tag Machine Button
              GestureDetector(
                onTap: () async {
                  final allWeapons = await DatabaseService().getAllMachines();
                  if (!context.mounted) return;
                  final weapon = await showSearch<Weapon?>(
                    context: context,
                    delegate: WeaponSearchDelegate(weapons: allWeapons),
                  );
                  if (weapon != null) {
                    setModalState(() => selectedWeapon = weapon);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selectedWeapon != null ? AppColors.primary : Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.sell_outlined, color: selectedWeapon != null ? AppColors.primary : Colors.white54, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        selectedWeapon != null ? "Tagged: ${selectedWeapon!.name}" : "Tag a specific Machine...",
                        style: GoogleFonts.outfit(color: selectedWeapon != null ? Colors.white : Colors.white54, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Tag Commander Button
              GestureDetector(
                onTap: () async {
                  final user = await showSearch<UserProfile?>(
                    context: context,
                    delegate: UserSearchDelegate(),
                  );
                  if (user != null) {
                    if (!taggedUserIds.contains(user.uid)) {
                      taggedUserIds.add(user.uid);
                    }
                    final currentText = contentController.text;
                    final newText = "$currentText @${user.surname} ";
                    contentController.value = TextEditingValue(
                      text: newText,
                      selection: TextSelection.collapsed(offset: newText.length),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_add_alt_1, color: Colors.white54, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        "Tag a Commander",
                        style: GoogleFonts.outfit(color: Colors.white54, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
               // Attach Image Button
              GestureDetector(
                onTap: () async {
                  final picker = ImagePicker();
                  final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                  if (pickedFile != null) {
                    setModalState(() => selectedImage = File(pickedFile.path));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selectedImage != null ? AppColors.primary : Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, color: selectedImage != null ? AppColors.primary : Colors.white54, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        selectedImage != null ? "Image Attached" : "Attach Visual Intel",
                        style: GoogleFonts.outfit(color: selectedImage != null ? Colors.white : Colors.white54, fontWeight: FontWeight.w600),
                      ),
                      if (selectedImage != null) ...[
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white54, size: 16),
                          onPressed: () => setModalState(() => selectedImage = null),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        )
                      ]
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
               // Image Preview
              if (selectedImage != null)
                Container(
                  height: 150,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: FileImage(selectedImage!),
                      fit: BoxFit.cover,
                    ),
                    border: Border.all(color: Colors.white12),
                  ),
                ),
              
              Expanded(
                child: TextField(
                  controller: contentController,
                  maxLines: 10,
                  autofocus: true,
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: "What's happening in the field?",
                    hintStyle: GoogleFonts.outfit(color: Colors.white24),
                    border: InputBorder.none,
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                   onPressed: isUploading ? null : () async {
                      if (contentController.text.trim().isEmpty && selectedImage == null) return;
                      
                      setModalState(() => isUploading = true);

                      final auth = Provider.of<AuthService>(context, listen: false);
                      final currentUser = auth.currentUser;
                      final userName = profile?.surname ?? currentUser?.email?.split('@')[0] ?? 'Commander';
                      final userAvatar = profile?.photoUrl ?? 'https://i.pravatar.cc/150?img=11';

                      String? uploadedImageUrl;
                      if (selectedImage != null) {
                        uploadedImageUrl = await StorageService().uploadForumImage(selectedImage!);
                      }

                      final post = ForumPost(
                        id: '',
                        userId: currentUser?.uid ?? 'anon',
                        userName: userName,
                        userAvatar: userAvatar,
                        content: contentController.text.trim(),
                        imageUrl: uploadedImageUrl,
                        taggedMachineId: selectedWeapon?.id,
                        taggedMachineName: selectedWeapon?.name,
                        timestamp: DateTime.now(),
                        taggedUserIds: taggedUserIds,
                      );
                      await ForumService().createPost(post);
                      if (context.mounted) Navigator.pop(context);
                   },
                   style: ElevatedButton.styleFrom(
                      backgroundColor: isUploading ? Colors.grey : AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                   ),
                   child: isUploading 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : Text("Launch Post", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _ForumPostCard extends StatelessWidget {
  final ForumPost post;
  const _ForumPostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ForumThreadScreen(post: post)));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  key: ValueKey(post.userAvatar),
                  radius: 24,
                  backgroundImage: CachedNetworkImageProvider(post.userAvatar),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            post.userName,
                            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.verified, color: AppColors.primary, size: 14),
                          const Spacer(),
                          Text(
                            _formatTimestamp(post.timestamp),
                            style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12),
                          ),
                          // Moderation Menu
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: Colors.white38, size: 18),
                            color: AppColors.cardDark,
                            onSelected: (value) async {
                              if (value == 'view_profile') {
                                showModalBottomSheet(
                                  context: context,
                                  backgroundColor: Colors.transparent,
                                  isScrollControlled: true,
                                  builder: (context) => CommanderProfileSheet(
                                    userId: post.userId,
                                    userName: post.userName,
                                    userAvatar: post.userAvatar,
                                  ),
                                );
                              } else if (value == 'delete') {
                                await ForumService().deletePost(post.id);
                              } else if (value == 'edit') {
                                _showEditPostDialog(context);
                              }
                            },
                            itemBuilder: (context) {
                              final auth = Provider.of<AuthService>(context, listen: false);
                              final isAuthor = auth.currentUser?.uid == post.userId;
                              final postAge = DateTime.now().difference(post.timestamp);
                              final isDeletable = isAuthor && postAge.inHours < 2;
                              final isEditable = isAuthor && postAge.inHours < 1;

                              return [
                                if (isEditable)
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.edit_note, color: AppColors.primary, size: 18),
                                        const SizedBox(width: 12),
                                        Text("Edit Intel (1h)", style: GoogleFonts.outfit(color: AppColors.primary)),
                                      ],
                                    ),
                                  ),
                                if (isDeletable)
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                        const SizedBox(width: 12),
                                        Text("Delete Intel (2h)", style: GoogleFonts.outfit(color: Colors.redAccent)),
                                      ],
                                    ),
                                  ),
                                PopupMenuItem(
                                  value: 'view_profile',
                                  child: Row(
                                    children: [
                                      const Icon(Icons.person_search, color: Colors.white, size: 18),
                                      const SizedBox(width: 12),
                                      Text("View Profile", style: GoogleFonts.outfit(color: Colors.white)),
                                    ],
                                  ),
                                ),
                              ];
                            },
                          ),
                        ],
                      ),
                      if (post.taggedMachineName != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                          ),
                          child: Text(
                            "Tagging: ${post.taggedMachineName}",
                            style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        post.content,
                        style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.9), fontSize: 15, height: 1.4),
                      ),
                      if (post.imageUrl != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: post.imageUrl!,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              height: 180,
                              color: Colors.white10,
                              child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
                            ),
                            errorWidget: (context, url, error) => const Icon(Icons.broken_image, color: Colors.white54),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildActionBar(context),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditPostDialog(BuildContext context) {
    final editController = TextEditingController(text: post.content);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text("Edit Intel Report", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: editController,
          maxLines: 5,
          style: GoogleFonts.outfit(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Update your intel...",
            hintStyle: GoogleFonts.outfit(color: Colors.white24),
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel", style: GoogleFonts.outfit(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              if (editController.text.trim().isNotEmpty) {
                await ForumService().editPost(post.id, editController.text.trim());
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text("Save Update", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ActionItem(icon: Icons.chat_bubble_outline, count: post.replyCount, color: Colors.blue),
        GestureDetector(
          onTap: () {
            final userId = Provider.of<AuthService>(context, listen: false).currentUser?.uid;
            if (userId != null) {
              ForumService().likePost(post.id, userId);
            }
          },
          child: Builder(
            builder: (context) {
              final userId = Provider.of<AuthService>(context, listen: false).currentUser?.uid;
              final isLiked = userId != null && post.likedBy.contains(userId);
              return _ActionItem(
                icon: isLiked ? Icons.favorite : Icons.favorite_border, 
                count: post.likes, 
                color: isLiked ? Colors.red : Colors.white54
              );
            }
          ),
        ),
        GestureDetector(
          onTap: () {
            final shareText = "TACTICAL INTEL 🛡️\n\nCommander ${post.userName} ${post.taggedMachineName != null ? 'tagged #${post.taggedMachineName!.replaceAll(' ', '')}' : 'shared intel'}:\n\n\"${post.content}\"\n\nJoin the conversation on Defense Wiki!";
            Share.share(shareText);
          },
          child: const _ActionItem(icon: Icons.share_outlined, count: 0, color: Colors.white54),
        ),
      ],
    );
  }

  String _formatTimestamp(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return "${diff.inMinutes}m";
    if (diff.inHours < 24) return "${diff.inHours}h";
    return DateFormat('MMM d').format(date);
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final int count;
  final Color color;
  const _ActionItem({required this.icon, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 4),
        if (count > 0)
          Text(
            count.toString(),
            style: GoogleFonts.outfit(color: color, fontSize: 12),
          ),
      ],
    );
  }
}
