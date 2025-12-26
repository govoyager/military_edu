class Weapon {
  final String id;
  final String name;
  final String type; // Gun, Missile, Submarine, Tank
  final String description;
  final String imageUrl;
  final String country; // e.g., "USA", "Russia"
  final String? ammo; // e.g., "7.62x39mm", "AIM-9X Sidewinder" (nullable as some things don't have simple 'ammo')
  final String role; // e.g., "Assault Rifle", "Air Superiority Fighter"
  final Map<String, String> specs;

  Weapon({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.imageUrl,
    required this.country,
    this.ammo,
    required this.role,
    required this.specs,
  });

  factory Weapon.fromMap(Map<String, dynamic> data, String documentId) {
    return Weapon(
      id: documentId,
      name: data['name'] ?? '',
      type: data['type'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      country: data['country'] ?? 'Unknown',
      ammo: data['ammo'],
      role: data['role'] ?? 'General',
      specs: Map<String, String>.from(data['specs'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type,
      'description': description,
      'imageUrl': imageUrl,
      'country': country,
      'ammo': ammo,
      'role': role,
      'specs': specs,
    };
  }

  bool get isNuclear {
    final searchString = '$name $description $ammo $role'.toLowerCase();
    return searchString.contains('nuclear') ||
        searchString.contains('icbm') ||
        searchString.contains('slbm') ||
        searchString.contains('ssbn') ||
        searchString.contains('ssn') ||
        searchString.contains('ssgn') ||
        searchString.contains('cvn') ||
        searchString.contains('sarmat') ||
        searchString.contains('minuteman') ||
        searchString.contains('trident') ||
        searchString.contains('bulava') ||
        searchString.contains('asmp') ||
        searchString.contains('topol') ||
        searchString.contains('w87') ||
        searchString.contains('w88') ||
        searchString.contains('tsar bomba');
  }
}
