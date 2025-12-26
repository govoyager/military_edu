import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/models/weapon.dart';

class RecommendationService {
  static const String _interestKeyPrefix = 'interest_';
  static const String _lastSuggestedDateKey = 'last_suggested_date';
  static const String _lastSuggestedWeaponIdKey = 'last_suggested_weapon_ids';

  final DatabaseService _dbService = DatabaseService();

  /// Tracks a view for a given category to build the user interest profile.
  Future<void> trackView(String category) async {
    final prefs = await SharedPreferences.getInstance();
    final currentCount = prefs.getInt(_interestKeyPrefix + category) ?? 0;
    await prefs.setInt(_interestKeyPrefix + category, currentCount + 1);
  }

  /// Returns 3 "Machines of the Day" based on user interest analysis.
  Future<List<Weapon>> getMachineOfTheDay() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = "${now.year}-${now.month}-${now.day}";
    
    final lastDate = prefs.getString(_lastSuggestedDateKey);
    final lastIds = prefs.getStringList(_lastSuggestedWeaponIdKey);

    // Fetch all weapons from Firestore for selection
    final allWeapons = await _dbService.getAllMachines();
    if (allWeapons.isEmpty) return [];

    // If we already generated for today, return them.
    if (lastDate == today && lastIds != null && lastIds.length == 3) {
      final weapons = <Weapon>[];
      for (var id in lastIds) {
        try {
          weapons.add(allWeapons.firstWhere((w) => w.id == id));
        } catch (e) {}
      }
      if (weapons.length == 3) return weapons;
    }

    // 1. Analyze User Interest
    final categories = ['Guns', 'Missiles', 'Jets', 'Helicopters', 'Ships', 'Submarines', 'Tanks', 'Grenades'];
    final interests = <String, int>{};
    int totalViews = 0;

    for (var cat in categories) {
      final views = prefs.getInt(_interestKeyPrefix + cat) ?? 0;
      interests[cat] = views;
      totalViews += views;
    }

    final selectedWeapons = <Weapon>[];
    final usedIds = <String>{};

    // 2. Select 3 distinct weapons
    for (int i = 0; i < 3; i++) {
      String selectedCategory = categories[Random().nextInt(categories.length)];
      
      if (totalViews > 0) {
        int weight = Random().nextInt(totalViews);
        for (var cat in categories) {
          weight -= interests[cat]!;
          if (weight < 0) {
            selectedCategory = cat;
            break;
          }
        }
      }

      final categoryPool = allWeapons.where((w) => w.type == selectedCategory && !usedIds.contains(w.id)).toList();
      final pool = categoryPool.isNotEmpty ? categoryPool : allWeapons.where((w) => !usedIds.contains(w.id)).toList();
      
      if (pool.isEmpty) break;

      final seed = today.hashCode ^ i ^ (totalViews > 0 ? selectedCategory.hashCode : 0);
      final random = Random(seed);
      final selected = pool[random.nextInt(pool.length)];
      
      selectedWeapons.add(selected);
      usedIds.add(selected.id);
    }

    await prefs.setString(_lastSuggestedDateKey, today);
    await prefs.setStringList(_lastSuggestedWeaponIdKey, selectedWeapons.map((w) => w.id).toList());

    return selectedWeapons;
  }

  /// Suggests similar machines based on type and role.
  Future<List<Weapon>> getSimilarMachines(Weapon currentWeapon, {int count = 5}) async {
    final allWeapons = await _dbService.getAllMachines();
    
    // 1. Find weapons of the same type (Guns, Jets, etc.)
    final sameType = allWeapons.where((w) => w.type == currentWeapon.type && w.id != currentWeapon.id).toList();

    // 2. Score them based on role similarity
    final scored = sameType.map((w) {
      int score = 0;
      if (w.role == currentWeapon.role) score += 10;
      
      final currentRoles = currentWeapon.role.toLowerCase().split(' ');
      final targetRoles = w.role.toLowerCase().split(' ');
      for (var r in currentRoles) {
        if (targetRoles.contains(r) && r.length > 3) score += 5;
      }
      
      if (w.country == currentWeapon.country) score += 2;

      return _ScoredWeapon(w, score);
    }).toList();

    scored.sort((a, b) => b.score.compareTo(a.score));
    
    return scored.map((s) => s.weapon).take(count).toList();
  }

  /// Clears the cached recommendations to force a refresh on next fetch.
  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastSuggestedDateKey);
    await prefs.remove(_lastSuggestedWeaponIdKey);
  }
}

class _ScoredWeapon {
  final Weapon weapon;
  final int score;
  _ScoredWeapon(this.weapon, this.score);
}
