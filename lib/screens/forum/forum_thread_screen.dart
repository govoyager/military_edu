import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/forum_models.dart';
import 'package:military_edu_app/services/forum_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/screens/forum/commander_profile_sheet.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/utils/user_search_delegate.dart';

class ForumThreadScreen extends StatefulWidget {
  final ForumPost post;
  const ForumThreadScreen({super.key, required this.post});

  @override
  State<ForumThreadScreen> createState() => _ForumThreadScreenState();
}

class _ForumThreadScreenState extends State<ForumThreadScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  final ForumService _forumService = ForumService();
  final List<String> _taggedUserIds = [];

  @override
  void dispose() {
    _commentController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Text("THREAD", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ForumComment>>(
              stream: _forumService.getCommentsForPost(widget.post.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
                          const SizedBox(height: 16),
                          Text("COMMUNICATION ERROR", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(snapshot.error.toString(), textAlign: TextAlign.center, style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                }

                final comments = snapshot.data ?? [];
                
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length + 2, // Main post + divider + comments
                  itemBuilder: (context, index) {
                    if (index == 0) return _buildMainPost();
                    if (index == 1) return const Divider(color: Colors.white10);
                    
                    final comment = comments[index - 2];
                    return _buildCommentTile(comment);
                  },
                );
              },
            ),
          ),
          _buildReplyInput(),
        ],
      ),
    );
  }

  Widget _buildMainPost() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(radius: 20, key: ValueKey(widget.post.userAvatar), backgroundImage: CachedNetworkImageProvider(widget.post.userAvatar)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.post.userName, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                Text(DateFormat('h:mm a · MMM d, y').format(widget.post.timestamp), style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(widget.post.content, style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, height: 1.4)),
        if (widget.post.imageUrl != null) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CachedNetworkImage(
              imageUrl: widget.post.imageUrl!,
              height: 250,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: 250,
                color: Colors.white10,
                child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
              ),
              errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 40, color: Colors.white54),
            ),
          ),
        ],
        if (widget.post.taggedMachineName != null) ...[
          const SizedBox(height: 12),
          Text(
            "#${widget.post.taggedMachineName!.replaceAll(' ', '')}",
            style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ],
        const SizedBox(height: 16),
        const Divider(color: Colors.white10),
        Row(
          children: [
            Builder(
              builder: (context) {
                final userId = Provider.of<AuthService>(context, listen: false).currentUser?.uid;
                final isLiked = userId != null && widget.post.likedBy.contains(userId);
                
                return Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (userId != null) {
                          _forumService.likePost(widget.post.id, userId);
                        }
                      },
                      child: Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        color: isLiked ? Colors.red : Colors.white70,
                        size: 20
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text("${widget.post.likes} Likes", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                );
              }
            ),
            const SizedBox(width: 16),
            Text("${widget.post.replyCount} Replies", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.share_outlined, size: 20, color: Colors.white70),
              onPressed: () {
                final shareText = "TACTICAL INTEL 🛡️\n\nCommander ${widget.post.userName} ${widget.post.taggedMachineName != null ? 'tagged #${widget.post.taggedMachineName!.replaceAll(' ', '')}' : 'shared intel'}:\n\n\"${widget.post.content}\"\n\nJoin the conversation on Defense Wiki!";
                Share.share(shareText);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCommentTile(ForumComment comment) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 16, key: ValueKey(comment.userAvatar), backgroundImage: CachedNetworkImageProvider(comment.userAvatar)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(comment.userName, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(width: 8),
                    Text(_formatRelative(comment.timestamp), style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                    const Spacer(),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white38, size: 16),
                      color: AppColors.cardDark,
                      onSelected: (value) {
                         if (value == 'view_profile') {
                           showModalBottomSheet(
                             context: context,
                             backgroundColor: Colors.transparent,
                             isScrollControlled: true,
                             builder: (context) => CommanderProfileSheet(
                               userId: comment.userId,
                               userName: comment.userName,
                               userAvatar: comment.userAvatar,
                             ),
                           );
                         } else if (value == 'edit') {
                           _showEditCommentDialog(comment);
                         }
                      },
                      itemBuilder: (context) {
                        final auth = Provider.of<AuthService>(context, listen: false);
                        final isAuthor = auth.currentUser?.uid == comment.userId;
                        final isEditable = isAuthor && DateTime.now().difference(comment.timestamp).inHours < 1;

                        return [
                          PopupMenuItem(
                            value: 'view_profile',
                            child: Row(
                              children: [
                                const Icon(Icons.person_search, color: Colors.white, size: 16),
                                const SizedBox(width: 8),
                                Text("View Profile", style: GoogleFonts.outfit(color: Colors.white, fontSize: 14)),
                              ],
                            ),
                          ),
                          if (isEditable)
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  const Icon(Icons.edit_note, color: AppColors.primary, size: 16),
                                  const SizedBox(width: 8),
                                  Text("Edit Intel (1h)", style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 14)),
                                ],
                              ),
                            ),
                        ];
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(comment.content, style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.9), fontSize: 14)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Builder(
                      builder: (context) {
                        final userId = Provider.of<AuthService>(context, listen: false).currentUser?.uid;
                        final isLiked = userId != null && comment.likedBy.contains(userId);
                        return Row(
                          children: [
                            IconButton(
                              icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, size: 16),
                              color: isLiked ? Colors.red : Colors.white38,
                              onPressed: () {
                                if (userId != null) {
                                  _forumService.likeComment(comment.id, userId);
                                }
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            const SizedBox(width: 4),
                            if (comment.likes > 0)
                              Text("${comment.likes}", style: GoogleFonts.outfit(color: isLiked ? Colors.red : Colors.white38, fontSize: 12)),
                          ]
                        );
                      }
                    ),
                    const SizedBox(width: 20),
                    IconButton(
                      icon: const Icon(Icons.reply_outlined, size: 16),
                      color: Colors.white38,
                      onPressed: () {
                        _commentController.text = "@${comment.userName} ";
                        _replyFocusNode.requestFocus();
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 20),
                    IconButton(
                      icon: const Icon(Icons.share_outlined, size: 16),
                      color: Colors.white38,
                      onPressed: () {
                        final shareText = "TACTICAL REPLY 🛡️\n\nCommander ${comment.userName} on #${widget.post.taggedMachineName?.replaceAll(' ', '') ?? 'Intel'}:\n\n\"${comment.content}\"\n\nJoin the discussion on Defense Wiki!";
                        Share.share(shareText);
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyInput() {
    return Container(
      padding: EdgeInsets.only(left: 16, right: 16, bottom: MediaQuery.of(context).padding.bottom + 10, top: 10),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.alternate_email_rounded, color: Colors.white54),
            onPressed: () async {
              final user = await showSearch<UserProfile?>(
                context: context,
                delegate: UserSearchDelegate(),
              );
              if (user != null) {
                if (!_taggedUserIds.contains(user.uid)) {
                  _taggedUserIds.add(user.uid);
                }
                final currentText = _commentController.text;
                _commentController.text = "$currentText @${user.surname} ";
                _replyFocusNode.requestFocus();
              }
            },
          ),
          Expanded(
            child: TextField(
              controller: _commentController,
              focusNode: _replyFocusNode,
              style: GoogleFonts.outfit(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Post your reply",
                hintStyle: GoogleFonts.outfit(color: Colors.white30),
                border: InputBorder.none,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _submitComment(),
            child: Text("Reply", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showEditCommentDialog(ForumComment comment) {
    final editController = TextEditingController(text: comment.content);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text("Edit Intel", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: editController,
          style: GoogleFonts.outfit(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Update your report...",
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
                await _forumService.editComment(comment.id, editController.text.trim());
                if (mounted) Navigator.pop(context);
              }
            },
            child: Text("Save", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;
    
    final auth = Provider.of<AuthService>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) return;

    // Fetch real profile for up-to-date photo/name
    final profile = await DatabaseService().getProfile(user.uid).first;
    
    final comment = ForumComment(
      id: '',
      postId: widget.post.id,
      userId: user.uid,
      userName: profile.surname, // Use actual profile surname
      userAvatar: profile.photoUrl, // Use actual profile photo
      content: _commentController.text.trim(),
      timestamp: DateTime.now(),
      taggedUserIds: List.from(_taggedUserIds),
    );
    await _forumService.addComment(comment);
    _commentController.clear();
    _taggedUserIds.clear();
  }

  String _formatRelative(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return "${diff.inMinutes}m";
    if (diff.inHours < 24) return "${diff.inHours}h";
    return DateFormat('MMM d').format(date);
  }
}
