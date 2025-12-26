import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:military_edu_app/models/tournament.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/screens/squad/tactical_deployment_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:military_edu_app/utils/war_locations.dart';

class GlobalWarRoomScreen extends StatefulWidget {
  const GlobalWarRoomScreen({super.key});

  @override
  State<GlobalWarRoomScreen> createState() => _GlobalWarRoomScreenState();
}

class _GlobalWarRoomScreenState extends State<GlobalWarRoomScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  List<Tournament> _tournaments = [];
  Set<Marker> _markers = {};
  Tournament? _selectedTournament;
  StreamSubscription? _tournamentSubscription;
  UserProfile? _userProfile;
  final String _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';



  // Initial Camera: India ("War Room View" - Tilted)
  // 22.0, 79.0 is roughly center.
  static const CameraPosition _kIndiaView = CameraPosition(
    target: LatLng(22.5937, 78.9629), // Center of India
    zoom: 5.0, 
    tilt: 60.0, // Max Tilt for 3D effect
    bearing: 0.0,
  );
  
  @override
  void initState() {
    super.initState();
    _initData();
  }
  
  void _initData() async {
      // 1. Fetch User Profile for Rank
      if (_currentUserId.isNotEmpty) {
          _userProfile = await DatabaseService().getUserProfile(_currentUserId);
      }
      
      // 2. Listen to Stream for Real-time Updates
      _tournamentSubscription = DatabaseService().getTournamentsStream().listen((allTournaments) {
          _filterAndDisplayTournaments(allTournaments);
      });
  }
  
  void _filterAndDisplayTournaments(List<Tournament> allTournaments) {
    if (!mounted) return;
    
    // Default to Recruit (0) if profile fetch failed
    final userRank = _userProfile?.rankIndex ?? 0;
    
    // Filter Logic:
    // 1. Status is 'open'
    // 2. Min Rank Requirement met
    
    final validTournaments = allTournaments.where((t) {
        // Status Check (assuming 'status' field exists and 'open' is the key)
        bool isOpen = t.status == 'open';
        // Rank Check
        bool rankMet = userRank >= t.minRankIndex;
        
        return isOpen && rankMet;
    }).toList();
    
    print("🌍 [GlobalWarRoom] Stream Update: ${allTournaments.length} raw -> ${validTournaments.length} filtered (Rank $userRank)");
    
    setState(() {
        _tournaments = validTournaments;
        // If we had no real data, maybe show mock? 
        // User asked for "Refresh on open" and "deleted data gone".
        // If we show mock data when list is empty, deleted data technically "comes back" as mock data.
        // So let's ONLY show Mock Data if the DATABASE is completely empty or error?
        // Actually, if user deletes a tournament, validTournaments shrinks.
        // We should clear the markers.
        
        if (_tournaments.isEmpty && allTournaments.isEmpty) {
             // Only show Mock if DB is empty to avoid blank screen during dev
             // But for production logic as requested: "even after deleting... data reflected".
             // This implies he wants it gone. So NO mocks if filtered list is empty but stream was active.
             // I will keep mocks DISABLED for now to strictly follow "refresh" behavior.
             // Unless I strictly detect "No Internet" or "First Run".
             // Let's rely on real data.
        }

        _markers = _tournaments.map((t) {
            // Priority 1: Check Predefined War Locations
            LatLng? coords = WarLocations.getCoordinates(t.location);
            
            // Priority 2: Use Database Coordinates if valid
            if (coords == null) {
                if (t.latitude.abs() > 0.1 && t.longitude.abs() > 0.1) {
                    coords = LatLng(t.latitude, t.longitude);
                }
            }
            
            // If still null, we skip pin or put in center (Skipping for now to avoid bad data)
            if (coords == null) return null;

            return Marker(
                markerId: MarkerId(t.id),
                position: coords,
                // Use a default colored marker or maybe different colors for diff types
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    t.type == 'solo' ? BitmapDescriptor.hueAzure : BitmapDescriptor.hueRed
                ),
                infoWindow: InfoWindow(title: t.name, snippet: "Rank: ${t.minRankIndex} | ${t.location}"),
                onTap: () {
                    setState(() {
                         _selectedTournament = t;
                    });
                }
            );
        }).where((m) => m != null).cast<Marker>().toSet();
    });
  }

  @override
  void dispose() {
    _tournamentSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
            // Google Map Background
            GoogleMap(
                mapType: MapType.satellite, 
                initialCameraPosition: _kIndiaView,
                onMapCreated: (GoogleMapController controller) async {
                    _controller.complete(controller);
                    // FIX: Delay camera move to ensure Map is fully initialized and "wakes up"
                    await Future.delayed(const Duration(milliseconds: 500));
                    try {
                        controller.animateCamera(CameraUpdate.newCameraPosition(_kIndiaView));
                        // Force a second update to ensure Tilt is applied if the first one was 2D
                        await Future.delayed(const Duration(milliseconds: 200));
                         controller.animateCamera(CameraUpdate.newCameraPosition(_kIndiaView));
                    } catch (e) {
                        print("Error animating camera: $e");
                    }
                },
                markers: _markers,
                scrollGesturesEnabled: true,
                zoomGesturesEnabled: true,
                tiltGesturesEnabled: true,
                rotateGesturesEnabled: true,
                compassEnabled: true,
                mapToolbarEnabled: false,
                buildingsEnabled: true,
                trafficEnabled: false,
                indoorViewEnabled: false, 
                myLocationEnabled: false,
                minMaxZoomPreference: const MinMaxZoomPreference(4, 20),
            ),
            
            // Loading Overlay (Initial only)
            if (_tournaments.isEmpty && _tournamentSubscription == null)
                 const Center(child: CircularProgressIndicator()),

            // Header
            SafeArea(
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                            Container(
                                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                                child: IconButton(
                                    icon: const Icon(Icons.arrow_back, color: Colors.white), 
                                    onPressed: () => Navigator.pop(context)
                                ),
                            ),
                            Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                    color: Colors.black54, 
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.primary.withOpacity(0.5))
                                ),
                                child: Text(
                                    "WAR ROOM [${_userProfile?.surname ?? 'COMMANDER'}]", 
                                    style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.bold)
                                ),
                            ),
                            // Map Control (Reset View)
                            Container(
                                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                                child: IconButton(
                                    icon: const Icon(Icons.center_focus_strong, color: Colors.white), 
                                    onPressed: () async {
                                        final GoogleMapController controller = await _controller.future;
                                        controller.animateCamera(CameraUpdate.newCameraPosition(_kIndiaView));
                                    }
                                ),
                            ),
                        ],
                    ),
                ),
            ),
            
            // Briefing Panel (Bottom)
            if (_selectedTournament != null)
                _buildBriefingPanel(),
        ],
      ),
    );
  }

  Widget _buildBriefingPanel() {
      final t = _selectedTournament!;
      return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withOpacity(0.95), // Slight transparence
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primary, width: 1),
                  boxShadow: [BoxShadow(color: Colors.black87, blurRadius: 20, offset: Offset(0, 10))]
              ),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                              Text("MISSION BRIEFING", style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)),
                              GestureDetector(
                                  onTap: () => setState(() => _selectedTournament = null),
                                  child: const Icon(Icons.close, color: Colors.white54, size: 20)
                              ),
                          ],
                      ),
                      const SizedBox(height: 8),
                      Text(t.name.toUpperCase(), style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      Row(
                          children: [
                              const Icon(Icons.location_on, size: 12, color: Colors.redAccent),
                              const SizedBox(width: 4),
                              Text(t.location, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
                          ],
                      ),
                      const SizedBox(height: 12),
                      Text(t.description, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14)),
                       const SizedBox(height: 8),
                       Text("Required Rank: ${t.minRankIndex}", style: const TextStyle(color: Colors.amber, fontSize: 12)),
                      const SizedBox(height: 16),
                      // Tags
                      Wrap(
                          spacing: 8,
                          children: t.allowedForces.map((f) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(4)),
                              child: Text(f.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          )).toList(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                              onPressed: () {
                                  // Navigate to Tactical View
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => TacticalDeploymentScreen(tournament: t)));
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 10,
                                  shadowColor: Colors.redAccent.withOpacity(0.4),
                              ),
                              child: const Text("DEPLOY SQUAD", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                          ),
                      ),
                  ],
              ),
          ),
      );
  }
}
