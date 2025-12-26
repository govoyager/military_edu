import 'package:cloud_firestore/cloud_firestore.dart';

class Squad {
  final String id;
  final String name;
  final String leaderId;
  final List<String> memberIds;
  final DateTime createdAt;
  final int squadPower;

  Squad({
    required this.id,
    required this.name,
    required this.leaderId,
    required this.memberIds,
    required this.createdAt,
    this.squadPower = 0,
  });

  factory Squad.fromFirestore(DocumentSnapshot doc) {
    print("📡 [Model] Loading Squad: ${doc.id}");
    final data = doc.data() as Map<String, dynamic>;
    return Squad(
      id: doc.id,
      name: data['name'] ?? 'Unnamed Squad',
      leaderId: data['leaderId'] ?? '',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      squadPower: data['squadPower'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'leaderId': leaderId,
      'memberIds': memberIds,
      'createdAt': FieldValue.serverTimestamp(),
      'squadPower': squadPower,
    };
  }

  // Helper to check if squad is full (10 members)
  bool get isFull => memberIds.length >= 10;
  
  List<String> get members => memberIds;
}

class SquadRequest {
  final String userId;
  final String userName;
  final String userAvatar;
  final DateTime timestamp;

  SquadRequest({
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  factory SquadRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SquadRequest(
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Unknown',
      userAvatar: data['userAvatar'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
