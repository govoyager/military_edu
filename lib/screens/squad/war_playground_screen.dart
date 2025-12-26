import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/war_map.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';

// Helper class for positioned units
class PlacedUnit {
  final Weapon weapon;
  final Offset position; // normalized 0.0-1.0 coords

  PlacedUnit({required this.weapon, required this.position});
}

class WarPlaygroundScreen extends StatefulWidget {
  const WarPlaygroundScreen({super.key});

  @override
  State<WarPlaygroundScreen> createState() => _WarPlaygroundScreenState();
}

class _WarPlaygroundScreenState extends State<WarPlaygroundScreen> {
  WarMap _selectedMap = kWarMaps.first;
  List<Weapon> _availableWeapons = [];
  
  // Changed from List<Weapon> to List<PlacedUnit>
  final List<PlacedUnit> _myArmy = [];
  
  bool _isLoading = true;
  String? _battleLog;
  bool _showBattleResult = false;
  bool _playerWon = false;

  @override
  void initState() {
    super.initState();
    _loadWeapons();
  }

  Future<void> _loadWeapons() async {
    final all = await DatabaseService().getAllMachines();
    if (mounted) {
      setState(() {
        _availableWeapons = all;
        _isLoading = false;
      });
    }
  }

  // --- Logic Helpers ---

  String _getDomainForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('jet') || t.contains('helicopter') || t.contains('plane') || t.contains('drone') || t.contains('air')) return 'Air';
    if (t.contains('ship') || t.contains('submarine') || t.contains('carrier') || t.contains('navy')) return 'Sea';
    return 'Land';
  }

  List<Weapon> get _filteredWeapons {
    return _availableWeapons.where((w) {
      final domain = _getDomainForType(w.type);
      return _selectedMap.allowedDomains.contains(domain);
    }).toList();
  }

  int get _armyPower {
    return _myArmy.fold(0, (sum, unit) => sum + _calculateUnitPower(unit.weapon, _selectedMap));
  }

  int _calculateUnitPower(Weapon w, WarMap map) {
    int base = 100;
    if (w.type.toLowerCase().contains('tank')) base = 150;
    if (w.type.toLowerCase().contains('jet')) base = 200;
    if (w.type.toLowerCase().contains('ship')) base = 250;
    if (w.type.toLowerCase().contains('nuclear')) base = 1000;

    double multiplier = 1.0;
    map.typeBonuses.forEach((key, bonus) {
      if (w.type.toLowerCase().contains(key.toLowerCase())) {
        multiplier = bonus;
      }
    });

    return (base * multiplier).round();
  }

  void _autoDeploy() {
    setState(() {
      _myArmy.clear();
      _showBattleResult = false;
      
      // Get valid weapons and sort by power descending
      final candidates = List<Weapon>.from(_filteredWeapons);
      candidates.sort((a, b) => _calculateUnitPower(b, _selectedMap).compareTo(_calculateUnitPower(a, _selectedMap)));
      
      // Take top 5
      final topUnits = candidates.take(5).toList();
      
      // Assign random positions
      final random = Random();
      for (var unit in topUnits) {
        // Keep within 10%-90% of map to avoid edge clipping
        double dx = 0.1 + random.nextDouble() * 0.8; 
        double dy = 0.2 + random.nextDouble() * 0.6;
        _myArmy.add(PlacedUnit(weapon: unit, position: Offset(dx, dy)));
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Auto-Deployed Elite Squad!"))
      );
    });
  }

  void _simulateBattle() async {
    setState(() {
      _isLoading = true;
      _showBattleResult = false;
    });

    await Future.delayed(const Duration(seconds: 2));
    
    final playerPower = _armyPower;
    final randomFactor = 0.7 + (Random().nextDouble() * 0.6);
    final enemyPower = (playerPower * randomFactor).round();

    final won = playerPower > enemyPower;

    setState(() {
      _isLoading = false;
      _showBattleResult = true;
      _playerWon = won;
      _battleLog = 
          "BATTLE REPORT: ${_selectedMap.name.toUpperCase()}\n\n"
          "YOUR FORCES:\n"
          "Power: $playerPower\n"
          "Units: ${_myArmy.length}\n\n"
          "ENEMY FORCES:\n"
          "Power: $enemyPower\n"
          "Units: UNKNOWN\n\n"
          "OUTCOME: ${won ? 'VICTORY' : 'DEFEAT'}";
    });
  }

  // --- UI Builders ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
                   Text("WAR ROOM", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                   IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: () {
                     setState(() {
                       _myArmy.clear();
                       _showBattleResult = false;
                     });
                   }),
                ],
              ),
            ),
            
            // Map Area (Drag Target)
            Expanded(
              flex: 5,
              child: _buildInteractiveMap(),
            ),

            // Controls & Selection
            Expanded(
              flex: 4,
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF121212),
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                  boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, -5))],
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // Drawer Handle
                    Container(height: 4, width: 40, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    
                    // Stats Bar
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("DEPLOYED FORCES", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10, letterSpacing: 1)),
                              Text("${_myArmy.length}/5 UNITS", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text("COMBAT POWER", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10, letterSpacing: 1)),
                              Text("$_armyPower CP", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Buttons
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _autoDeploy,
                              icon: const Icon(Icons.auto_fix_high, size: 16),
                              label: const Text("AUTO DEPLOY"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white10,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _myArmy.isEmpty ? null : _simulateBattle,
                              icon: const Icon(Icons.gavel, size: 16),
                              label: const Text("SIMULATE"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Divider(color: Colors.white10),
                    
                    // Unit Grid
                    Expanded(
                      child: _showBattleResult ? _buildBattleResult() : _buildDraggableGrid(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveMap() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            // Map Background
            Positioned.fill(
              child: Image.network(
                _selectedMap.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (c,e,s) => Container(color: Colors.black54),
              ),
            ),
             // Map Overlay
            Positioned.fill(child: Container(color: Colors.black.withOpacity(0.3))),

            // Map Selector (Floating Top Center)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: DropdownButton<WarMap>(
                  value: _selectedMap,
                  dropdownColor: Colors.black87,
                  underline: const SizedBox(),
                  icon: const Icon(Icons.map, color: Colors.white70, size: 16),
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                  items: kWarMaps.map((map) => DropdownMenuItem(value: map, child: Text(map.name))).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                         _selectedMap = val;
                         _myArmy.clear(); // Clear army on map change
                         _showBattleResult = false;
                      });
                    }
                  },
                ),
              ),
            ),

            // Drop Target Layer
            Positioned.fill(
              child: DragTarget<Weapon>(
                onWillAccept: (data) => _myArmy.length < 5,
                onAcceptWithDetails: (details) {
                  // Calculate relative position based on where user dropped in the Stack
                  final renderBox = context.findRenderObject() as RenderBox;
                  final localPos = renderBox.globalToLocal(details.offset);
                  
                  // Need to account for the fact that 'context' here is the Scaffold/Body, 
                  // but we want relative to this LayoutBuilder. 
                  // Simplification: Use local position within the DragTarget if possible, 
                  // but DragTarget details gives global.
                  
                  // Let's rely on LayoutBuilder constraints.
                  // We need the offset relative to the Top-Left of this Stack.
                  // Since we are inside SafeArea > Column > Expanded... calculating precise global offset is tricky.
                  // BETTER APPROACH: Use details.offset (Global) - (Global Position of this Stack).
                  
                  // Limitations of stateless math here. We'll use a rough approximation or a post-frame check?
                  // Actually, just using `details.offset` relative to the RenderBox of the Stack IS the way.
                },
                builder: (context, candidateData, rejectedData) {
                  return Stack(
                    children: [
                      // Render Placed Units
                      ..._myArmy.map((unit) {
                        return Positioned(
                          left: unit.position.dx * constraints.maxWidth - 25, // Centered (icon width 50)
                          top: unit.position.dy * constraints.maxHeight - 25,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _myArmy.remove(unit);
                              });
                            },
                            child: Column(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.primary, width: 2),
                                    boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 4)],
                                    image: DecorationImage(
                                      image: CachedNetworkImageProvider(unit.weapon.imageUrl),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  color: Colors.black87,
                                  child: Text(unit.weapon.name, style: const TextStyle(color: Colors.white, fontSize: 8)),
                                )
                              ],
                            ),
                          ),
                        );
                      }),
                      
                      // Drop Zone Highlight
                      if (candidateData.isNotEmpty)
                        Container(
                          color: AppColors.primary.withOpacity(0.2),
                          child: Center(
                            child: Text("DROP TO DEPLOY", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
                          ),
                        ),
                    ],
                  );
                },
                // Updated onAccept to handle positioning properly:
                onAccept: (data) {}, // We use onAcceptWithDetails below inside the builder? No, DragTarget properties are at top level.
              ),
            ),
            
            // Re-declaring DragTarget properly to capture details
            Positioned.fill(
              child: DragTarget<Weapon>(
                onWillAccept: (data) => _myArmy.length < 5,
                onAcceptWithDetails: (DragTargetDetails<Weapon> details) {
                   // Get the render box of the stack
                   final RenderBox box = context.findRenderObject() as RenderBox;
                   final Offset localOffset = box.globalToLocal(details.offset);
                   
                   // Normalize
                   double dx = localOffset.dx / constraints.maxWidth;
                   double dy = localOffset.dy / constraints.maxHeight;
                   
                   // Clamp
                   dx = dx.clamp(0.05, 0.95);
                   dy = dy.clamp(0.05, 0.95);

                   setState(() {
                     _myArmy.add(PlacedUnit(weapon: details.data, position: Offset(dx, dy)));
                   });
                },
                builder: (context, _, __) => const SizedBox.shrink(), // Invisible hit test layer
              )
            ),
          ],
        );
      }
    );
  }

  Widget _buildDraggableGrid() {
    final weapons = _filteredWeapons;
    
    if (weapons.isEmpty) {
      // Show loading or empty
      if (_isLoading) return const Center(child: CircularProgressIndicator());
      return const Center(child: Text("No units available", style: TextStyle(color: Colors.white54)));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: weapons.length,
      itemBuilder: (context, index) {
        final weapon = weapons[index];
        // Check if already deployed (simple check by ID? PlacedUnit wraps it, so we can allow duplicates or not. 
        // Realistically, unique units usually. Let's prevent dupe deployment of same instance ID).
        // Since dummy data uses same IDs, we allow multiples for fun.
        
        return Draggable<Weapon>(
          data: weapon,
          feedback: Opacity(
            opacity: 0.8,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: CachedNetworkImageProvider(weapon.imageUrl),
                  fit: BoxFit.cover,
                ),
                border: Border.all(color: AppColors.primary, width: 2),
              ),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.3,
            child: _buildGridItem(weapon),
          ),
          child: _buildGridItem(weapon),
        );
      },
    );
  }
  
  Widget _buildGridItem(Weapon weapon) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: CachedNetworkImage(
                imageUrl: weapon.imageUrl,
                fit: BoxFit.cover,
                placeholder: (c, u) => Container(color: Colors.black26),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              weapon.name,
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleResult() {
     return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _playerWon ? Colors.green : Colors.red),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_playerWon ? Icons.emoji_events : Icons.warning, size: 60, color: _playerWon ? Colors.amber : Colors.red),
            const SizedBox(height: 16),
            Text(_playerWon ? "VICTORY" : "DEFEAT", 
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text(_battleLog ?? '', style: GoogleFonts.shareTechMono(color: Colors.white70)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() { _showBattleResult = false; });
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white24),
              child: const Text("CLOSE REPORT"),
            )
          ],
        ),
      ),
    );
  }
}
