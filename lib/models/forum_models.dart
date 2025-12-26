import 'package:cloud_firestore/cloud_firestore.dart';

class ForumPost {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String content;
  final String? imageUrl; // Added support for attached images
  final String? taggedMachineId;
  final String? taggedMachineName;
  final DateTime timestamp;
  final int likes;
  final int replyCount;
  final List<String> likedBy;
  final List<String> taggedUserIds; // Added for notifications

  ForumPost({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.content,
    this.imageUrl,
    this.taggedMachineId,
    this.taggedMachineName,
    required this.timestamp,
    this.likes = 0,
    this.replyCount = 0,
    this.likedBy = const [],
    this.taggedUserIds = const [],
  });

  factory ForumPost.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return ForumPost(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      userAvatar: data['userAvatar'] ?? 'https://i.pravatar.cc/150',
      content: data['content'] ?? '',
      imageUrl: data['imageUrl'],
      taggedMachineId: data['taggedMachineId'],
      taggedMachineName: data['taggedMachineName'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likes: data['likes'] ?? 0,
      replyCount: data['replyCount'] ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      taggedUserIds: List<String>.from(data['taggedUserIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'content': content,
      'imageUrl': imageUrl,
      'taggedMachineId': taggedMachineId,
      'taggedMachineName': taggedMachineName,
      'timestamp': FieldValue.serverTimestamp(),
      'likes': likes,
      'replyCount': replyCount,
      'likedBy': likedBy,
      'taggedUserIds': taggedUserIds,
    };
  }
}

class ForumComment {
  final String id;
  final String postId;
  final String? parentCommentId; // For nested replies
  final String userId;
  final String userName;
  final String userAvatar;
  final String content;
  final DateTime timestamp;
  final int likes;
  final List<String> likedBy;
  final List<String> taggedUserIds;

  ForumComment({
    required this.id,
    required this.postId,
    this.parentCommentId,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.content,
    required this.timestamp,
    this.likes = 0,
    this.likedBy = const [],
    this.taggedUserIds = const [],
  });

  factory ForumComment.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return ForumComment(
      id: doc.id,
      postId: data['postId'] ?? '',
      parentCommentId: data['parentCommentId'],
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      userAvatar: data['userAvatar'] ?? 'https://i.pravatar.cc/150',
      content: data['content'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likes: data['likes'] ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      taggedUserIds: List<String>.from(data['taggedUserIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'postId': postId,
      'parentCommentId': parentCommentId,
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'content': content,
      'timestamp': FieldValue.serverTimestamp(),
      'likes': likes,
      'likedBy': likedBy,
      'taggedUserIds': taggedUserIds,
    };
  }
}
