import 'package:cloud_firestore/cloud_firestore.dart';

class NewsArticle {
  final String id;
  final String title;
  final String description;
  final String link;
  final String? imageUrl;
  final String sourceId;
  final DateTime pubDate;
  final List<String> countries;

  NewsArticle({
    required this.id,
    required this.title,
    required this.description,
    required this.link,
    this.imageUrl,
    required this.sourceId,
    required this.pubDate,
    required this.countries,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      id: json['article_id'] ?? json['link'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title'] ?? 'No Title',
      description: json['description'] ?? '',
      link: json['link'] ?? '',
      imageUrl: json['image_url'],
      sourceId: json['source_id'] ?? 'Unknown',
      pubDate: json['pubDate'] != null 
          ? DateTime.tryParse(json['pubDate']) ?? DateTime.now()
          : DateTime.now(),
      countries: List<String>.from(json['country'] ?? []),
    );
  }

  factory NewsArticle.fromMap(Map<String, dynamic> map, String docId) {
    return NewsArticle(
      id: docId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      link: map['link'] ?? '',
      imageUrl: map['imageUrl'],
      sourceId: map['sourceId'] ?? '',
      pubDate: (map['pubDate'] as Timestamp).toDate(),
      countries: List<String>.from(map['countries'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'link': link,
      'imageUrl': imageUrl,
      'sourceId': sourceId,
      'pubDate': pubDate,
      'countries': countries,
    };
  }
}
