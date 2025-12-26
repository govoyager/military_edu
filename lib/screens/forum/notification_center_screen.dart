import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/models/notification.dart';
import 'package:military_edu_app/services/notification_service.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/services/squad_service.dart' as import_squad_service;
import 'package:timeago/timeago.dart' as timeago;
import 'package:military_edu_app/models/forum_models.dart';
import 'package:military_edu_app/screens/forum/forum_thread_screen.dart';

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  State<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _notificationsEnabled = true;
  
  // Selection Mode State
  final Set<String> _selectedNotificationIds = {};
  final Set<int> _selectedHQUpdateIndices = {};
  
  // Stateful HQ Updates for local deletion
  final List<Map<String, dynamic>> _hqUpdates = [
    {
      "id": "hq_1",
      "title": "Squadron System Deployed",
      "date": DateTime.now().subtract(const Duration(hours: 2)),
      "body": "Commanders ranked 1LT+ can now form 10-man units. Check your profile to begin recruitment."
    },
    {
      "id": "hq_2",
      "title": "Visual Intel Support",
      "date": DateTime.now().subtract(const Duration(days: 2)),
      "body": "Forum posts now support high-resolution image attachments for better recon."
    },
    {
      "id": "hq_3",
      "title": "Security Patch 2.1",
      "date": DateTime.now().subtract(const Duration(days: 5)),
      "body": "Enhanced encryption for commander profiles and comms channels."
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadNotificationSettings();
  }

  Future<void> _loadNotificationSettings() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser != null) {
      final profile = await DatabaseService().getUserProfile(auth.currentUser!.uid);
      if (profile != null && mounted) {
        setState(() {
          _notificationsEnabled = profile.notificationsEnabled;
        });
      }
    }
  }

  Future<void> _toggleNotifications() async {
     final auth = Provider.of<AuthService>(context, listen: false);
     if (auth.currentUser == null) return;

     final newState = !_notificationsEnabled;
     setState(() => _notificationsEnabled = newState);

     // Update Profile
     final profile = await DatabaseService().getUserProfile(auth.currentUser!.uid);
     if (profile != null) {
       await DatabaseService().updateProfile(UserProfile(
         uid: profile.uid,
         email: profile.email,
         surname: profile.surname,
         photoUrl: profile.photoUrl,
         joinDate: profile.joinDate,
         postCount: profile.postCount,
         squadId: profile.squadId,
         notificationsEnabled: newState,
       ));
     }

     // Update Service
     NotificationService().notificationsEnabled = newState;

     if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(
           content: Text(newState ? "Tactical Alerts Enabled" : "Tactical Alerts Silenced"),
           backgroundColor: newState ? AppColors.primary : Colors.grey,
           duration: const Duration(seconds: 1),
         ),
       );
     }
  }

  bool get _isSelectionMode => _selectedNotificationIds.isNotEmpty || _selectedHQUpdateIndices.isNotEmpty;

  void _clearSelection() {
    setState(() {
      _selectedNotificationIds.clear();
      _selectedHQUpdateIndices.clear();
    });
  }

  Future<void> _deleteSelected(String? userId) async {
    final count = _selectedNotificationIds.length + _selectedHQUpdateIndices.length;
    
    // 1. Delete Comms
    if (_selectedNotificationIds.isNotEmpty && userId != null) {
      await NotificationService().deleteNotifications(userId, _selectedNotificationIds.toList());
    }

    // 2. Delete HQ Updates (Local state)
    if (_selectedHQUpdateIndices.isNotEmpty) {
      final indices = _selectedHQUpdateIndices.toList()..sort((a, b) => b.compareTo(a));
      setState(() {
        for (var index in indices) {
          _hqUpdates.removeAt(index);
        }
      });
    }

    _clearSelection();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("$count Intel Reports Purged"), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: _isSelectionMode ? AppColors.primary.withOpacity(0.2) : Colors.transparent,
        elevation: 0,
        leading: _isSelectionMode 
            ? IconButton(icon: const Icon(Icons.close), onPressed: _clearSelection)
            : null,
        title: _isSelectionMode 
            ? Text("${_selectedNotificationIds.length + _selectedHQUpdateIndices.length} SELECTED", style: GoogleFonts.outfit(fontWeight: FontWeight.bold))
            : Text("COMMAND CENTER", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              onPressed: () => _deleteSelected(user?.uid),
              tooltip: "Purge Intel",
            )
          else ...[
            IconButton(
              icon: Icon(
                _notificationsEnabled ? Icons.notifications_active : Icons.notifications_off_outlined,
                color: _notificationsEnabled ? AppColors.primary : Colors.white24,
              ),
              onPressed: _toggleNotifications,
              tooltip: "Toggle Tactical Alerts",
            ),
            const SizedBox(width: 8),
          ]
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.white38,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "HQ UPDATES"),
            Tab(text: "COMMS"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHQUpdates(),
          user != null ? _buildCommsList(user.uid) : const Center(child: Text("Authentication Required")),
        ],
      ),
    );
  }

  Widget _buildHQUpdates() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _hqUpdates.length,
      itemBuilder: (context, index) {
        final update = _hqUpdates[index];
        final isSelected = _selectedHQUpdateIndices.contains(index);

        return GestureDetector(
          onLongPress: () {
            setState(() {
              _selectedHQUpdateIndices.add(index);
            });
          },
          onTap: () {
            if (_isSelectionMode) {
              setState(() {
                if (isSelected) {
                  _selectedHQUpdateIndices.remove(index);
                } else {
                  _selectedHQUpdateIndices.add(index);
                }
              });
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.white10,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isSelected ? AppColors.primary : Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(update['title'] as String, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    Icon(Icons.system_security_update, color: isSelected ? AppColors.primary : Colors.white38, size: 16),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  update['body'] as String,
                  style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Text(
                  timeago.format(update['date'] as DateTime),
                  style: GoogleFonts.outfit(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommsList(String userId) {
    return StreamBuilder<List<AppNotification>>(
      stream: NotificationService().streamNotifications(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
           return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final notifications = snapshot.data ?? [];
        if (notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mark_email_read, size: 60, color: Colors.white12),
                const SizedBox(height: 16),
                Text("No New Communiques", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 16)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notif = notifications[index];
            return _buildNotificationCard(notif, userId);
          },
        );
      },
    );
  }

  Widget _buildNotificationCard(AppNotification notif, String userId) {
    final isInvite = notif.type == NotificationType.squadInvite;
    final isMention = notif.type == NotificationType.mention;
    final isSelected = _selectedNotificationIds.contains(notif.id);

    return GestureDetector(
      onLongPress: () {
        setState(() {
          _selectedNotificationIds.add(notif.id);
        });
      },
      onTap: () async {
        if (_isSelectionMode) {
          setState(() {
            if (isSelected) {
              _selectedNotificationIds.remove(notif.id);
            } else {
              _selectedNotificationIds.add(notif.id);
            }
          });
        } else if (isMention && notif.data != null && notif.data!['postId'] != null) {
          // Navigate to Post
          final postId = notif.data!['postId'];
          _navigateToThread(context, postId);
          
          // Auto Mark as Read
          if (!notif.isRead) {
            await NotificationService().markAsRead(userId, notif.id);
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.primary.withOpacity(0.1) 
              : (notif.isRead ? Colors.white.withOpacity(0.05) : AppColors.cardDark),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected 
                  ? AppColors.primary 
                  : (notif.isRead ? Colors.white12 : AppColors.primary.withOpacity(0.5))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isInvite ? Icons.group_add : (isMention ? Icons.alternate_email : Icons.notifications), 
                  color: (isSelected || !notif.isRead) ? AppColors.primary : Colors.white38, 
                  size: 20
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(notif.title, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                if (!notif.isRead && !isSelected)
                  Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
              ],
            ),
            const SizedBox(height: 8),
            Text(notif.message, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
            
            if (isInvite && notif.data != null && !notif.isRead && !isSelected) ...[ // Hide buttons if selection mode or read
               const SizedBox(height: 16),
               Row(
                 children: [
                   Expanded(
                     child: OutlinedButton(
                       onPressed: () async {
                         // Decline Logic
                         final profile = await DatabaseService().getUserProfile(userId);
                         if (profile != null) {
                            await NotificationService().respondToInvite(notif.data!['squadId'], profile.surname, false);
                         }
                         await NotificationService().markAsRead(userId, notif.id);
                       },
                       style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent)),
                       child: Text("Decline", style: GoogleFonts.outfit(color: Colors.redAccent)),
                     ),
                   ),
                   const SizedBox(width: 12),
                   Expanded(
                     child: ElevatedButton(
                       onPressed: () async {
                         // Accept Logic
                         final squadId = notif.data!['squadId'];
                         
                         // 1. Join Squad
                         final joinError = await import_squad_service.SquadService().joinSquad(squadId, userId);
  
                        if (joinError != null) {
                          if (mounted) {
                             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(joinError), backgroundColor: Colors.red));
                          }
                          return;
                        }
  
                         // 2. Notify Leader
                         final profile = await DatabaseService().getUserProfile(userId);
                         if (profile != null) {
                            await NotificationService().respondToInvite(squadId, profile.surname, true);
                         }
  
                         // 3. Mark as Read
                         await NotificationService().markAsRead(userId, notif.id);
                         
                         if (mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Welcome to the Squadron!")));
                         }
                       },
                       style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                       child: Text("Accept Unit", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                     ),
                   ),
                 ],
               ),
            ] else if (!notif.isRead && !isSelected) ...[
               const SizedBox(height: 8),
               Align(
                 alignment: Alignment.centerRight,
                 child: TextButton(
                   onPressed: () => NotificationService().markAsRead(userId, notif.id),
                   child: Text("Mark as Read", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                 ),
               ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToThread(BuildContext context, String postId) async {
    // 1. Show loading
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Retrieving Intel Report..."), duration: Duration(milliseconds: 500)),
    );

    // 2. Fetch Post
    try {
      final postDoc = await FirebaseFirestore.instance.collection('forum_posts').doc(postId).get();
      if (postDoc.exists) {
        final post = ForumPost.fromFirestore(postDoc);
        if (context.mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ForumThreadScreen(post: post)));
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Intel Report Missing or Purged")));
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to fetch report: $e")));
      }
    }
  }
}
