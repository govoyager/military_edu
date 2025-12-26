import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String?> uploadProfileImage(String userId, File imageFile) async {
    try {
      print("🚀 [Storage] Starting upload for Commander: $userId");
      final ref = _storage.ref().child('user_profiles').child(userId);
      print("📁 [Storage] Target Path: ${ref.fullPath}");
      
      // Upload task
      final uploadTask = await ref.putFile(imageFile);
      print("🏁 [Storage] Native Upload Complete. Fetching URL...");

      // Get download URL
      final url = await uploadTask.ref.getDownloadURL();
      print("✅ [Storage] Secure URL generated: $url");
      return url;
    } catch (e) {
      print("❌ [Storage] FATAL ERROR: $e");
      return null;
    }
  }

  Future<String?> uploadForumImage(File imageFile) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('forum_images').child(fileName);
      
      final uploadTask = await ref.putFile(imageFile);
      final url = await uploadTask.ref.getDownloadURL();
      return url;
    } catch (e) {
      print("❌ [Storage] Error uploading forum image: $e");
      return null;
    }
  }
}
