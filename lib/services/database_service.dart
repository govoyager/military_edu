import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/models/squad.dart';
import 'package:military_edu_app/models/tournament.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Profile Management ---

  Future<UserProfile?> getUserProfile(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    if (!doc.exists) return null;
    return UserProfile.fromFirestore(doc);
  }

  Stream<UserProfile> getProfile(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        return UserProfile(
          uid: userId,
          email: '',
          surname: 'Commander',
          photoUrl: 'https://i.pravatar.cc/150?img=11',
          joinDate: DateTime.now(),
        );
      }
      return UserProfile.fromFirestore(doc);
    });
  }

  Future<void> updateProfile(UserProfile profile) async {
    print("💾 [Database] Saving Profile for ${profile.uid} (Photo: ${profile.photoUrl})");
    await _db.collection('users').doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
    
    // Sync changes to historical forum posts/comments
    await _syncUserIdentityToForum(profile.uid, profile.surname, profile.photoUrl);
    
    print("✅ [Database] Profile Saved & Synced Successfully!");
  }

  Future<void> _syncUserIdentityToForum(String userId, String newName, String newPhoto) async {
    print("🔄 [Database] Syncing identity to Forum history...");
    try {
      // 1. Fetch all documents first
      final posts = await _db.collection('forum_posts').where('userId', isEqualTo: userId).get();
      final comments = await _db.collection('forum_comments').where('userId', isEqualTo: userId).get();
      
      final allDocs = [...posts.docs, ...comments.docs];
      
      if (allDocs.isEmpty) {
         print("✅ [Database] No forum history to sync for $userId");
         return;
      }

      // 2. Process in chunks of 500 (Firestore batch limit)
      const int batchSize = 500;
      for (var i = 0; i < allDocs.length; i += batchSize) {
        final batch = _db.batch();
        final end = (i + batchSize < allDocs.length) ? i + batchSize : allDocs.length;
        final chunk = allDocs.sublist(i, end);
        
        for (var doc in chunk) {
          batch.update(doc.reference, {
            'userName': newName,
            'userAvatar': newPhoto,
          });
        }
        
        await batch.commit();
        print("✅ [Database] Synced batch ${i ~/ batchSize + 1} (${chunk.length} items)");
      }
      
      print("✅ [Database] Full Forum history sync complete for $userId");
    } catch (e) {
      print("⚠️ [Database] Error syncing forum history: $e");
    }
  }

  // Add Favorite
  Future<void> addFavorite(String userId, Weapon weapon) async {
    await _db.collection('users').doc(userId).collection('favorites').doc(weapon.id).set({
      'addedAt': Timestamp.now(),
      'name': weapon.name,
      'imageUrl': weapon.imageUrl,
      'role': weapon.role,
      'type': weapon.type,
      'country': weapon.country,
    });
  }

  // Remove Favorite
  Future<void> removeFavorite(String userId, String weaponId) async {
    await _db.collection('users').doc(userId).collection('favorites').doc(weaponId).delete();
  }

  // Check if Favorite
  Stream<bool> isFavorite(String userId, String weaponId) {
    return _db.collection('users').doc(userId).collection('favorites').doc(weaponId)
        .snapshots()
        .map((snapshot) => snapshot.exists);
  }
  
  // Get All Favorite Weapons (mapped from simple data in subcollection)
  Stream<List<Weapon>> getFavoriteWeapons(String userId) {
      return _db.collection('users').doc(userId).collection('favorites')
      .orderBy('addedAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map<Weapon>((doc) {
        final data = doc.data();
        return Weapon(
          id: doc.id,
          name: data['name'] ?? 'Unknown',
          type: data['type'] ?? 'Machines',
          description: '', // Not needed for list
          imageUrl: data['imageUrl'] ?? '',
          country: data['country'] ?? '',
          role: data['role'] ?? '',
          specs: {}, // Not needed for list view
        );
      }).toList());
  }

  // Admin: Upload Dummy Data to 'machines' collection
  Future<void> uploadDummyData(List<Weapon> weapons) async {
    final collection = _db.collection('machines');
    
    // 1. Delete all existing documents in chunks of 500
    var snapshots = await collection.get();
    for (var i = 0; i < snapshots.docs.length; i += 500) {
      final batch = _db.batch();
      final chunk = snapshots.docs.sublist(i, i + 500 > snapshots.docs.length ? snapshots.docs.length : i + 500);
      for (var doc in chunk) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    // 2. Add new documents in chunks of 500
    for (var i = 0; i < weapons.length; i += 500) {
      final batch = _db.batch();
      final chunk = weapons.sublist(i, i + 500 > weapons.length ? weapons.length : i + 500);
      for (var weapon in chunk) {
        final docRef = collection.doc(weapon.id);
        batch.set(docRef, weapon.toMap());
      }
      await batch.commit();
    }
    
    print("Reset 'machines' collection and uploaded ${weapons.length} items.");
  }

  // Get Weapons by Category
  Stream<List<Weapon>> getWeapons(String category) {
    return _db.collection('machines')
        .where('type', isEqualTo: category)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Weapon.fromMap(doc.data(), doc.id)).toList());
  }

  // Get all machines once
  Future<List<Weapon>> getAllMachines() async {
    final snapshot = await _db.collection('machines').get();
    return snapshot.docs.map((doc) => Weapon.fromMap(doc.data(), doc.id)).toList();
  }
  // Save User Data (Email and FCM Token)
  // Save User Data (Email and FCM Token)
  // Save User Data (Email and FCM Token)
  Future<void> saveUserData(String userId, String email, String? token, {String? username, String? role}) async {
    try {
      final doc = await _db.collection('users').doc(userId).get();
      
      Map<String, dynamic> data = {
        'email': email,
        'fcmToken': token,
        'lastActive': Timestamp.now(),
      };

      if (!doc.exists) {
        String finalUsername = username ?? email.split('@')[0];
        // Auto-handle uniqueness if username is provided (which it always is now)
        if (username != null) {
           int suffix = 1;
           String candidate = finalUsername;
           // Simple loop to find unique name. 
           // NOTE: In high concurrency this is naive, but fine for now.
           while (await isUsernameTaken(candidate)) {
             candidate = "$finalUsername$suffix";
             suffix++;
             if (suffix > 9999) break; // Safety break
           }
           finalUsername = candidate;
           await reserveUsername(finalUsername, userId);
        }

        data['joinDate'] = FieldValue.serverTimestamp();
        data['postCount'] = 0;
        data['surname'] = finalUsername;
        data['photoUrl'] = 'https://i.pravatar.cc/150?img=11';
        data['notificationsEnabled'] = true;
        data['role'] = role ?? 'recruit'; 
        data['userType'] = 'normal'; // Explicitly set user type for Admin logic 
        
        // Initialize Passive Income Timer from creation moment
        data['lastRechargeTime'] = FieldValue.serverTimestamp();
        
        print("🆕 [Database] Initializing new Commander Profile for $userId (Callsign: $finalUsername)");
      } else {
        print("📋 [Database] Updating existing Commander Profile for $userId");
      }

      await _db.collection('users').doc(userId).set(data, SetOptions(merge: true));
    } catch (e) {
      print("❌ [Database] Error saving user data: $e");
    }
  }

  // --- Username Management ---

  Future<bool> isUsernameTaken(String username) async {
    final doc = await _db.collection('usernames').doc(username.trim().toLowerCase()).get();
    return doc.exists;
  }

  Future<void> reserveUsername(String username, String uid) async {
    // Store as lowercase for case-insensitive uniqueness
    await _db.collection('usernames').doc(username.trim().toLowerCase()).set({
      'uid': uid,
      'original': username.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
  
  Future<void> releaseUsername(String username) async {
    await _db.collection('usernames').doc(username.trim().toLowerCase()).delete();
  }

  // Safe Username Update (Check uniqueness -> Release Old -> Reserve New -> Update Profile)
  Future<void> updateUsername(String uid, String oldName, String newName) async {
    final lowerNew = newName.trim().toLowerCase();
    final lowerOld = oldName.trim().toLowerCase();
    
    if (lowerNew == lowerOld) return; // No change

    // 1. Check Availability
    final isTaken = await isUsernameTaken(newName);
    if (isTaken) {
      throw Exception("Callsign '$newName' is already taken.");
    }

    // 2. Execute Updates
    // Ideally in a batch or transaction, but simplified here for separate collections
    try {
       // Reserve NEW
       await reserveUsername(newName, uid);
       
       // Release OLD
       await releaseUsername(oldName);
       
       // Update Profile
       await updateUserFields(uid, {'surname': newName.trim()});
       
       // Trigger Forum Sync (Best effort)
       await _syncUserIdentityToForum(uid, newName.trim(), ''); // Photo empty means don't update photo
       
    } catch (e) {
      // Rollback? Only if reservation failed. 
      print("⚠️ [Database] Error updating username: $e");
      throw e;
    }
  }


  // --- Squad Management ---

  // Search Squads
  Stream<List<Squad>> searchSquads(String query) {
    Query collection = _db.collection('squads');
    if (query.isNotEmpty) {
      collection = collection
          .where('name', isGreaterThanOrEqualTo: query)
          .where('name', isLessThan: query + 'z');
    }
    return collection.snapshots().map((snapshot) => 
      snapshot.docs.map((doc) => Squad.fromFirestore(doc)).toList()
    );
  }

  // Request to Join Squad
  Future<void> requestJoinSquad(String squadId, UserProfile user) async {
    final request = SquadRequest(
      userId: user.uid,
      userName: user.surname,
      userAvatar: user.photoUrl,
      timestamp: DateTime.now(),
    );
    
    await _db
        .collection('squads')
        .doc(squadId)
        .collection('requests')
        .doc(user.uid)
        .set(request.toMap());
  }

  // Cancel Join Request
  Future<void> cancelJoinRequest(String squadId, String userId) async {
    await _db
        .collection('squads')
        .doc(squadId)
        .collection('requests')
        .doc(userId)
        .delete();
  }

  // Check Pending Request
  Stream<bool> hasPendingRequest(String squadId, String userId) {
    return _db
        .collection('squads')
        .doc(squadId)
        .collection('requests')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // Join Squad Request
    Future<List<UserProfile>> searchUsers(String query) async {
    if (query.isEmpty) return [];

    // Simple prefix search
    // Note: Firestore is case-sensitive. For production, we'd store a lowercase 'searchName' field.
    // Assuming 'surname' is the display name we want to search.
    final snapshot = await _db.collection('users')
        .where('surname', isGreaterThanOrEqualTo: query)
        .where('surname', isLessThan: query + 'z')
        .limit(10)
        .get();

    return snapshot.docs.map((doc) => UserProfile.fromFirestore(doc)).toList();
  }

  // Get All Users (Stream)
  Stream<List<UserProfile>> getAllUsers() {
    return _db.collection('users')
        .limit(100) // Safety limit for now
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => UserProfile.fromFirestore(doc)).toList());
  }

  // Leave Squad
  Future<void> leaveSquad(String squadId, String userId) async {
    final batch = _db.batch();

    // 1. Remove from squad members
    final squadRef = _db.collection('squads').doc(squadId);
    batch.update(squadRef, {
      'memberIds': FieldValue.arrayRemove([userId])
    });

    // 2. Remove squadId from user profile
    final userRef = _db.collection('users').doc(userId);
    batch.update(userRef, {
      'squadId': FieldValue.delete()
    });

    await batch.commit();
  }

  // Process Passive Income (1 Bullet / Hour)
  Future<void> processPassiveIncome(String userId) async {
    try {
      final docRef = _db.collection('users').doc(userId);
      final doc = await docRef.get();
      if (!doc.exists) return;

      final user = UserProfile.fromFirestore(doc);
      final data = doc.data() as Map<String, dynamic>;
      final now = DateTime.now();
      
      DateTime lastRecharge;

      // 1. Initialization / Migration Check
      if (user.lastRechargeTime == null) {
        // Use lastActive if available (Existing User), else Join Date (New User), else Now.
        final lastActive = (data['lastActive'] as Timestamp?)?.toDate();
        final joinDate = user.joinDate;
        
        // logic: for existing users who might have lastActive set long ago or recently.
        lastRecharge = lastActive ?? joinDate;
        
        // Safety: If somehow both are null (rare), default to now.
        // Also safety: Don't set a time in the future.
        if (lastRecharge.isAfter(now)) {
           lastRecharge = now;
        }

        // Save this immediately so we don't float.
        await docRef.update({
          'lastRechargeTime': Timestamp.fromDate(lastRecharge),
        });
        
        print("🔧 [Database] Init Passive Income Timer to: $lastRecharge (Source: ${lastActive != null ? 'LastActive' : 'JoinDate'})");
      } else {
        lastRecharge = user.lastRechargeTime!;
      }

      // 2. Calculate Income
      final difference = now.difference(lastRecharge);
      final hoursPassed = difference.inHours;

      if (hoursPassed >= 1) {
        final newBullets = user.bullets + hoursPassed;
        // Advance time by exact hours passed to keep the minute/second alignment
        final newRechargeTime = lastRecharge.add(Duration(hours: hoursPassed));

        await docRef.update({
          'bullets': newBullets,
          'lastRechargeTime': Timestamp.fromDate(newRechargeTime),
        });
        
        print("💰 [Database] Passive Income: Added $hoursPassed rounds. Next drop: ${newRechargeTime.add(Duration(hours: 1))}");
      }
    } catch (e) {
      print("❌ [Database] Error processing passive income: $e");
    }
  }

  // Promote User Transaction (Cost Only)
  Future<String?> promoteUserTransaction(String userId, int nextRankIndex) async {
    try {
      return await _db.runTransaction((transaction) async {
        final docRef = _db.collection('users').doc(userId);
        final snapshot = await transaction.get(docRef);
        
        if (!snapshot.exists) return "User profile not found.";
        
        final user = UserProfile.fromFirestore(snapshot);
        
        // Validation
        if (nextRankIndex >= MilitaryRank.ranks.length) return "Max rank reached.";
        if (nextRankIndex <= user.rankIndex) return "Already at this rank.";
        
        final nextRank = MilitaryRank.ranks[nextRankIndex];
        final cost = nextRank.cost;
        
        if (user.bullets < cost) {
          return "Insufficient Funds. Need $cost Rounds.";
        }
        
        // Apply Changes (Cost ONLY)
        final newBalance = user.bullets - cost;
        
        transaction.update(docRef, {
          'rankIndex': nextRankIndex,
          'bullets': newBalance,
        });
        
        return null; // Success
      });
    } catch (e) {
      print("❌ [Database] Promotion Error: $e");
      return "Promotion failed. Please try again.";
    }
  }

  // Claim Rank Reward Transaction (50% Milestone)
  Future<String?> claimRankRewardTransaction(String userId, int rewardRankIndex) async {
    try {
       return await _db.runTransaction((transaction) async {
          final docRef = _db.collection('users').doc(userId);
          final snapshot = await transaction.get(docRef);
          
          if (!snapshot.exists) return "User profile not found.";
          final user = UserProfile.fromFirestore(snapshot);
          
          // Validation
          if (rewardRankIndex <= user.lastRewardRankIndex) return "Reward already claimed.";
          
          final rank = MilitaryRank.ranks[rewardRankIndex];
          final reward = rank.reward;
          
          // Apply Changes
          final newBalance = user.bullets + reward;
          
          transaction.update(docRef, {
            'lastRewardRankIndex': rewardRankIndex,
            'bullets': newBalance,
          });
          
          return null; // Success
       });
    } catch (e) {
      print("❌ [Database] Claim Error: $e");
      return "Claim failed.";
    }
  }

  // Submit User Suggestion
  Future<void> submitSuggestion(String userId, String suggestion, String? country) async {
    await _db.collection('suggestions').add({
      'userId': userId,
      'suggestion': suggestion,
      'country': country,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'new', // new, reviewed, implemented
    });
    print("📝 [Database] Suggestion submitted from $userId ($country)");
  }

  // Create Tournament
  // Check Deadlines & Auto-Renew
  Future<void> checkTournamentDeadlines() async {
    final now = DateTime.now();
    final query = _db.collection('tournaments')
      .where('status', isEqualTo: 'open')
      .where('deadline', isLessThan: Timestamp.fromDate(now));

    final snapshot = await query.get();

    for (var doc in snapshot.docs) {
      final t = Tournament.fromFirestore(doc);
      
      // Close current
      await _db.collection('tournaments').doc(t.id).update({'status': 'closed'});

      // If empty, auto-renew
      if (t.participantIds.isEmpty) {
        String newName = "${t.name} II";
        
        // Name Increment
        final regex = RegExp(r'(.*?)\s+([IVXLCDM]+|\d+)$');
        final match = regex.firstMatch(t.name);
        if (match != null) {
          final prefix = match.group(1)!;
          final suffix = match.group(2)!;
          int num = int.tryParse(suffix) ?? fromRoman(suffix);
          newName = "$prefix ${toRoman(num + 1)}";
        }

        final newTournament = Tournament(
          id: '',
          name: newName,
          maxTeams: t.maxTeams,
          allowedForces: t.allowedForces,
          location: t.location,
          prizes: t.prizes,
          createdAt: DateTime.now(),
          deadline: DateTime.now().add(t.deadline.difference(t.createdAt)), // Maintain duration
          status: 'open',
          type: t.type,
          minRankIndex: t.minRankIndex,
          minSquadPower: t.minSquadPower,
        );
        
        await createTournament(newTournament);
      }
    }
  }

  Future<void> createTournament(Tournament tournament) async {
    try {
      await _db.collection('tournaments').add(tournament.toMap());
      print("🏆 [Database] Tournament '${tournament.name}' Created!");
    } catch (e) {
      print("❌ [Database] Create Tournament Error: $e");
      throw e;
    }
  }

  // Get Tournaments Stream
  Stream<List<Tournament>> getTournamentsStream() {
    return _db.collection('tournaments')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
        .map((doc) => Tournament.fromFirestore(doc))
        .toList());
  }

  // Get Tournaments Once
  Future<List<Tournament>> getTournaments() async {
      try {
        final snapshot = await _db.collection('tournaments')
        .orderBy('createdAt', descending: true)
        .get();
        return snapshot.docs.map((doc) => Tournament.fromFirestore(doc)).toList();
      } catch (e) {
          print("Error fetching tournaments: $e");
          return [];
      }
  }

  // Update Tournament
  Future<void> updateTournament(Tournament tournament) async {
    try {
      await _db.collection('tournaments').doc(tournament.id).update(tournament.toMap());
      print("🏆 [Database] Tournament '${tournament.name}' Updated!");
    } catch (e) {
      print("❌ [Database] Update Tournament Error: $e");
      throw e;
    }
  }

  // Delete Tournament
  Future<void> deleteTournament(String tournamentId) async {
    try {
      await _db.collection('tournaments').doc(tournamentId).delete();
      print("🗑️ [Database] Tournament Deleted: $tournamentId");
    } catch (e) {
      print("❌ [Database] Delete Tournament Error: $e");
      throw e;
    }
  }

  // Register Squad for Tournament with Roster
  Future<String?> registerSquadForTournament(String tournamentId, String squadId, String userId, List<String> rosterIds) async {
    try {
      return await _db.runTransaction((transaction) async {
        final tournamentRef = _db.collection('tournaments').doc(tournamentId);
        final squadRef = _db.collection('squads').doc(squadId);

        final tournamentDoc = await transaction.get(tournamentRef);
        final squadDoc = await transaction.get(squadRef);

        if (!tournamentDoc.exists) return "Tournament unavailable.";
        if (!squadDoc.exists) return "Squad not found.";

        final tournament = Tournament.fromFirestore(tournamentDoc);
        final squad = Squad.fromFirestore(squadDoc);

        // Validation Rules
        if (squad.leaderId != userId) return "Only the Squad Leader can register.";
        if (rosterIds.length < 4 || rosterIds.length > 10) return "Roster must have 4-10 members.";
        
        // Ensure all roster members are in the squad
        int squadPower = 0;
        for (final memberId in rosterIds) {
          if (!squad.memberIds.contains(memberId)) return "Invalid Roster: Non-squad members detected.";
          
          final memberDoc = await transaction.get(_db.collection('users').doc(memberId));
          if (!memberDoc.exists) continue;
          final memberProfile = UserProfile.fromFirestore(memberDoc);
          squadPower += (memberProfile.rankIndex + 1);
        }

        if (squadPower < tournament.minSquadPower) {
           return "Squad Power Too Low ($squadPower). Required: ${tournament.minSquadPower}";
        }

        if (tournament.participantIds.contains(squadId)) return "Squad already registered.";
        if (tournament.participantIds.length >= tournament.maxTeams) return "Registration Full.";

        // Payment Logic
        final leaderDoc = await transaction.get(_db.collection('users').doc(userId));
        final leaderProfile = UserProfile.fromFirestore(leaderDoc);
        
        if (leaderProfile.bullets < tournament.entryFee) {
          return "Insufficient Squad Funds. Leader needs ${tournament.entryFee} R.";
        }
        
        // Deduct Fee from Leader
        transaction.update(leaderDoc.reference, {
          'bullets': leaderProfile.bullets - tournament.entryFee
        });

        // Update Tournament
        List<String> updatedParticipants = List.from(tournament.participantIds)..add(squadId);
        Map<String, List<String>> updatedRosters = Map.from(tournament.rosters);
        updatedRosters[squadId] = rosterIds;
        
        transaction.update(tournamentRef, {
          'participantIds': updatedParticipants,
          'rosters': updatedRosters,
        });

        return null; // Success
      });
    } catch (e) {
      print("❌ [Database] Registration Error: $e");
      return "Registration Failed: $e";
    }
  }

  // Register Solo for Tournament
  Future<String?> registerSoloForTournament(String tournamentId, String userId) async {
    try {
      return await _db.runTransaction((transaction) async {
        final tournamentRef = _db.collection('tournaments').doc(tournamentId);
        final tournamentDoc = await transaction.get(tournamentRef);

        if (!tournamentDoc.exists) return "Tournament unavailable.";
        final tournament = Tournament.fromFirestore(tournamentDoc);

        if (tournament.type != 'solo') return "This operation requires Squad registration.";
        if (tournament.participantIds.contains(userId)) return "You are already registered.";
        if (tournament.participantIds.length >= tournament.maxTeams) return "Registration Full.";

        // Rank Check
        final userDoc = await transaction.get(_db.collection('users').doc(userId));
        final userProfile = UserProfile.fromFirestore(userDoc);
        if (userProfile.rankIndex < tournament.minRankIndex) {
           return "Rank too low. Required: ${MilitaryRank.ranks[tournament.minRankIndex].title}";
        }
        
        // Payment Logic
        if (userProfile.bullets < tournament.entryFee) {
           return "Insufficient Funds. Entry Fee: ${tournament.entryFee} R.";
        }
        
        // Deduct Fee
        transaction.update(userDoc.reference, {
           'bullets': userProfile.bullets - tournament.entryFee
        });

        List<String> updatedParticipants = List.from(tournament.participantIds)..add(userId);
        
        transaction.update(tournamentRef, {
          'participantIds': updatedParticipants,
        });

        return null;
      });
    } catch (e) {
      print("❌ [Database] Solo Registration Error: $e");
      return "Registration Failed: $e";
    }
  }

  // Deregister / Withdraw
  Future<String?> deregisterFromTournament(String tournamentId, String participantId) async {
    try {
      return await _db.runTransaction((transaction) async {
        final tournamentRef = _db.collection('tournaments').doc(tournamentId);
        final doc = await transaction.get(tournamentRef);
        
        if (!doc.exists) return "Tournament reference invalid.";
        final tournament = Tournament.fromFirestore(doc);

        if (DateTime.now().isAfter(tournament.deadline)) {
          return "Cannot withdraw: Registration deadline has passed.";
        }

        if (!tournament.participantIds.contains(participantId)) {
          return "Not registered for this operation.";
        }

        List<String> updatedParticipants = List.from(tournament.participantIds)..remove(participantId);
        Map<String, dynamic> updatedRosters = Map.from(tournament.rosters)..remove(participantId);

        transaction.update(tournamentRef, {
          'participantIds': updatedParticipants,
          'rosters': updatedRosters,
        });
        
        return null; // Success
      });
    } catch (e) {
      print("❌ [Database] Deregistration Error: $e");
      return "Withdrawal Failed: $e";
    }
  }

  // Get Participants (For Admin View)
  Future<List<Squad>> getTournamentParticipants(String tournamentId) async {
    final doc = await _db.collection('tournaments').doc(tournamentId).get();
    if (!doc.exists) return [];
    
    final tournament = Tournament.fromFirestore(doc);
    if (tournament.participantIds.isEmpty) return [];

    List<Future<DocumentSnapshot>> futures = [];
    for (String sId in tournament.participantIds) {
      futures.add(_db.collection('squads').doc(sId).get());
    }

    final snapshots = await Future.wait(futures);
    return snapshots
        .where((s) => s.exists)
        .map((s) => Squad.fromFirestore(s))
        .toList();
  }

  // Get Solo Participants (User Profiles)
  Future<List<UserProfile>> getTournamentSoloParticipants(String tournamentId) async {
    final doc = await _db.collection('tournaments').doc(tournamentId).get();
    if (!doc.exists) return [];
    
    final tournament = Tournament.fromFirestore(doc);
    if (tournament.participantIds.isEmpty) return [];

    List<Future<DocumentSnapshot>> futures = [];
    for (String uid in tournament.participantIds) {
      futures.add(_db.collection('users').doc(uid).get());
    }

    final snapshots = await Future.wait(futures);
    return snapshots
        .where((s) => s.exists)
        .map((s) => UserProfile.fromFirestore(s))
        .toList();
  }

  // Auto-Gen Name Helper
  Future<String> generateCodename(String type, int rankIndex, int squadPower) async {
    // Determine Prefix
    String prefix;
    if (type == 'solo') {
       final rankTitle = MilitaryRank.ranks[rankIndex].title;
       prefix = "Operation $rankTitle"; 
    } else {
       prefix = "Operation Force $squadPower";
    }
    
    // Count existing with this prefix
    // Simple approach: Get all tournaments and filter client-side (safe for <1000 items)
    // Or use Count Query if supported (supported in recent FlutterFire)
    
    final allTournaments = await _db.collection('tournaments').get();
    
    int maxNum = 0;
    final regex = RegExp(RegExp.escape(prefix) + r'\s+([IVXLCDM]+|\d+)$');

    for (var doc in allTournaments.docs) {
      final name = doc.data()['name'] as String? ?? '';
      final match = regex.firstMatch(name);
      if (match != null) {
        final numStr = match.group(1)!;
        int num = int.tryParse(numStr) ?? fromRoman(numStr);
        if (num > maxNum) maxNum = num;
      }
    }
    
    return "$prefix ${toRoman(maxNum + 1)}";
  }

  String getNextSequenceName(String currentName) {
    if (currentName.isEmpty) return "Operation Clone";
    
    final regex = RegExp(r'(.*?)\s+([IVXLCDM]+|\d+)$');
    final match = regex.firstMatch(currentName);
    
    if (match != null) {
      final prefix = match.group(1)!;
      final numStr = match.group(2)!;
      int num = int.tryParse(numStr) ?? fromRoman(numStr);
      return "$prefix ${toRoman(num + 1)}";
    } else {
      return "$currentName II";
    }
  }

  String toRoman(int n) {
    if (n < 1) return "";
    if (n > 20) return "$n"; // Fallback
    const map = {
      20: 'XX', 19: 'XIX', 18: 'XVIII', 17: 'XVII', 16: 'XVI',
      15: 'XV', 14: 'XIV', 13: 'XIII', 12: 'XII', 11: 'XI',
      10: 'X', 9: 'IX', 8: 'VIII', 7: 'VII', 6: 'VI',
      5: 'V', 4: 'IV', 3: 'III', 2: 'II', 1: 'I' 
    };
    return map[n] ?? "$n";
  }

  int fromRoman(String s) {
    const list = ['I','II','III','IV','V','VI','VII','VIII','IX','X','XI','XII','XIII','XIV','XV','XVI','XVII','XVIII','XIX','XX'];
    final index = list.indexOf(s.toUpperCase());
    return index != -1 ? index + 1 : (int.tryParse(s) ?? 0);
  }

  // Passive Recharge Logic
  Future<void> addPassiveRounds(String userId) async {
    return await _db.runTransaction((transaction) async {
      final userRef = _db.collection('users').doc(userId);
      final userDoc = await transaction.get(userRef);

      if (!userDoc.exists) return;
      
      final profile = UserProfile.fromFirestore(userDoc);
      final now = DateTime.now();
      
      // Check eligibility (1 hour)
      final last = profile.lastRechargeTime ?? profile.joinDate; // fallback to join date
      if (now.difference(last).inMinutes >= 60) {
        
        final hoursPassed = now.difference(last).inHours;
        final roundsToAdd = hoursPassed * 5; 
        
        // Correct the lastRecharge time to be accurate (e.g. 1 hour ago exactly, not now)
        final newLastRecharge = last.add(Duration(hours: hoursPassed));
        
        transaction.update(userRef, {
          'bullets': FieldValue.increment(roundsToAdd),
          'lastRechargeTime': Timestamp.fromDate(newLastRecharge),
        });
        
        print("✅ [Economy] Added $roundsToAdd rounds to $userId (offline for $hoursPassed hours)");
      }
    });
  }

  // Partial Update Helper (Safe Update)
  Future<void> updateUserFields(String uid, Map<String, dynamic> data) async {
    print("💾 [Database] Updating Fields for $uid: $data");
    await _db.collection('users').doc(uid).update(data);
  }

  // Delete Account
  Future<void> deleteDataForUser(String uid) async {
    print("⚠️ [Database] DELETING DATA FOR $uid");
    
    // 1. Leave Squad (or disband logic should be handled by caller if leader)
    // But for safety, remove from squad member lists
    final userDoc = await _db.collection('users').doc(uid).get();
    if (userDoc.exists) {
      final squadId = userDoc.data()?['squadId'];
      if (squadId != null) {
         // Try to leave properly
         // We can't call SquadService here easily due to deps, but we can do raw remove
         await _db.collection('squads').doc(squadId).update({
           'memberIds': FieldValue.arrayRemove([uid])
         });
      }
    }

    // 2. Delete Profile
    await _db.collection('users').doc(uid).delete();
    
    // 3. Delete Favorites (Subcollection)
    final favs = await _db.collection('users').doc(uid).collection('favorites').get();
    for (var doc in favs.docs) {
      await doc.reference.delete();
    }
  }
}
