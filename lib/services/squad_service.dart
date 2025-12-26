import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:military_edu_app/models/squad.dart';
import 'package:military_edu_app/models/user_profile.dart';

import 'package:military_edu_app/services/notification_service.dart';

class SquadService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Create a new Squad (Requires 1LT+ & 80 Bullets & No Cooldown)
  Future<String?> createSquad(String userId, String squadName) async {
    try {
      // 1. Verify User Rank & Status
      final userDoc = await _db.collection('users').doc(userId).get();
      final user = UserProfile.fromFirestore(userDoc);
      
      // Rank Check
      final rankIndex = user.rankIndex;
      if (rankIndex < 1) {
        return "Must be First Lieutenant or higher to form a squad.";
      }

      if (user.squadId != null) {
        return "You are already in a squad.";
      }

      // Check Cooldown (3 Days)
      if (user.lastSquadDeletionDate != null) {
        final daysSinceDeletion = DateTime.now().difference(user.lastSquadDeletionDate!).inDays;
        if (daysSinceDeletion < 3) {
          final remaining = 3 - daysSinceDeletion;
          return "Deployment Cooldown Active. Wait $remaining more day(s).";
        }
      }

      // Check Funds
      const cost = 80;
      if (user.bullets < cost) {
        return "Insufficient Funds. Need $cost Rounds.";
      }

      // 2. Create Squad Document
      final squadRef = _db.collection('squads').doc();
      final squad = Squad(
        id: squadRef.id,
        name: squadName,
        leaderId: userId,
        memberIds: [userId],
        createdAt: DateTime.now(),
        squadPower: rankIndex + 1, // Initial Power
      );

      await squadRef.set(squad.toMap());

      // 3. Update User Profile (Join Squad + Deduct Cost + Set Role)
      await _db.collection('users').doc(userId).update({
        'squadId': squadRef.id,
        'role': 'squad_leader',
        'bullets': FieldValue.increment(-cost),
      });

      return null; // Success
    } catch (e) {
      print("❌ [SquadService] Error creating squad: $e");
      return "Failed to establish squadron.";
    }
  }

  // Emergency Repair: Pay 250 Rounds to clear cooldown
  Future<String?> repairSquadron(String userId) async {
    try {
      final userDoc = await _db.collection('users').doc(userId).get();
      final user = UserProfile.fromFirestore(userDoc);
      
      const repairCost = 250;
      if (user.bullets < repairCost) {
        return "Insufficient Funds. Need $repairCost Rounds for repair.";
      }

      await _db.collection('users').doc(userId).update({
        'bullets': FieldValue.increment(-repairCost),
        'lastSquadDeletionDate': FieldValue.delete(), // Clear Cooldown
      });

      return null;
    } catch (e) {
      print("❌ [SquadService] Error repairing squad: $e");
      return "Repair failed.";
    }
  }

  // Delete/Disband Squad
  Future<void> deleteSquad(String squadId, String leaderId) async {
    try {
      final squadDoc = await _db.collection('squads').doc(squadId).get();
      if (!squadDoc.exists) return;

      final squad = Squad.fromFirestore(squadDoc);
      
      // Only leader can disband (double check)
      if (squad.leaderId != leaderId) return;

      // 1. Notify and remove all members
      for (final memberId in squad.memberIds) {
        // Remove squadId from user profile and reset role
        // If it's the leader, we also stamp the deletion date later
        await _db.collection('users').doc(memberId).update({
          'squadId': FieldValue.delete(),
          'role': 'user',
        });

        // Send Notification
        await NotificationService().sendSquadDisbandNotification(
          memberId, 
          squad.name
        );
      }

      // 2. Delete Squad Document
      await _db.collection('squads').doc(squadId).delete();

      // 3. Update Leader's Cooldown
      await _db.collection('users').doc(leaderId).update({
        'lastSquadDeletionDate': Timestamp.fromDate(DateTime.now()),
      });

    } catch (e) {
      print("❌ [SquadService] Error deleting squad: $e");
    }
  }

  // Get Squad by ID
  Stream<Squad?> streamSquad(String squadId) {
    return _db.collection('squads').doc(squadId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Squad.fromFirestore(doc);
    });
  }

  // Get Squad Members Details
  Future<List<UserProfile>> getSquadMembers(List<String> memberIds) async {
    if (memberIds.isEmpty) return [];
    
    // Firestore 'where-in' limit is 10, which matches our squad size perfectly.
    final snapshot = await _db.collection('users')
        .where(FieldPath.documentId, whereIn: memberIds)
        .get();

    return snapshot.docs.map((doc) => UserProfile.fromFirestore(doc)).toList();
  }

  Future<String?> joinSquad(String squadId, String userId) async {
    try {
      final squadDoc = await _db.collection('squads').doc(squadId).get();
      if (!squadDoc.exists) return "Squadron disbanded or not found.";

      final squad = Squad.fromFirestore(squadDoc);
      if (squad.memberIds.contains(userId)) return "You are already in this squad.";
      if (squad.memberIds.length >= 10) return "Squadron is at full capacity.";

      await _db.collection('squads').doc(squadId).update({
        'memberIds': FieldValue.arrayUnion([userId])
      });

      await _db.collection('users').doc(userId).update({
        'squadId': squadId
      });
      
      await updateSquadPower(squadId);

      return null;
    } catch (e) {
      print("❌ [SquadService] Error joining squad: $e");
      return "Failed to join squadron.";
    }
  }

  Future<void> leaveSquad(String squadId, String userId) async {
    try {
      final squadDoc = await _db.collection('squads').doc(squadId).get();
      if (!squadDoc.exists) return;

      final squad = Squad.fromFirestore(squadDoc);
      final leaderId = squad.leaderId;

      // Notify Leader if the leaver is NOT the leader (and leader exists)
      if (leaderId.isNotEmpty && leaderId != userId) {
        final userDoc = await _db.collection('users').doc(userId).get();
        if (userDoc.exists) {
          final userProfile = UserProfile.fromFirestore(userDoc);
          await NotificationService().sendSquadLeaveNotification(leaderId, userProfile.surname, squad.name);
        }
      }

      await _db.collection('squads').doc(squadId).update({
        'memberIds': FieldValue.arrayRemove([userId])
      });
      await _db.collection('users').doc(userId).update({
        'squadId': FieldValue.delete()
      });
      
      await updateSquadPower(squadId);
      
    } catch (e) {
      print("❌ [SquadService] Error leaving squad: $e");
    }
  }
  
  // Calculate and Update Squad Power
  Future<void> updateSquadPower(String squadId) async {
    try {
      final squadDoc = await _db.collection('squads').doc(squadId).get();
      if (!squadDoc.exists) return;
      
      final squad = Squad.fromFirestore(squadDoc);
      // Fetch fresh member data (to get ranks)
      final members = await getSquadMembers(squad.memberIds);
      
      int totalPower = 0;
      for (var m in members) {
        // Formula: Sum of all member ranks + 1 (Rank 0 = 1 Power)
        totalPower += (m.rankIndex + 1);
      }
      
      await _db.collection('squads').doc(squadId).update({
        'squadPower': totalPower
      });
      print("⚡ [Squad] Updated Power for $squadId: $totalPower");
    } catch (e) {
      print("❌ [Squad] Error updating power: $e");
    }
  }
}
