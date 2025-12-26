import 'package:cloud_firestore/cloud_firestore.dart';

class MilitaryRank {
  final String title;
  final int minPosts;
  final int minDays;
  final String icon;
  final int cost;    // Cost to promote TO this rank
  final int reward;  // Reward for reaching this rank

  const MilitaryRank({
    required this.title,
    required this.minPosts,
    required this.minDays,
    required this.icon,
    required this.cost,
    required this.reward,
  });

  // Balanced Economy: Reward should be enough to cover cost + bonus, or maybe cost is high?
  // User said: "completing each rank they get these many rounds as a gift... to proceed to next round they need to use rounds"
  // Let's make Reward > Cost generally, or Reward is the "Gif" and Cost is the "Fee".
  // Let's say: 2LT (Free). 1LT (Cost 100, Reward 150).
  static const List<MilitaryRank> ranks = [
    MilitaryRank(title: 'Second Lieutenant', minPosts: 0, minDays: 0, icon: 'assets/ranks/2lt.png', cost: 0, reward: 50), // Initial Gift
    MilitaryRank(title: 'First Lieutenant', minPosts: 5, minDays: 3, icon: 'assets/ranks/1lt.png', cost: 400, reward: 200),
    MilitaryRank(title: 'Captain', minPosts: 15, minDays: 7, icon: 'assets/ranks/cpt.png', cost: 1000, reward: 500),
    MilitaryRank(title: 'Major', minPosts: 40, minDays: 14, icon: 'assets/ranks/maj.png', cost: 2000, reward: 1000),
    MilitaryRank(title: 'Lieutenant Colonel', minPosts: 100, minDays: 30, icon: 'assets/ranks/ltc.png', cost: 5000, reward: 2500),
    MilitaryRank(title: 'Colonel', minPosts: 250, minDays: 60, icon: 'assets/ranks/col.png', cost: 12000, reward: 6000),
    MilitaryRank(title: 'Brigadier General', minPosts: 500, minDays: 90, icon: 'assets/ranks/bg.png', cost: 25000, reward: 12500),
    MilitaryRank(title: 'Major General', minPosts: 1000, minDays: 180, icon: 'assets/ranks/mg.png', cost: 50000, reward: 25000),
    MilitaryRank(title: 'Lieutenant General', minPosts: 2500, minDays: 365, icon: 'assets/ranks/ltg.png', cost: 100000, reward: 50000),
    MilitaryRank(title: 'General', minPosts: 5000, minDays: 730, icon: 'assets/ranks/gen.png', cost: 250000, reward: 125000),
  ];

  static MilitaryRank getRank(int posts, int days) {
    for (int i = ranks.length - 1; i >= 0; i--) {
      if (posts >= ranks[i].minPosts && days >= ranks[i].minDays) {
        return ranks[i];
      }
    }
    return ranks[0];
  }
}

class UserProfile {
  final String uid;
  final String email;
  final String surname;
  final String photoUrl;
  final DateTime joinDate;
  final int postCount;
  final bool notificationsEnabled;
  final String? squadId; // Added for Squad System
  final String? country;
  final String role;
  final int bullets; // Currency
  final DateTime? lastSquadDeletionDate;
  final DateTime? lastRechargeTime;
  final int rankIndex; // Persisted Rank Index
  final int lastRewardRankIndex; // New: Tracks rewards claimed

  final String userType; // 'normal' or 'admin'

  UserProfile({
    required this.uid,
    required this.email,
    required this.surname,
    required this.photoUrl,
    required this.joinDate,
    this.postCount = 0,
    this.notificationsEnabled = true,
    this.squadId,
    this.country,
    this.role = 'user',
    this.userType = 'normal', // Default to normal
    this.bullets = 100, // Welcome Bonus
    this.lastSquadDeletionDate,
    this.lastRechargeTime,
    this.rankIndex = 0,
    this.lastRewardRankIndex = 0,
  });

  bool get isSquadLeader => role == 'squad_leader';
  bool get isAdmin => userType == 'admin'; // Helper

  // The actual rank user holds (Manual)
  MilitaryRank get currentRank => MilitaryRank.ranks[rankIndex < MilitaryRank.ranks.length ? rankIndex : 0];

  // The max rank they COULD hold based on stats
  MilitaryRank get potentialRank {
    final days = DateTime.now().difference(joinDate).inDays;
    return MilitaryRank.getRank(postCount, days);
  }

  // Check if eligible for promotion (100% Progress)
  bool get isPromotionAvailable {
    final potential = potentialRank;
    final current = currentRank;
    final pIndex = MilitaryRank.ranks.indexOf(potential);
    final cIndex = MilitaryRank.ranks.indexOf(current);
    return pIndex > cIndex;
  }

  // Check if eligible for 50% Reward
  bool isRewardAvailable(int nextRankIndex) {
    // If we've already claimed this rank's reward (or higher), return false
    if (lastRewardRankIndex >= nextRankIndex) return false;

    // Check progress
    final nextRank = MilitaryRank.ranks[nextRankIndex];
    if (nextRank.minPosts <= 0) return false; // Edge case for 2LT
    
    // Using simple logic: 50% of the raw requirement of the NEXT rank.
    // Example: 1LT requires 5 posts. 50% is 2.5 posts.
    // This is a bit generous but strictly follows "50% progress".
    // Alternatively, range-based: (Current + (Next-Current)/2). 
    // Let's stick to the visual bar logic: (postCount / nextRank.minPosts) >= 0.5
    return (postCount / nextRank.minPosts) >= 0.5;
  }

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    print("📡 [Model] Loading UserProfile from Firestore: ${doc.id}");
    final data = doc.data() as Map<String, dynamic>;
    
    // Migration for existing users:
    // If rankIndex is missing, calculate it from stats so they don't lose progress.
    // For new users, it defaults to 0.
    int storedRankIndex = data['rankIndex'] ?? -1;
    
    if (storedRankIndex == -1) {
      // Logic: Calculate based on stats (Legacy Support)
      final posts = data['postCount'] ?? 0;
      final join = (data['joinDate'] as Timestamp?)?.toDate() ?? DateTime.now();
      final days = DateTime.now().difference(join).inDays;
      final calculatedRank = MilitaryRank.getRank(posts, days);
      storedRankIndex = MilitaryRank.ranks.indexOf(calculatedRank);
    }

    return UserProfile(
      uid: doc.id,
      email: data['email'] ?? '',
      surname: data['surname'] ?? (data['email'] as String?)?.split('@')[0] ?? 'Commander',
      photoUrl: data['photoUrl'] ?? 'https://i.pravatar.cc/150?img=11',
      joinDate: (data['joinDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      postCount: data['postCount'] ?? 0,
      notificationsEnabled: data['notificationsEnabled'] ?? true,
      squadId: data['squadId'],
      country: data['country'],
      role: data['role'] ?? 'user',
      userType: data['userType'] ?? 'normal',
      bullets: data['bullets'] ?? 100, // Default for existing users
      lastSquadDeletionDate: (data['lastSquadDeletionDate'] as Timestamp?)?.toDate(),
      lastRechargeTime: (data['lastRechargeTime'] as Timestamp?)?.toDate(),
      rankIndex: storedRankIndex,
      lastRewardRankIndex: data['lastRewardRankIndex'] ?? storedRankIndex, // Default to current rank
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'surname': surname,
      'photoUrl': photoUrl,
      'joinDate': Timestamp.fromDate(joinDate),
      'postCount': postCount,
      'notificationsEnabled': notificationsEnabled,
      'squadId': squadId,
      'country': country,
      'role': role,
      'userType': userType,
      'bullets': bullets,
      'lastSquadDeletionDate': lastSquadDeletionDate != null ? Timestamp.fromDate(lastSquadDeletionDate!) : null,
      'lastRechargeTime': lastRechargeTime != null ? Timestamp.fromDate(lastRechargeTime!) : null,
      'rankIndex': rankIndex,
      'lastRewardRankIndex': lastRewardRankIndex,
    };
  }
}
