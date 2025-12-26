class WarMap {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final List<String> allowedDomains; // 'Land', 'Sea', 'Air'
  final Map<String, double> typeBonuses; // e.g., {'Submarine': 1.5}

  WarMap({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.allowedDomains,
    this.typeBonuses = const {},
  });

  bool isAllowed(String weaponDomain) {
    // If domain logic is complex, handle it here. 
    // For now assume weapon.domain matches one of allowedDomains
    return allowedDomains.contains(weaponDomain);
  }
}

// Hardcoded maps for the Playground
final List<WarMap> kWarMaps = [
  WarMap(
    id: 'pacific_ocean',
    name: 'Pacific Theatre',
    description: 'Open ocean warfare. Only Naval and Air assets allowed.',
    imageUrl: 'https://images.unsplash.com/photo-1451186859696-371d9477be93?q=80&w=2000&auto=format&fit=crop', // Stock ocean
    allowedDomains: ['Sea', 'Air'],
    typeBonuses: {'Submarine': 1.2, 'Carrier': 1.1},
  ),
  WarMap(
    id: 'desert_storm',
    name: 'Desert Storm',
    description: 'Vast sand dunes. Land and Air assets dominate.',
    imageUrl: 'https://images.unsplash.com/photo-1542401886-65d6c61db217?q=80&w=2000&auto=format&fit=crop', // Desert
    allowedDomains: ['Land', 'Air'],
    typeBonuses: {'Tank': 1.2},
  ),
  WarMap(
    id: 'urban_conflict',
    name: 'Urban Conflict',
    description: 'City streets. Infantry and Light Vehicles only.',
    imageUrl: 'https://images.unsplash.com/photo-1473862170180-84427c485aca?q=80&w=2000&auto=format&fit=crop', // City
    allowedDomains: ['Land'], // Strictly land for now
    typeBonuses: {'Gun': 1.5}, // Small arms fire bonus
  ),
];
