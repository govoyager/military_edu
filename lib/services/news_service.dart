import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:military_edu_app/models/news_article.dart';

class NewsService {
  static const String _apiKey = 'pub_bb81cc5f44fe481fb0916d08a7e1a800';
  static const String _baseUrl = 'https://newsdata.io/api/1/news';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Checks if news needs to be synced today and performs sync if necessary.
  Future<void> checkAndSyncNews() async {
    try {
      final doc = await _firestore.collection('system_metadata').doc('news_sync').get();
      final now = DateTime.now();
      
      if (doc.exists) {
        final lastSync = (doc.data()?['lastSync'] as Timestamp).toDate();
        // Check if last sync was yesterday or earlier
        if (now.year == lastSync.year && now.month == lastSync.month && now.day == lastSync.day) {
          return;
        }
      }


      await _syncNewsFromAPI();
      
      // Update last sync time
      await _firestore.collection('system_metadata').doc('news_sync').set({
        'lastSync': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Error handles silently or via local logs in dev
    }
  }

  Future<void> _syncNewsFromAPI() async {
    try {
      final url = Uri.parse(
        '$_baseUrl?apikey=$_apiKey&q=military defense technology aerospace&language=en'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          final List results = data['results'] ?? [];
          final news = results.map((article) => NewsArticle.fromJson(article)).toList();

          final batch = _firestore.batch();
          
          for (var article in news) {
            final docRef = _firestore.collection('news').doc(article.id);
            batch.set(docRef, article.toMap());
          }
          
          await batch.commit();
        } else {
          throw Exception('API Error: ${data['message']}');
        }
      } else {
        throw Exception('Failed to load news from API');
      }
    } catch (e) {
      // Silent error in background sync
    }
  }

  /// Scans the 'news' collection and deletes duplicate entries based on the URL.
  Future<void> cleanupDuplicates() async {
    try {
      final snapshot = await _firestore.collection('news').get();
      final Map<String, List<String>> linkGroups = {};

      for (var doc in snapshot.docs) {
        final link = doc.data()['link'] as String?;
        if (link != null) {
          linkGroups.putIfAbsent(link, () => []).add(doc.id);
        }
      }

      final batch = _firestore.batch();
      int deletedCount = 0;

      linkGroups.forEach((link, ids) {
        if (ids.length > 1) {
          // Keep the first one, delete the rest
          for (int i = 1; i < ids.length; i++) {
            batch.delete(_firestore.collection('news').doc(ids[i]));
            deletedCount++;
          }
        }
      });

      if (deletedCount > 0) {
        await batch.commit();
      }
    } catch (e) {
      // Silent fail for cleanup
    }
  }

  /// Streams news articles from Firestore.
  Stream<List<NewsArticle>> getNewsStream({int? limit}) {
    Query query = _firestore.collection('news').orderBy('pubDate', descending: true);
    if (limit != null) {
      query = query.limit(limit);
    }
    
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => NewsArticle.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    });
  }
}
