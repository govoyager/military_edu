import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/main.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/notification.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final DatabaseService _dbService = DatabaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // Added Firestore
  bool _notificationsEnabled = true;

  bool get notificationsEnabled => _notificationsEnabled;
  set notificationsEnabled(bool value) => _notificationsEnabled = value;

  Future<void> initialize(String userId, String email) async {
    // ... (Existing messaging init logic can stay or be redundant, keeping simplified here)
  }

  // Stream notifications for the user
  Stream<List<AppNotification>> streamNotifications(String userId) {
    print("📡 [NotificationService] Streaming notifications for $userId");
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
           print("📨 [NotificationService] Received validation update: ${snapshot.docs.length} alerts");
           return snapshot.docs
            .map((doc) => AppNotification.fromFirestore(doc.data(), doc.id))
            .toList();
        });
  }

  // Send a squad invite
  Future<void> sendSquadInvite(String targetUserId, String squadId, String squadName) async {
    print("📤 [NotificationService] Sending invite to $targetUserId for Squad $squadId");
    try {
      await _firestore.collection('users').doc(targetUserId).collection('notifications').add({
        'title': 'Squadron Recruitment',
        'message': 'You have been drafted to join $squadName.',
        'type': 'squadInvite',
        'data': {'squadId': squadId, 'squadName': squadName},
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      print("✅ [NotificationService] Invite sent successfully!");
    } catch (e) {
      print("❌ [NotificationService] Failed to send invite: $e");
      rethrow;
    }
  }

  // Respond to invite (Accept/Decline) - Notifies Squad Leader
  Future<void> respondToInvite(String squadId, String responderName, bool accepted) async {
    try {
       // 1. Fetch Squad to find Leader
       final squadDoc = await _firestore.collection('squads').doc(squadId).get();
       if (!squadDoc.exists) return;
       
       final leaderId = squadDoc.data()?['leaderId'] as String?;
       if (leaderId == null) return;

       // 2. Send Notification to Leader
       final title = accepted ? "Reinforcements Arrived" : "Recruitment Declined";
       final message = accepted 
           ? "$responderName has accepted your invitation and joined the squadron."
           : "$responderName has declined your invitation.";

       await _firestore.collection('users').doc(leaderId).collection('notifications').add({
         'title': title,
         'message': message,
         'type': 'systemUpdate', // Generic update for leader
         'data': {'squadId': squadId},
         'timestamp': FieldValue.serverTimestamp(),
         'isRead': false,
       });
    } catch (e) {
      print("❌ [NotificationService] Error sending response: $e");
    }
  }

  // Notify Squad Leader that a member has left
  Future<void> sendSquadLeaveNotification(String leaderId, String memberName, String squadName) async {
    try {
      await _firestore.collection('users').doc(leaderId).collection('notifications').add({
        'title': 'Squadron Departure',
        'message': '$memberName has left $squadName.',
        'type': 'systemUpdate',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("❌ [NotificationService] Error sending leave notification: $e");
    }
  }

  // Send a persistent notification for a forum mention/tag
  Future<void> sendForumTagNotification({
    required String targetUserId,
    required String senderName,
    required String postId,
    required String message,
  }) async {
    print("📤 [NotificationService] Sending mention to $targetUserId from $senderName");
    try {
      await _firestore.collection('users').doc(targetUserId).collection('notifications').add({
        'title': 'Tactical Mention',
        'message': '$senderName tagged you in an intel report.',
        'type': 'mention',
        'data': {'postId': postId, 'message': message},
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      print("✅ [NotificationService] Mention sent successfully!");
    } catch (e) {
      print("❌ [NotificationService] Failed to send mention: $e");
    }
  }

  // Mark notification as read
  Future<void> markAsRead(String userId, String notificationId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  // Delete a single notification
  Future<void> deleteNotification(String userId, String notificationId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .doc(notificationId)
        .delete();
  }

  // Delete multiple notifications in bulk
  Future<void> deleteNotifications(String userId, List<String> notificationIds) async {
    final batch = _firestore.batch();
    for (var id in notificationIds) {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(id);
      batch.delete(docRef);
    }
    await batch.commit();
  }

  /// Simulates a tactical notification for the forum.
  Future<void> showTacticalNotification({
    required String senderName,
    required String? machineName,
    required String message,
  }) async {
    if (!_notificationsEnabled) return;
    messengerKey.currentState?.showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardDark.withOpacity(0.95),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$senderName tagged ${machineName ?? 'Intel'}",
                      style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> sendSquadDisbandNotification(String userId, String squadName) async {
    try {
      await _firestore.collection('users').doc(userId).collection('notifications').add({
        'title': "Unit Disbanded",
        'message': "Command has officially disbanded $squadName.",
        'type': 'squad_disband',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("❌ [NotificationService] Error sending disband notification: $e");
    }
  }
}
