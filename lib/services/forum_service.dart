import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:military_edu_app/models/forum_models.dart';
import 'package:military_edu_app/services/notification_service.dart';

class ForumService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Posts ---
  
  Stream<List<ForumPost>> getRecentPosts() {
    return _db.collection('forum_posts')
      .orderBy('timestamp', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => ForumPost.fromFirestore(doc)).toList());
  }

  Future<void> createPost(ForumPost post) async {
    final docRef = await _db.collection('forum_posts').add(post.toMap());
    
    // Increment postCount for ranking
    await _db.collection('users').doc(post.userId).update({
      'postCount': FieldValue.increment(1),
    });

    // Send persistent notifications to tagged users
    for (String taggedUid in post.taggedUserIds) {
      if (taggedUid != post.userId) { // Don't notify self
         await NotificationService().sendForumTagNotification(
           targetUserId: taggedUid,
           senderName: post.userName,
           postId: docRef.id,
           message: post.content,
         );
      }
    }

    // Trigger simulation of notification for the poster
    NotificationService().showTacticalNotification(
      senderName: post.userName,
      machineName: post.taggedMachineName,
      message: post.content,
    );
  }

  // --- Comments ---

  Stream<List<ForumComment>> getCommentsForPost(String postId) {
    return _db.collection('forum_comments')
      .where('postId', isEqualTo: postId)
      .snapshots()
      .map((snapshot) {
        final comments = snapshot.docs.map((doc) => ForumComment.fromFirestore(doc)).toList();
        comments.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        return comments;
      });
  }

  Future<void> addComment(ForumComment comment) async {
    final docRef = await _db.collection('forum_comments').add(comment.toMap());
    
    // Increment reply count on post
    await _db.collection('forum_posts').doc(comment.postId).update({
      'replyCount': FieldValue.increment(1),
    });

    // Send persistent notifications to tagged users
    for (String taggedUid in comment.taggedUserIds) {
      if (taggedUid != comment.userId) {
         await NotificationService().sendForumTagNotification(
           targetUserId: taggedUid,
           senderName: comment.userName,
           postId: comment.postId, // Link to post
           message: comment.content,
         );
      }
    }
  }

  Future<void> likePost(String postId, String userId) async {
    final docRef = _db.collection('forum_posts').doc(postId);
    final doc = await docRef.get();
    
    if (doc.exists) {
      final List<dynamic> likedBy = doc.data()?['likedBy'] ?? [];
      
      if (likedBy.contains(userId)) {
        // Unlike
        await docRef.update({
          'likes': FieldValue.increment(-1),
          'likedBy': FieldValue.arrayRemove([userId]),
        });
      } else {
        // Like
        await docRef.update({
          'likes': FieldValue.increment(1),
          'likedBy': FieldValue.arrayUnion([userId]),
        });
      }
    }
  }

  Future<void> likeComment(String commentId, String userId) async {
    final docRef = _db.collection('forum_comments').doc(commentId);
    final doc = await docRef.get();
    
    if (doc.exists) {
      final List<dynamic> likedBy = doc.data()?['likedBy'] ?? [];
      
      if (likedBy.contains(userId)) {
        await docRef.update({
          'likes': FieldValue.increment(-1),
          'likedBy': FieldValue.arrayRemove([userId]),
        });
      } else {
        await docRef.update({
          'likes': FieldValue.increment(1),
          'likedBy': FieldValue.arrayUnion([userId]),
        });
      }
    }
  }

  // --- Moderation ---

  Future<void> deletePost(String postId) async {
    final comments = await _db.collection('forum_comments').where('postId', isEqualTo: postId).get();
    final batch = _db.batch();
    
    for (var doc in comments.docs) {
      batch.delete(doc.reference);
    }
    
    batch.delete(_db.collection('forum_posts').doc(postId));
    await batch.commit();
  }

  Future<void> editComment(String commentId, String newContent) async {
    await _db.collection('forum_comments').doc(commentId).update({
      'content': newContent,
      'isEdited': true, 
    });
  }

  Future<void> editPost(String postId, String newContent) async {
    await _db.collection('forum_posts').doc(postId).update({
      'content': newContent,
      'isEdited': true,
    });
  }
}
