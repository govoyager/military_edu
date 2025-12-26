import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/tournament.dart';
import 'package:military_edu_app/models/squad.dart'; // Added
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:military_edu_app/services/squad_service.dart';

class TournamentListScreen extends StatefulWidget {
  const TournamentListScreen({super.key});

  @override
  State<TournamentListScreen> createState() => _TournamentListScreenState();
}

class _TournamentListScreenState extends State<TournamentListScreen> {
  // Filters
  String? _selectedForce;
  String? _selectedTheater;
  
  // Available Options
  final List<String> _forces = ['Armed Forces', 'Navy', 'Airforce', 'Marines'];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text("ACTIVE OPERATIONS", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: Colors.white54,
            labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: "SOLO OPS"),
              Tab(text: "SQUAD OPS"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTabContent(type: 'solo'),
            _buildTabContent(type: 'squad'),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent({required String type}) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        // stream profile
        return StreamBuilder<UserProfile>(
          stream: auth.currentUser != null 
             ? DatabaseService().getProfile(auth.currentUser!.uid) 
             : Stream.empty(),
          builder: (context, userSnap) {
             final user = userSnap.data;
             
             // If squad op, stream squad data
             if (type == 'squad' && user?.squadId != null) {
               return StreamBuilder<Squad?>(
                 stream: SquadService().streamSquad(user!.squadId!),
                 builder: (context, squadSnap) {
                   final squad = squadSnap.data;
                   return _buildFilteredList(type, user, squad);
                 }
               );
             } else {
               // Solo or No Squad
               return _buildFilteredList(type, user, null);
             }
          }
        );
      }
    );
  }

  Widget _buildFilteredList(String type, UserProfile? user, Squad? squad) {
    return StreamBuilder<List<Tournament>>(
      stream: DatabaseService().getTournamentsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState();
        }
        
        // 1. Filter by Type
        var filteredList = snapshot.data!.where((t) => t.type == type).toList();
        
        if (filteredList.isEmpty) {
          return _buildEmptyState("No ${type.toUpperCase()} Operations Active");
        }

        // 2. Extract Available Filter Options (Dynamic)
        final availableTheaters = filteredList.map((t) => t.location).toSet().toList()..sort();
        
        // 3. User & logic filters
        if (user != null) {
          if (type == 'solo') {
             // Filter by Rank (Strict Bracketing)
             filteredList = filteredList.where((t) => user.rankIndex == t.minRankIndex).toList();
          } else if (type == 'squad') {
             // Filter by Squad Power
             // If user has no squad, they see 0+ Ops (if any) or see nothing?
             // Let's assume they see Ops requiring 0 Power if they have no squad.
             final power = squad?.squadPower ?? 0;
             filteredList = filteredList.where((t) => power >= t.minSquadPower).toList();
          }
        }

        // 4. UI Filters
        if (_selectedForce != null) {
          filteredList = filteredList.where((t) => t.allowedForces.contains(_selectedForce)).toList();
        }
        if (_selectedTheater != null) {
          filteredList = filteredList.where((t) => t.location == _selectedTheater).toList();
        }

        return Column(
          children: [
            // Filter Bar
            _buildFilterBar(availableTheaters),
            
            // List
            Expanded(
              child: filteredList.isEmpty 
               ? _buildEmptyState("No Compatible Operations Found")
               : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    final tournament = filteredList[index];
                    return _buildTournamentCard(context, tournament, user);
                  },
                ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(List<String> theaters) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.black12,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
             // Force Filter
             DropdownButton<String>(
               value: _selectedForce,
               hint: Text("All Forces", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
               dropdownColor: AppColors.cardDark,
               underline: Container(),
               icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
               style: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
               items: [
                 const DropdownMenuItem<String>(value: null, child: Text("All Forces")),
                 ..._forces.map((f) => DropdownMenuItem(value: f, child: Text(f))),
               ],
               onChanged: (val) => setState(() => _selectedForce = val),
             ),
             const SizedBox(width: 16),
             // Theater Filter
             DropdownButton<String>(
               value: theaters.contains(_selectedTheater) ? _selectedTheater : null,
               hint: Text("All Theaters", style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12)),
               dropdownColor: AppColors.cardDark,
               underline: Container(),
               icon: const Icon(Icons.map, color: AppColors.primary),
               style: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
               items: [
                 const DropdownMenuItem<String>(value: null, child: Text("All Theaters")),
                 ...theaters.map((t) => DropdownMenuItem(value: t, child: Text(t))),
               ],
               onChanged: (val) => setState(() => _selectedTheater = val),
             ),
             
             if (_selectedForce != null || _selectedTheater != null) ...[
               const SizedBox(width: 16),
               IconButton(
                 icon: const Icon(Icons.close, color: Colors.redAccent, size: 16),
                 onPressed: () => setState(() { _selectedForce = null; _selectedTheater = null; }),
               )
             ]
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState([String msg = "No Active Operations Found"]) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
           const Icon(Icons.public_off, size: 48, color: Colors.white10),
           const SizedBox(height: 16),
           Text(msg, style: GoogleFonts.outfit(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildTournamentCard(BuildContext context, Tournament tournament, UserProfile? user) {
    return CompactTournamentCard(tournament: tournament, user: user);
  }

  Widget _buildPrizeItem(String label, int amount, Color color) {
    // Unused in new card, but kept just in case or deleted?
    // Let's delete it if not used. 
    return const SizedBox.shrink(); 
  }

  void _showRosterSelectionDialog(BuildContext context, String squadId, String userId, Tournament tournament) {
    showDialog(
      context: context,
      builder: (context) => _RosterSelectionDialog(squadId: squadId, userId: userId, tournament: tournament),
    );
  }
}

class CompactTournamentCard extends StatefulWidget {
  final Tournament tournament;
  final UserProfile? user;

  const CompactTournamentCard({super.key, required this.tournament, this.user});

  @override
  State<CompactTournamentCard> createState() => _CompactTournamentCardState();
}

class _CompactTournamentCardState extends State<CompactTournamentCard> with SingleTickerProviderStateMixin {
  late Duration _timeLeft;
  // ignore: unused_field
  late final AnimationController _controller; // Optional for pulse effect if needed later

  @override
  void initState() {
    super.initState();
    _updateTime();
    // Update every minute (or second if critical) - let's do real-time ticking
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
    _controller.addListener(() {
      if (mounted) {
         setState(() {
           _updateTime();
         });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateTime() {
    final now = DateTime.now();
    if (now.isAfter(widget.tournament.deadline)) {
      _timeLeft = Duration.zero;
    } else {
      _timeLeft = widget.tournament.deadline.difference(now);
    }
  }
  
  String _formatDuration(Duration d) {
    if (d.inSeconds <= 0) return "CLOSED";
    final days = d.inDays;
    final hours = d.inHours % 24;
    final mins = d.inMinutes % 60;
    final secs = d.inSeconds % 60;
    
    if (days > 0) return "${days}d ${hours}h ${mins}m";
    return "${hours}h ${mins}m ${secs}s";
  }

  Color _getTimerColor() {
    if (_timeLeft.inSeconds <= 0) return Colors.red;
    if (_timeLeft.inDays < 1) return Colors.orangeAccent;
    return Colors.greenAccent;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;
    final totalPrize = (t.prizes['1st'] ?? 0) + (t.prizes['2nd'] ?? 0) + (t.prizes['3rd'] ?? 0);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Darker cleaner bg
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          // Header Row: Name | Timer
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        t.type == 'solo' ? Icons.person : Icons.group, 
                        color: t.type == 'solo' ? Colors.orange : AppColors.primary, 
                        size: 16
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(t.name.toUpperCase(), 
                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getTimerColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: _getTimerColor().withOpacity(0.3))
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.timer, size: 12, color: _getTimerColor()),
                      const SizedBox(width: 4),
                      Text(_formatDuration(_timeLeft), style: GoogleFonts.sourceCodePro(color: _getTimerColor(), fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          Divider(color: Colors.white.withOpacity(0.05), height: 1),

          // Body Row: Details + Prizes
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start, // Align to top
              children: [
                 // Left Side: Meta
                 Expanded(
                   flex: 3,
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                        _buildMetaRow(Icons.map, t.location),
                        const SizedBox(height: 4),
                        // Forces (Wrappable)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.military_tech, size: 12, color: Colors.white54),
                            const SizedBox(width: 6),
                            Expanded(child: Text(t.allowedForces.join(", "), style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12, height: 1.3))),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (t.type == 'solo' && t.minRankIndex > 0)
                           _buildMetaRow(Icons.star, "Rank: ${MilitaryRank.ranks[t.minRankIndex].title}+", color: Colors.amber),
                        if (t.type == 'squad' && t.minSquadPower > 0)
                           _buildMetaRow(Icons.bolt, "Min Power: ${t.minSquadPower}", color: Colors.amber),
                     ],
                   ),
                 ),
                 
                 // Right Side: Prize
                 Expanded(
                   flex: 2,
                   child: Container(
                     padding: const EdgeInsets.all(8),
                     decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8)),
                     child: Column(
                       children: [
                         Text("PRIZE POOL", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10)),
                         Text("$totalPrize R", style: GoogleFonts.outfit(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                         if (t.entryFee > 0) ...[
                            const SizedBox(height: 4),
                            Container(height: 1, width: 40, color: Colors.white10),
                            const SizedBox(height: 4),
                            Text("ENTRY FEE", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 8)),
                            Text("${t.entryFee} R", style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                         ] else ...[
                            const SizedBox(height: 4),
                             Text("FREE ENTRY", style: GoogleFonts.outfit(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                         ]
                       ],
                     ),
                   )
                 )
              ],
            ),
          ),
          
          // Action Footer
          _buildActionFooter(context, t),
        ],
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String text, {Color color = Colors.white54}) {
      return Row(
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(color: color, fontSize: 12))),
        ],
      );
  }

  Widget _buildActionFooter(BuildContext context, Tournament t) {
     final user = widget.user;
     // Resolve User Status
     bool isParticipant = false;
     if (user != null) {
       if (t.type == 'solo') {
         isParticipant = t.participantIds.contains(user.uid);
       } else {
         isParticipant = user.squadId != null && t.participantIds.contains(user.squadId);
       }
     }
     
     final isClosed = _timeLeft == Duration.zero;

     if (isParticipant) {
       return InkWell(
         onTap: isClosed ? null : () => _deregister(context, t),
         child: Container(
           width: double.infinity,
           padding: const EdgeInsets.symmetric(vertical: 10),
           decoration: BoxDecoration(
             color: isClosed ? Colors.green.withOpacity(0.1) : Colors.redAccent.withOpacity(0.1),
             borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
           ),
           child: Center(
             child: Text(
               isClosed ? "DEPLOYMENT LOCKED" : "WITHDRAW OPERATION", 
               style: GoogleFonts.outfit(
                 color: isClosed ? Colors.green : Colors.redAccent, 
                 fontWeight: FontWeight.bold, fontSize: 12
               )
             ),
           ),
         ),
       );
     }
     
     if (isClosed) {
       return Container(
           width: double.infinity,
           padding: const EdgeInsets.symmetric(vertical: 10),
           decoration: BoxDecoration(
             color: Colors.grey.withOpacity(0.1),
             borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
           ),
           child: Center(child: Text("REGISTRATION CLOSED", style: GoogleFonts.outfit(color: Colors.white38, fontWeight: FontWeight.bold, fontSize: 12))),
       );
     }

     return InkWell(
         onTap: () => _register(context, t),
         child: Container(
           width: double.infinity,
           padding: const EdgeInsets.symmetric(vertical: 12), // Slightly taller for call to action
           decoration: BoxDecoration(
             color: AppColors.primary,
             borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
           ),
           child: Center(
             child: Text(
               t.type == 'solo' ? "JOIN SOLO OPERATION" : "REGISTER SQUAD ROSTER", 
               style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)
             ),
           ),
         ),
       );
  }

  Future<void> _register(BuildContext context, Tournament t) async {
     final user = widget.user;
     if (user == null) return;
     
     if (t.type == 'solo') {
        final error = await DatabaseService().registerSoloForTournament(t.id, user.uid);
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(
             content: Text(error == null ? "Joined Solo Operation!" : error), 
             backgroundColor: error == null ? Colors.green : Colors.red
           ));
        }
     } else {
        if (user.squadId == null) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("You must join a squad first!"), backgroundColor: Colors.red));
            return;
        }
        // Open Roster Dialog via Global Function (or static access if refactored, but Context works)
        // Accessing private method from parent state is tricky if we move class out, but here same file.
        // Actually, we can't access parent private method _showRosterSelectionDialog easily.
        // We should move _showRosterSelectionDialog to be a static method or mixin, or duplicate/move code inside this file.
        // Let's instantiate the Dialog directly here.
        showDialog(
          context: context,
          builder: (context) => _RosterSelectionDialog(squadId: user.squadId!, userId: user.uid, tournament: t),
        );
     }
  }

  Future<void> _deregister(BuildContext context, Tournament t) async {
     final user = widget.user;
     if (user == null) return;
     final pid = t.type == 'solo' ? user.uid : user.squadId!;
     
     final error = await DatabaseService().deregisterFromTournament(t.id, pid);
     if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(
             content: Text(error == null ? "Withdrawn from Operation." : error), 
             backgroundColor: error == null ? Colors.orange : Colors.red
         ));
     }
  }
}


class _RosterSelectionDialog extends StatefulWidget {
  final String squadId;
  final String userId;
  final Tournament tournament;

  const _RosterSelectionDialog({required this.squadId, required this.userId, required this.tournament});

  @override
  State<_RosterSelectionDialog> createState() => _RosterSelectionDialogState();
}

class _RosterSelectionDialogState extends State<_RosterSelectionDialog> {
  final List<String> _selectedIds = [];
  late Future<List<UserProfile>> _membersFuture;

  @override
  void initState() {
    super.initState();
    _membersFuture = _fetchSquadMembers();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<UserProfile>>(
      future: _membersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
           return const AlertDialog(backgroundColor: AppColors.cardDark, content: SizedBox(height: 100, child: Center(child: CircularProgressIndicator())));
        }
        
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
           return AlertDialog(
             backgroundColor: AppColors.cardDark,
             title: Text("Error", style: GoogleFonts.outfit(color: Colors.red)),
             content: Text("Could not load squad members.", style: GoogleFonts.outfit(color: Colors.white)),
           );
        }

        final members = snapshot.data!;
        // Auto-select leader (self)
        if (_selectedIds.isEmpty && members.any((m) => m.uid == widget.userId)) {
           _selectedIds.add(widget.userId);
        }

        return AlertDialog(
          backgroundColor: AppColors.cardDark,
          title: Text("Select Active Roster", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Select 4-10 Operatives", style: GoogleFonts.outfit(color: Colors.amber, fontSize: 12)),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: members.length,
                    itemBuilder: (context, index) {
                      final member = members[index];
                      final isSelected = _selectedIds.contains(member.uid);
                      
                      return CheckboxListTile(
                        value: isSelected,
                        title: Text(member.surname, style: GoogleFonts.outfit(color: Colors.white)),
                        subtitle: Text(member.role.toUpperCase().replaceAll('_', ' '), style: GoogleFonts.outfit(color: Colors.white54, fontSize: 10)),
                        activeColor: AppColors.primary,
                        checkColor: Colors.white,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              if (_selectedIds.length < 10) {
                                _selectedIds.add(member.uid);
                              }
                            } else {
                              _selectedIds.remove(member.uid);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text("${_selectedIds.length} / 10 Selected", style: GoogleFonts.outfit(color: Colors.white70)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
            ElevatedButton(
              onPressed: (_selectedIds.length >= 4 && _selectedIds.length <= 10) 
                ? () async {
                    Navigator.pop(context); // Close Dialog
                    _register(context); // Call register
                  }
                : null,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text("CONFIRM ROSTER", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<List<UserProfile>> _fetchSquadMembers() async {
    try {
      final squad = await SquadService().streamSquad(widget.squadId).first;
      if (squad == null) return [];
      return await SquadService().getSquadMembers(squad.memberIds);
    } catch (e) {
      print("Error fetching squad members: $e");
      return [];
    }
  }
  
  Future<void> _register(BuildContext context) async {
     final error = await DatabaseService().registerSquadForTournament(widget.tournament.id, widget.squadId, widget.userId, _selectedIds);
     if (context.mounted) {
       if (error != null) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
       } else {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Roster Confirmed! Squad Registered."), backgroundColor: Colors.green));
       }
     }
  }
}
