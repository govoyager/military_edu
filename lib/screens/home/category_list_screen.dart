import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:military_edu_app/models/weapon.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/screens/details/weapon_details_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class CategoryListScreen extends StatefulWidget {
  final String category;
  const CategoryListScreen({super.key, required this.category});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final Map<String, GlobalKey> _sectionKeys = {};
  bool _groupByCountry = false; // Toggle state
  late Stream<List<Weapon>> _weaponsStream;
  
  // New State Variables
  late String _selectedCategory;
  String _selectedRole = 'All'; // New: Selected sub-category
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Guns', 'icon': Icons.security},
    {'name': 'Missiles', 'icon': Icons.rocket_launch},
    {'name': 'Jets', 'icon': Icons.airplanemode_active},
    {'name': 'Helicopters', 'icon': Icons.toys},
    {'name': 'Tanks', 'icon': Icons.commute},
    {'name': 'Submarines', 'icon': Icons.water},
    {'name': 'Ships', 'icon': Icons.directions_boat},
    {'name': 'Grenades', 'icon': Icons.brightness_high},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.category;
    _updateWeaponsStream();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  void _updateWeaponsStream() {
    _weaponsStream = DatabaseService().getWeapons(_selectedCategory);
    _selectedRole = 'All'; // Reset role filter when category changes
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _scrollToSection(String section) {
    final key = _sectionKeys[section];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.mainGradient,
        ),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Column(
                  children: [
                    // Header
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_selectedCategory.toUpperCase(), style: AppTextStyles.header.copyWith(fontSize: 24)),
                        ),
                        // Sorting Toggle
                        IconButton(
                          icon: Icon(_groupByCountry ? Icons.public : Icons.military_tech, color: Colors.white70),
                          onPressed: () {
                            setState(() {
                              _groupByCountry = !_groupByCountry;
                              _sectionKeys.clear();
                            });
                          },
                        ),
                        Text(
                          _groupByCountry ? "BY NATION" : "BY ROLE",
                          style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Search Bar
                    TextField(
                      controller: _searchController,
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Search $_selectedCategory...",
                        hintStyle: GoogleFonts.outfit(color: Colors.white38),
                        prefixIcon: const Icon(Icons.search, color: Colors.white38),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Horizontal Category List
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          final isSelected = cat['name'] == _selectedCategory;
                          return GestureDetector(
                            onTap: () {
                              if (!isSelected) {
                                setState(() {
                                  _selectedCategory = cat['name'];
                                  _sectionKeys.clear();
                                  _updateWeaponsStream();
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : Colors.white.withOpacity(0.1)
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    cat['icon'], 
                                    size: 14, 
                                    color: isSelected ? Colors.white : Colors.white54
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    cat['name'],
                                    style: GoogleFonts.outfit(
                                      color: isSelected ? Colors.white : Colors.white54,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      fontSize: 12
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            
            // Content
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                ),
                child: StreamBuilder<List<Weapon>>(
                  stream: _weaponsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                          child: Text("Error: ${snapshot.error}",
                              style: const TextStyle(color: Colors.red)));
                    }
                    var weapons = snapshot.data ?? [];

                    // Extract Roles (Sub-categories)
                    final allRoles = {'All', ...weapons.map((w) => w.role).where((r) => r.isNotEmpty)}.toList()..sort();
                    // Ensure 'All' is first
                    allRoles.remove('All');
                    allRoles.insert(0, 'All');

                    // Filter Logic
                    // REMOVED: Filtering by role is replaced by scroll-to-section
                    
                    if (_searchQuery.isNotEmpty) {
                      weapons = weapons.where((w) => 
                        w.name.toLowerCase().contains(_searchQuery) || 
                        w.description.toLowerCase().contains(_searchQuery)
                      ).toList();
                    }

                    // Group weapons dynamically (Logic moved outside of widget tree construction)
                    final Map<String, List<Weapon>> groupedWeapons = {};
                    for (var weapon in weapons) {
                      final groupKey = _groupByCountry ? weapon.country : weapon.role;
                      if (!groupedWeapons.containsKey(groupKey)) {
                        groupedWeapons[groupKey] = [];
                        _sectionKeys[groupKey] ??= GlobalKey();
                      }
                      groupedWeapons[groupKey]!.add(weapon);
                    }

                    final sortedKeys = groupedWeapons.keys.toList()..sort();


                    return Column(
                      children: [
                        // Sub-Category Filter (Roles)
                        SizedBox(
                          height: 30, // Minimal height to be compact
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: allRoles.length,
                            separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final role = allRoles[index];
                              final isSelected = role == _selectedRole;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedRole = role;
                                    // Switch to "By Role" if taking a role action
                                    if (role != 'All') {
                                       _groupByCountry = false;
                                       // We need to wait for the rebuild (which populates keys) before scrolling
                                       WidgetsBinding.instance.addPostFrameCallback((_) {
                                         _scrollToSection(role);
                                       });
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected ? Colors.white : Colors.white24,
                                      width: 1
                                    ),
                                  ),
                                  child: Text(
                                    role.toUpperCase(),
                                    style: GoogleFonts.outfit(
                                      color: isSelected ? Colors.white : Colors.white54,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      fontSize: 10
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        
                        const SizedBox(height: 10),

                        if (weapons.isEmpty) 
                          Expanded(
                            child: Center(
                                child: Text(
                                  "No matching intel found",
                                  style: AppTextStyles.subHeader.copyWith(color: AppColors.textGrey)
                                )
                            ),
                          )
                        else
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                children: sortedKeys.map((groupKey) {
                                  final items = groupedWeapons[groupKey]!;
                                  return Column(
                                    key: _sectionKeys[groupKey],
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 12.0, top: 16.0),
                                        child: Text(
                                          groupKey.toUpperCase(),
                                          style: AppTextStyles.subHeader.copyWith(
                                              color: AppColors.primary,
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.2),
                                        ),
                                      ),
                                      ...items.map((weapon) {
                                        final bool isNuclear = weapon.isNuclear;
                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 16),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(16),
                                            child: BackdropFilter(
                                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withOpacity(0.05),
                                                  borderRadius: BorderRadius.circular(16),
                                                  border: Border.all(
                                                    color: isNuclear ? Colors.red.withOpacity(0.5) : AppColors.primary.withOpacity(0.1),
                                                    width: isNuclear ? 1.5 : 1,
                                                  ),
                                                ),
                                                child: Material(
                                                  color: Colors.transparent,
                                                  child: InkWell(
                                                    onTap: () {
                                                      Navigator.push(
                                                          context,
                                                          MaterialPageRoute(
                                                              builder: (_) =>
                                                                  WeaponDetailsScreen(
                                                                      weapon:
                                                                          weapon)));
                                                    },
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(12),
                                                      child: Row(
                                                        children: [
                                                          Stack(
                                                            children: [
                                                              ClipRRect(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(12),
                                                                child: CachedNetworkImage(
                                                                  imageUrl: weapon.imageUrl,
                                                                  width: 80,
                                                                  height: 80,
                                                                  fit: BoxFit.cover,
                                                                  placeholder: (c, u) => Container(color: Colors.white10),
                                                                  errorWidget:
                                                                      (c, u, e) =>
                                                                          Container(
                                                                              width:
                                                                                  80,
                                                                              height:
                                                                                  80,
                                                                              color: Colors.white10,
                                                                              child: const Icon(
                                                                                  Icons
                                                                                      .image_not_supported,
                                                                                  color: Colors
                                                                                      .white24)),
                                                                ),
                                                              ),
                                                              if (isNuclear)
                                                                Positioned(
                                                                  top: 4,
                                                                  right: 4,
                                                                  child: Container(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .all(4),
                                                                    decoration:
                                                                        const BoxDecoration(
                                                                      color:
                                                                          Colors.red,
                                                                      shape: BoxShape
                                                                          .circle,
                                                                    ),
                                                                    child: const Icon(
                                                                        Icons
                                                                            .warning,
                                                                        size: 12,
                                                                        color: Colors
                                                                            .yellow),
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                          const SizedBox(width: 16),
                                                          Expanded(
                                                            child: Column(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Row(
                                                                  children: [
                                                                    Expanded(
                                                                      child: Text(
                                                                          weapon.name,
                                                                          style: GoogleFonts.outfit(
                                                                              color: Colors.white,
                                                                              fontWeight: FontWeight.bold,
                                                                              fontSize: 16)),
                                                                    ),
                                                                    if (isNuclear)
                                                                      Container(
                                                                        padding: const EdgeInsets.symmetric(
                                                                            horizontal:
                                                                                6,
                                                                            vertical:
                                                                                2),
                                                                        decoration: BoxDecoration(
                                                                            color: Colors
                                                                                .red
                                                                                .withOpacity(
                                                                                    0.2),
                                                                            borderRadius:
                                                                                BorderRadius.circular(
                                                                                    4),
                                                                            border: Border.all(
                                                                                color: Colors
                                                                                    .red,
                                                                                width:
                                                                                    0.5)),
                                                                        child: const Text(
                                                                          "NUCLEAR",
                                                                          style: TextStyle(
                                                                              color: Colors
                                                                                  .red,
                                                                              fontSize:
                                                                                  8,
                                                                              fontWeight:
                                                                                  FontWeight
                                                                                      .bold),
                                                                        ),
                                                                      ),
                                                                  ],
                                                                ),
                                                                const SizedBox(
                                                                    height: 6),
                                                                Text(
                                                                    weapon
                                                                        .description,
                                                                    maxLines: 2,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                    style: GoogleFonts.outfit(
                                                                        color: Colors.white70,
                                                                        fontSize: 13)),
                                                              ],
                                                            ),
                                                          ),
                                                          const Icon(
                                                              Icons.chevron_right,
                                                              color:
                                                                  Colors.white54),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
