import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/models/tournament.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/screens/squad/tournament_detail_screen.dart';
import 'package:military_edu_app/models/user_profile.dart';
import 'package:intl/intl.dart';

class TournamentAdminScreen extends StatefulWidget {
  const TournamentAdminScreen({super.key});

  @override
  State<TournamentAdminScreen> createState() => _TournamentAdminScreenState();
}

class _TournamentAdminScreenState extends State<TournamentAdminScreen> {
  @override
  void initState() {
    super.initState();
    DatabaseService().checkTournamentDeadlines(); 
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text("TOURNAMENT CONTROL", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: Colors.white54,
            labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: "SOLO CONTROL"),
              Tab(text: "SQUAD CONTROL"),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text("NEW OPERATION", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const TournamentFormScreen()));
          },
        ),
        body: TabBarView(
          children: [
            _buildCategoryList('solo'),
            _buildCategoryList('squad'),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryList(String type) {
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
        final filteredList = snapshot.data!.where((t) => t.type == type).toList();
        if (filteredList.isEmpty) return _buildEmptyState("No Categories Found");

        // 2. Group by Key
        final Map<int, List<Tournament>> groupedOps = {};
        for (var t in filteredList) {
          final key = (type == 'solo') ? t.minRankIndex : t.minSquadPower;
          if (!groupedOps.containsKey(key)) {
            groupedOps[key] = [];
          }
          groupedOps[key]!.add(t);
        }

        final sortedKeys = groupedOps.keys.toList()..sort();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sortedKeys.length,
          itemBuilder: (context, index) {
            final key = sortedKeys[index];
            final ops = groupedOps[key]!;
            final count = ops.length;
            
            // Resolve Display Data
            String title;
            String subtitle;
            String iconAsset; // For custom rank icons
            IconData? iconData;

            if (type == 'solo') {
               final rank = (key < MilitaryRank.ranks.length) ? MilitaryRank.ranks[key] : MilitaryRank.ranks[0];
               title = rank.title.toUpperCase();
               subtitle = "Minimum Rank Requirement";
               iconAsset = rank.icon;
               iconData = null;
            } else {
               title = "SQUAD POWER: $key+";
               subtitle = "Unit Strength Class";
               iconAsset = '';
               iconData = Icons.bolt;
            }

            return GestureDetector(
              onTap: () {
                 Navigator.push(context, MaterialPageRoute(
                   builder: (_) => TournamentCategoryScreen(
                     groupKey: key, 
                     type: type, 
                     title: title,
                     tournaments: ops // Pass current list or re-stream inside
                   )
                 ));
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 50, width: 50,
                      decoration: BoxDecoration(color: (type == 'solo' ? Colors.blue : Colors.amber).withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                      child: Center(
                        child: iconData != null 
                          ? Icon(iconData, color: Colors.amber, size: 28)
                          : Image.asset(iconAsset, width: 32, errorBuilder: (_,__,___) => const Icon(Icons.star, color: Colors.blueAccent)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(subtitle, style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                      child: Text("$count OPS", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                  ],
                ),
              ),
            );
          },
        );
      }
    );
  }

  Widget _buildEmptyState([String msg = "No Operations Found"]) {
    return Center(child: Text(msg, style: GoogleFonts.outfit(color: Colors.white38)));
  }
}

class TournamentCategoryScreen extends StatelessWidget {
  final int groupKey;
  final String type;
  final String title;
  final List<Tournament> tournaments;

  const TournamentCategoryScreen({
    super.key, 
    required this.groupKey, 
    required this.type, 
    required this.title,
    required this.tournaments,
  });

  @override
  Widget build(BuildContext context) {
    // We separate active/closed from the passed list
    // Ideally we should listen to a stream here too to auto-update, 
    // but for Admin control passing active state is often sufficient. 
    // Or we can re-filter if we want live updates. 
    // Let's use the passed list for simplicity and performance.
    
    final openOps = tournaments.where((t) => DateTime.now().isBefore(t.deadline)).toList();
    final closedOps = tournaments.where((t) => DateTime.now().isAfter(t.deadline)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          bottom: TabBar(
            indicatorColor: type == 'solo' ? Colors.blueAccent : Colors.amber,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            tabs: [
               Tab(text: "OPEN (${openOps.length})"),
               Tab(text: "CLOSED (${closedOps.length})"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(context, openOps),
            _buildList(context, closedOps),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Tournament> ops) {
    if (ops.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_off, size: 48, color: Colors.white12),
            SizedBox(height: 16),
            Text("No operations in this sector.", style: GoogleFonts.outfit(color: Colors.white38)),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ops.length,
      itemBuilder: (context, index) {
        return _buildTournamentCard(context, ops[index]);
      },
    );
  }

  Widget _buildTournamentCard(BuildContext context, Tournament tournament) {
    final isClosed = DateTime.now().isAfter(tournament.deadline);
    final statusColor = isClosed ? Colors.grey : Colors.greenAccent;
    final statusText = isClosed ? "CLOSED" : "OPEN";

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => TournamentDetailScreen(tournament: tournament)));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(tournament.name, 
                    style: GoogleFonts.outfit(color: isClosed ? Colors.white54 : Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                  child: Text(statusText, style: GoogleFonts.outfit(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text("${tournament.location} • Max ${tournament.maxTeams} Teams", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
            
            const SizedBox(height: 16),
            // Actions Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Players: ${tournament.participantIds.length}", style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    _buildActionButton(context, Icons.edit, "Edit", Colors.blueAccent, () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => TournamentFormScreen(tournament: tournament)));
                    }),
                    const SizedBox(width: 8),
                    _buildActionButton(context, Icons.copy, "Clone", Colors.purpleAccent, () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => TournamentFormScreen(tournament: tournament, isDuplicate: true)));
                    }),
                    const SizedBox(width: 8),
                    _buildActionButton(context, Icons.delete, "Delete", Colors.redAccent, () {
                       _confirmDelete(context, tournament);
                    }),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Tournament tournament) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text("Terminate Operation?", style: GoogleFonts.outfit(color: Colors.red)),
        content: Text("This will permanently delete '${tournament.name}'.", style: GoogleFonts.outfit(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          TextButton(
            onPressed: () async {
              await DatabaseService().deleteTournament(tournament.id);
              if (context.mounted) Navigator.pop(context); // Close Dialog
              // Ideally refresh list, but since we modify DB, the parent StreamBuilder updates.
              // However, THIS Screen is using a passed List, not a Stream. 
              // So the Category Screen won't update automatically unless we convert it to Stream or Pop.
              // Let's force a Pop after delete to refresh parent.
              if (context.mounted) Navigator.pop(context); // Close Screen
            }, 
            child: const Text("DELETE", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}

class TournamentFormScreen extends StatefulWidget {
  final Tournament? tournament;
  final bool isDuplicate;

  const TournamentFormScreen({super.key, this.tournament, this.isDuplicate = false});

  @override
  State<TournamentFormScreen> createState() => _TournamentFormScreenState();
}

class _TournamentFormScreenState extends State<TournamentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _nameController = TextEditingController();
  final _teamsController = TextEditingController();
  final _locationController = TextEditingController();
  final _prize1Controller = TextEditingController();
  final _prize2Controller = TextEditingController();
  final _prize3Controller = TextEditingController();
  final _entryFeeController = TextEditingController(); // Added
  
  // State
  List<String> _selectedForces = [];
  String _selectedType = 'squad';
  int _minRankIndex = 0;
  int _minSquadPower = 0;
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));
  bool _isLoading = false;

  final List<String> _forceOptions = ['Armed Forces', 'Navy', 'Airforce', 'Marines'];

  @override
  void initState() {
    super.initState();
    if (widget.tournament != null) {
      final t = widget.tournament!;
      
      if (widget.isDuplicate) {
         _nameController.text = DatabaseService().getNextSequenceName(t.name);
         _deadline = DateTime.now().add(const Duration(days: 7)); 
      } else {
         _nameController.text = t.name;
         _deadline = t.deadline;
      }
      
       _teamsController.text = t.maxTeams.toString();
      _locationController.text = t.location;
      _prize1Controller.text = t.prizes['1st']?.toString() ?? '';
      _prize2Controller.text = t.prizes['2nd']?.toString() ?? '';
      _prize3Controller.text = t.prizes['3rd']?.toString() ?? '';
      _selectedForces = List.from(t.allowedForces);
      _selectedType = t.type;
      _minRankIndex = t.minRankIndex;
      _minSquadPower = t.minSquadPower;
      _entryFeeController.text = t.entryFee.toString();
    } else {
       // New Tournament - Set Defaults for initial state
       if (!_isLoading) { // Ensure not during build
         WidgetsBinding.instance.addPostFrameCallback((_) {
             if (mounted) _updateEconomyDefaults();
         });
       }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _teamsController.dispose();
    _locationController.dispose();
    _prize1Controller.dispose();
    _prize2Controller.dispose();
    _prize3Controller.dispose();
    _entryFeeController.dispose();
    super.dispose();
  }

  void _updateEconomyDefaults() {
     // Economy Plan V2 Implementation
     // Assuming V2 tables:
     
     int fee = 0;
     int p1 = 0;
     int p2 = 0;
     int p3 = 0;

     if (_selectedType == 'solo') {
        // Based on Rank Index
        switch (_minRankIndex) {
           case 0: fee = 50; p1 = 1000; p2 = 500; p3 = 250; break; // 2LT
           case 1: fee = 100; p1 = 2000; p2 = 1000; p3 = 500; break;
           case 2: fee = 200; p1 = 4000; p2 = 2000; p3 = 1000; break;
           case 3: fee = 400; p1 = 8000; p2 = 4000; p3 = 2000; break;
           case 4: fee = 800; p1 = 15000; p2 = 7500; p3 = 4000; break;
           case 5: fee = 1500; p1 = 30000; p2 = 15000; p3 = 7500; break;
           case 6: fee = 3000; p1 = 60000; p2 = 30000; p3 = 15000; break;
           case 7: fee = 5000; p1 = 100000; p2 = 50000; p3 = 25000; break;
           case 8: fee = 10000; p1 = 200000; p2 = 100000; p3 = 50000; break;
           case 9: fee = 25000; p1 = 500000; p2 = 250000; p3 = 125000; break;
           default: fee = 50; p1 = 1000; p2 = 500; p3 = 250;
        }
     } else {
        // Squad based on Power
        // Tier 1: 0-30, Tier 2: 31-60, Tier 3: 61-100, Tier 4: 101+
        if (_minSquadPower <= 30) {
           fee = 500; p1 = 8000; p2 = 4000; p3 = 2000;
        } else if (_minSquadPower <= 60) {
           fee = 1500; p1 = 25000; p2 = 12000; p3 = 6000;
        } else if (_minSquadPower <= 100) {
           fee = 4000; p1 = 75000; p2 = 35000; p3 = 15000;
        } else {
           fee = 10000; p1 = 150000; p2 = 75000; p3 = 35000;
        }
     }
     
     // Update UI
     _entryFeeController.text = fee.toString();
     _prize1Controller.text = p1.toString();
     _prize2Controller.text = p2.toString();
     _prize3Controller.text = p3.toString();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: AppColors.cardDark,
            onSurface: Colors.white,
          ),
        ), child: child!);
      },
    );
    if (date != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_deadline),
         builder: (context, child) {
          return Theme(data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(primary: AppColors.primary, onPrimary: Colors.white, surface: AppColors.cardDark, onSurface: Colors.white),
          ), child: child!);
        }
      );
      
      if (time != null) {
        setState(() {
          _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        });
      }
    }
  }

  Future<void> _saveTournament() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedForces.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select at least one Participating Force')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final isEdit = widget.tournament != null && !widget.isDuplicate;
      
      final tournament = Tournament(
        id: isEdit ? widget.tournament!.id : '',
        name: _nameController.text.trim(),
        maxTeams: int.parse(_teamsController.text.trim()),
        allowedForces: _selectedForces,
        location: _locationController.text.trim(),
        prizes: {
          '1st': int.parse(_prize1Controller.text.trim()),
          '2nd': int.parse(_prize2Controller.text.trim()),
          '3rd': int.parse(_prize3Controller.text.trim()),
        },
        entryFee: int.parse(_entryFeeController.text.trim()), // Added
        createdAt: isEdit ? widget.tournament!.createdAt : DateTime.now(),
        deadline: _deadline, // Added
        status: isEdit ? widget.tournament!.status : 'open',
        type: _selectedType,
        minRankIndex: _minRankIndex,
        minSquadPower: _minSquadPower,
      );

      if (isEdit) {
        await DatabaseService().updateTournament(tournament);
      } else {
        await DatabaseService().createTournament(tournament);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Operation Updated!' : 'Operation Initialized!')));
        Navigator.pop(context);
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  Widget _buildDeadlineInput() {
     return Column(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
          _buildLabel("Registration Deadline"),
          InkWell(
            onTap: _pickDeadline,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Text(
                    DateFormat('MMM dd, yyyy - hh:mm a').format(_deadline), 
                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 16)
                  ),
                   const Spacer(),
                   const Icon(Icons.edit, size: 16, color: Colors.white24),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
       ],
     );
  }

  Future<void> _generateCodename() async {
    setState(() => _isLoading = true);
    try {
      final name = await DatabaseService().generateCodename(_selectedType, _minRankIndex, _minSquadPower);
      _nameController.text = name;
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Generation Failed: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isDuplicate ? "CLONE OPERATION" : (widget.tournament != null ? "EDIT OPERATION" : "NEW OPERATION");

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.white)),
              const SizedBox(height: 32),
              
              Text("Operation Parameters", style: GoogleFonts.outfit(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              
              // 0. Operation Type
              _buildLabel("Operation Type"),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text("SQUAD", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text("Team vs Team", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 10)),
                      value: 'squad',
                      groupValue: _selectedType,
                      activeColor: AppColors.primary,
                      tileColor: _selectedType == 'squad' ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onChanged: (val) => setState(() => _selectedType = val!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text("SOLO", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text("Free For All", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 10)),
                      value: 'solo',
                      groupValue: _selectedType,
                      activeColor: Colors.orangeAccent,
                      tileColor: _selectedType == 'solo' ? Colors.orangeAccent.withOpacity(0.1) : Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onChanged: (val) => setState(() => _selectedType = val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Restrictions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Restrictions", style: GoogleFonts.outfit(color: Colors.amber, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    if (_selectedType == 'solo') ...[
                      _buildLabel("Minimum Rank Required"),
                      DropdownButtonFormField<int>(
                        value: _minRankIndex,
                        dropdownColor: AppColors.cardDark,
                        items: MilitaryRank.ranks.asMap().entries.map((entry) {
                          return DropdownMenuItem(
                            value: entry.key,
                            child: Row(
                               children: [
                                  Image.asset(entry.value.icon, width: 24, errorBuilder: (_,__,___) => const Icon(Icons.star, size: 16, color: Colors.amber)),
                                  const SizedBox(width: 8),
                                  Text(entry.value.title, style: GoogleFonts.outfit(color: Colors.white)),
                               ]
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                           setState(() {
                             _minRankIndex = val!;
                             _updateEconomyDefaults();
                           });
                        },
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ] else ...[
                      _buildLabel("Minimum Squad Power"),
                      Text("Squad Power = Sum(Member Rank Index + 1)", style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                      Row(
                        children: [
                          Expanded(
                            child: Slider(
                              value: _minSquadPower.toDouble(),
                              min: 0,
                              max: 100,
                              divisions: 20,
                              label: _minSquadPower.toString(),
                              activeColor: AppColors.primary,
                              onChanged: (val) {
                                setState(() {
                                  _minSquadPower = val.toInt();
                                  _updateEconomyDefaults();
                                });
                              },
                            ),
                          ),
                          Text("$_minSquadPower", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // 1. Name with Generator
              _buildLabel("Tournament Codename"),
              Stack(
                alignment: Alignment.centerRight,
                children: [
                  _buildTextField(_nameController, "e.g. Operation Desert Storm"),
                  if (!_isLoading && widget.tournament == null) // Only show for new ops
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: IconButton(
                        icon: const Icon(Icons.auto_fix_high, color: AppColors.primary),
                        tooltip: "Generate Codename",
                        onPressed: _generateCodename,
                      ),
                    ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // 2. Max Teams
              _buildLabel("Total Teams Cap"),
              _buildTextField(_teamsController, "e.g. 32", isNumber: true),
              
              const SizedBox(height: 16),
              
              // 3. Forces (Type of Army)
              _buildLabel("Authorized Forces"),
              Wrap(
                spacing: 8,
                children: _forceOptions.map((force) {
                  final isSelected = _selectedForces.contains(force);
                  return FilterChip(
                    label: Text(force),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedForces.add(force);
                        } else {
                          _selectedForces.remove(force);
                        }
                      });
                    },
                    backgroundColor: Colors.white10,
                    selectedColor: AppColors.primary,
                    labelStyle: GoogleFonts.outfit(color: Colors.white),
                    checkmarkColor: Colors.white,
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 16),
              
              // 4. Theater of Operations (Location)
              _buildLabel("Theater of Operations (Location)"),
              DropdownButtonFormField<String>(
                value: TheaterOfOperations.locations.keys.contains(_locationController.text) ? _locationController.text : null,
                hint: Text("Select Theater", style: GoogleFonts.outfit(color: Colors.white24)),
                dropdownColor: AppColors.cardDark,
                style: GoogleFonts.outfit(color: Colors.white),
                iconEnabledColor: AppColors.primary,
                items: TheaterOfOperations.names.map((loc) {
                   final isSpecial = TheaterOfOperations.specialTheaters.contains(loc);
                   return DropdownMenuItem(
                     value: loc,
                     child: Row(
                       mainAxisSize: MainAxisSize.min,
                       children: [
                         if (isSpecial) const Icon(Icons.star, size: 16, color: Colors.amber),
                         if (isSpecial) const SizedBox(width: 8),
                         Text(
                            loc, 
                            style: GoogleFonts.outfit(
                              color: isSpecial ? Colors.amber : Colors.white, 
                              fontWeight: isSpecial ? FontWeight.bold : FontWeight.normal
                            )
                         ),
                       ],
                     ),
                   );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _locationController.text = val;
                      _selectedForces = List.from(TheaterOfOperations.locations[val] ?? []);
                    });
                  }
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
              ),

              const SizedBox(height: 24),
              const Divider(color: Colors.white24),
              const SizedBox(height: 16),
              
              _buildDeadlineInput(), 
              
              _buildLabel("Entry Fee (Rounds)"),
              _buildTextField(_entryFeeController, "e.g. 100", isNumber: true),
              const SizedBox(height: 16),
              
              Text("Prize Pool Allocation", style: GoogleFonts.outfit(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              
              // 5. Prizes
              Row(
                children: [
                  Expanded(child: _buildPrizeField("1st Place", _prize1Controller, Colors.amber)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildPrizeField("2nd Place", _prize2Controller, Colors.grey)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildPrizeField("3rd Place", _prize3Controller, Colors.brown)),
                ],
              ),
              
              const SizedBox(height: 40),
              
              // Action
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveTournament,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : Text("SAVE OPERATION", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: GoogleFonts.outfit(color: Colors.white),
      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.outfit(color: Colors.white24),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
  
  Widget _buildPrizeField(String label, TextEditingController controller, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.outfit(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: GoogleFonts.outfit(color: Colors.white),
           validator: (value) => value == null || value.isEmpty ? 'Req' : null,
          decoration: InputDecoration(
            hintText: "Rounds",
            hintStyle: GoogleFonts.outfit(color: Colors.white24, fontSize: 12),
            filled: true,
            fillColor: Colors.white.withOpacity(0.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }
}
