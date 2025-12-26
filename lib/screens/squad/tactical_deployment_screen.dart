import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/models/war_map.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/models/tournament.dart'; // Added

class PlacedUnit {
  final Weapon weapon;
  final Offset position; // normalized 0.0-1.0 coords

  PlacedUnit({required this.weapon, required this.position});
}

// Renamed from WarPlaygroundScreen
class TacticalDeploymentScreen extends StatefulWidget {
  final Tournament? tournament; // Optional, creates generic playground if null

  const TacticalDeploymentScreen({super.key, this.tournament});

  @override
  State<TacticalDeploymentScreen> createState() => _TacticalDeploymentScreenState();
}

class _TacticalDeploymentScreenState extends State<TacticalDeploymentScreen> {
  late WarMap _selectedMap;
  List<Weapon> _availableWeapons = [];
  final List<PlacedUnit> _myArmy = [];
  bool _isLoading = true;
  String? _battleLog;
  bool _showBattleResult = false;
  bool _playerWon = false;

  @override
  void initState() {
    super.initState();
    _initMap();
    _loadWeapons();
  }

  void _initMap() {
      if (widget.tournament != null) {
          // Find map by ID or default
          _selectedMap = kWarMaps.firstWhere(
              (m) => m.id == widget.tournament!.warMapId, 
              orElse: () => kWarMaps.first
          );
      } else {
          _selectedMap = kWarMaps.first;
      }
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
      // Use Tournament restrictions if available, else Map restrictions
      List<String> allowed = _selectedMap.allowedDomains;
      if (widget.tournament != null) {
          // You might want to intersect them? For now trust map ID.
          // allowed = widget.tournament!.allowedForces; 
          // Assuming map IS the visual representation of restrictions.
      }
      
    return _availableWeapons.where((w) {
      final domain = _getDomainForType(w.type);
      return allowed.contains(domain);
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
      
      final candidates = List<Weapon>.from(_filteredWeapons);
      candidates.sort((a, b) => _calculateUnitPower(b, _selectedMap).compareTo(_calculateUnitPower(a, _selectedMap)));
      
      final topUnits = candidates.take(5).toList();
      
      final random = Random();
      for (var unit in topUnits) {
        double dx = 0.1 + random.nextDouble() * 0.8; 
        double dy = 0.2 + random.nextDouble() * 0.6;
        _myArmy.add(PlacedUnit(weapon: unit, position: Offset(dx, dy)));
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Auto-Deployed Elite Squad!"))
      );
    });
  }

  void _submitOrSimulate() async {
    if (widget.tournament != null) {
        // Real Mode: Submit to Firebase
        // Logic to update tournament roster...
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Squad Deployed to Tournament! (Mock)")));
        Navigator.pop(context); // Go back to Global Room
    } else {
        // Playground Mode: Simulate
        _simulateBattle();
    }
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
                   Column(
                       children: [
                            Text(widget.tournament?.name ?? "TACTICAL OPS", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            if (widget.tournament != null)
                                Text("DEPLOY PHASE", style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 10, letterSpacing: 1)),
                       ],
                   ),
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
                    Container(height: 4, width: 40, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("SQUAD COMPOSITION", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10, letterSpacing: 1)),
                              Text("${_myArmy.length}/5 UNITS", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text("EST. POWER", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10, letterSpacing: 1)),
                              Text("$_armyPower CP", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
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
                              onPressed: _myArmy.isEmpty ? null : _submitOrSimulate,
                              icon: Icon(widget.tournament != null ? Icons.send : Icons.gavel, size: 16),
                              label: Text(widget.tournament != null ? "CONFIRM SQUAD" : "SIMULATE"),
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
            Positioned.fill(
              child: Image.network(
                _selectedMap.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (c,e,s) => Container(color: Colors.black54),
              ),
            ),
            Positioned.fill(child: Container(color: Colors.black.withOpacity(0.3))),

            // Drop Target
            Positioned.fill(
              child: DragTarget<Weapon>(
                onWillAccept: (data) => _myArmy.length < 5,
                onAcceptWithDetails: (DragTargetDetails<Weapon> details) {
                   final RenderBox box = context.findRenderObject() as RenderBox;
                   final Offset localOffset = box.globalToLocal(details.offset);
                   double dx = localOffset.dx / constraints.maxWidth;
                   double dy = localOffset.dy / constraints.maxHeight;
                   dx = dx.clamp(0.05, 0.95);
                   dy = dy.clamp(0.05, 0.95);

                   setState(() {
                     _myArmy.add(PlacedUnit(weapon: details.data, position: Offset(dx, dy)));
                   });
                },
                builder: (context, _, __) => const SizedBox.shrink(),
              )
            ),
            
            // Render Placed Units
            ..._myArmy.map((unit) {
                return Positioned(
                    left: unit.position.dx * constraints.maxWidth - 25,
                    top: unit.position.dy * constraints.maxHeight - 25,
                    child: GestureDetector(
                        onTap: () { setState(() { _myArmy.remove(unit); }); },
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
                            ],
                        ),
                    ),
                );
            }),
          ],
        );
      }
    );
  }

  Widget _buildDraggableGrid() {
    final weapons = _filteredWeapons;
    
    if (weapons.isEmpty) return const Center(child: Text("No units available for this terrain", style: TextStyle(color: Colors.white54)));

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
        return Draggable<Weapon>(
          data: weapon,
          feedback: Opacity(
            opacity: 0.8,
            child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(image: CachedNetworkImageProvider(weapon.imageUrl), fit: BoxFit.cover),
                border: Border.all(color: AppColors.primary, width: 2),
              ),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.3, child: _buildGridItem(weapon)),
          child: _buildGridItem(weapon),
        );
      },
    );
  }
  
  Widget _buildGridItem(Weapon weapon) {
    return Container(
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: CachedNetworkImage(imageUrl: weapon.imageUrl, fit: BoxFit.cover, placeholder: (c,u)=>Container(color:Colors.black26)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(weapon.name, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleResult() {
     return Center(child: Text("SIMULATION COMPLETE", style: TextStyle(color: Colors.white)));
  }
}
