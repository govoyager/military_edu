import 'package:cloud_firestore/cloud_firestore.dart';

class Tournament {
  final String id;
  final String name;
  final int maxTeams;
  final List<String> allowedForces; // 'Armed Forces', 'Navy', 'Airforce'
  final String location;
  final Map<String, int> prizes; // {'1st': 1000, '2nd': 500}
  final DateTime createdAt;
  final String status; // 'open', 'active', 'completed'
  final List<String> participantIds;
  final Map<String, List<String>> rosters; // SquadID -> List<MemberID>
  final String type; // 'solo', 'squad'
  final int minRankIndex; // For Solo
  final int minSquadPower; // For Squad (Sum of Member Rank Indices + Members)
  final DateTime deadline;
  final int entryFee; // Added
  final double latitude;
  final double longitude;
  final String description;
  final String warMapId;

  Tournament({
    required this.id,
    required this.name,
    required this.maxTeams,
    required this.allowedForces,
    required this.location,
    required this.prizes,
    required this.createdAt,
    required this.deadline,
    this.status = 'open',
    this.participantIds = const [],
    this.rosters = const {},
    this.type = 'squad',
    this.minRankIndex = 0,
    this.minSquadPower = 0,
    this.entryFee = 0, // Default to Free
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.description = '',
    this.warMapId = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'maxTeams': maxTeams,
      'allowedForces': allowedForces,
      'location': location,
      'prizes': prizes,
      'createdAt': Timestamp.fromDate(createdAt),
      'deadline': Timestamp.fromDate(deadline),
      'status': status,
      'participantIds': participantIds,
      'rosters': rosters,
      'type': type,
      'minRankIndex': minRankIndex,
      'minSquadPower': minSquadPower,
      'entryFee': entryFee,
      'latitude': latitude,
      'longitude': longitude,
      'description': description,
      'warMapId': warMapId,
    };
  }

  factory Tournament.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Parse rosters map nicely
    Map<String, List<String>> parsedRosters = {};
    if (data['rosters'] != null) {
      final rawRosters = data['rosters'] as Map<String, dynamic>;
      rawRosters.forEach((key, value) {
        parsedRosters[key] = List<String>.from(value);
      });
    }

    return Tournament(
      id: doc.id,
      name: data['name'] ?? '',
      maxTeams: data['maxTeams'] ?? 0,
      allowedForces: List<String>.from(data['allowedForces'] ?? []),
      location: data['location'] ?? '',
      prizes: Map<String, int>.from(data['prizes'] ?? {}),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deadline: (data['deadline'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 7)),
      status: data['status'] ?? 'open',
      participantIds: List<String>.from(data['participantIds'] ?? []),
      rosters: parsedRosters,
      type: data['type'] ?? 'squad',
      minRankIndex: data['minRankIndex'] ?? 0,
      minSquadPower: data['minSquadPower'] ?? 0,
      entryFee: data['entryFee'] ?? 0,
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      description: data['description'] ?? 'No briefing available.',
      warMapId: data['warMapId'] ?? 'pacific_ocean',
    );
  }
}
