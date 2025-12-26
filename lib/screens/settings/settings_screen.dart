import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:military_edu_app/utils/constants.dart';
import 'package:military_edu_app/services/database_service.dart';
import 'package:military_edu_app/services/auth_service.dart';
import 'package:military_edu_app/models/user_profile.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _suggestionController = TextEditingController();
  String? _selectedCountry;
  bool _isSaving = false;
  bool _isLoadingProfile = true;

  final List<String> _countries = [
    '🇺🇸 United States', '🇬🇧 United Kingdom', '🇷🇺 Russia', '🇨🇳 China', '🇩🇪 Germany', 
    '🇫🇷 France', '🇮🇳 India', '🇮🇱 Israel', '🇰🇷 South Korea', '🇯🇵 Japan',
    '🇦🇫 Afghanistan', '🇦🇱 Albania', '🇩🇿 Algeria', '🇦🇩 Andorra', '🇦🇴 Angola',
    '🇦🇷 Argentina', '🇦🇲 Armenia', '🇦🇺 Australia', '🇦🇹 Austria', '🇦🇿 Azerbaijan',
    '🇧🇸 Bahamas', '🇧🇭 Bahrain', '🇧🇩 Bangladesh', '🇧🇧 Barbados', '🇧🇾 Belarus',
    '🇧🇪 Belgium', '🇧🇿 Belize', '🇧🇯 Benin', '🇧🇹 Bhutan', '🇧🇴 Bolivia',
    '🇧🇦 Bosnia and Herzegovina', '🇧🇼 Botswana', '🇧🇷 Brazil', '🇧🇳 Brunei', '🇧🇬 Bulgaria',
    '🇧🇫 Burkina Faso', '🇧🇮 Burundi', '🇰🇭 Cambodia', '🇨🇲 Cameroon', '🇨🇦 Canada',
    '🇨🇻 Cape Verde', '🇨🇫 Central African Republic', '🇹🇩 Chad', '🇨🇱 Chile', '🇨🇴 Colombia',
    '🇰🇲 Comoros', '🇨🇬 Congo', '🇨🇷 Costa Rica', '🇭🇷 Croatia', '🇨🇺 Cuba',
    '🇨🇾 Cyprus', '🇨🇿 Czech Republic', '🇩🇰 Denmark', '🇩🇯 Djibouti', '🇩🇲 Dominica',
    '🇩🇴 Dominican Republic', '🇪🇨 Ecuador', '🇪🇬 Egypt', '🇸🇻 El Salvador', '🇬🇶 Equatorial Guinea',
    '🇪🇷 Eritrea', '🇪🇪 Estonia', '🇪🇹 Ethiopia', '🇫🇯 Fiji', '🇫🇮 Finland',
    '🇬🇦 Gabon', '🇬🇲 Gambia', '🇬🇪 Georgia', '🇬🇭 Ghana', '🇬🇷 Greece',
    '🇬🇩 Grenada', '🇬🇹 Guatemala', '🇬🇳 Guinea', '🇬🇼 Guinea-Bissau', '🇬🇾 Guyana',
    '🇭🇹 Haiti', '🇭🇳 Honduras', '🇭🇺 Hungary', '🇮🇸 Iceland', '🇮🇩 Indonesia',
    '🇮🇷 Iran', '🇮🇶 Iraq', '🇮🇪 Ireland', '🇮🇹 Italy', '🇯🇲 Jamaica',
    '🇯🇴 Jordan', '🇰🇿 Kazakhstan', '🇰🇪 Kenya', '🇰🇮 Kiribati', '🇰🇼 Kuwait',
    '🇰🇬 Kyrgyzstan', '🇱🇦 Laos', '🇱🇻 Latvia', '🇱🇧 Lebanon', '🇱🇸 Lesotho',
    '🇱🇷 Liberia', '🇱🇾 Libya', '🇱🇮 Liechtenstein', '🇱🇹 Lithuania', '🇱🇺 Luxembourg',
    '🇲🇰 North Macedonia', '🇲🇬 Madagascar', '🇲🇼 Malawi', '🇲🇾 Malaysia', '🇲🇻 Maldives',
    '🇲🇱 Mali', '🇲🇹 Malta', '🇲🇭 Marshall Islands', '🇲🇷 Mauritania', '🇲🇺 Mauritius',
    '🇲x Mexico', '🇫🇲 Micronesia', '🇲🇩 Moldova', '🇲🇨 Monaco', '🇲🇳 Mongolia',
    '🇲🇪 Montenegro', '🇲🇦 Morocco', '🇲🇿 Mozambique', '🇲🇲 Myanmar', '🇳🇦 Namibia',
    '🇳🇷 Nauru', '🇳🇵 Nepal', '🇳🇱 Netherlands', '🇳🇿 New Zealand', '🇳🇮 Nicaragua',
    '🇳🇪 Niger', '🇳e Nigeria', '🇰🇵 North Korea', '🇳🇴 Norway', '🇴🇲 Oman',
    '🇵🇰 Pakistan', '🇵🇼 Palau', '🇵🇦 Panama', '🇵🇬 Papua New Guinea', '🇵🇾 Paraguay',
    '🇵🇪 Peru', '🇵🇭 Philippines', '🇵🇱 Poland', '🇵🇹 Portugal', '🇶🇦 Qatar',
    '🇷🇴 Romania', '🇷🇼 Rwanda', '🇰🇳 Saint Kitts and Nevis', '🇱🇨 Saint Lucia', '🇻🇨 Saint Vincent and the Grenadines',
    '🇼🇸 Samoa', '🇸🇲 San Marino', '🇸🇹 Sao Tome and Principe', '🇸🇦 Saudi Arabia', '🇸🇳 Senegal',
    '🇷🇸 Serbia', '🇸🇨 Seychelles', '🇸🇱 Sierra Leone', '🇸🇬 Singapore', '🇸🇰 Slovakia',
    '🇸🇮 Slovenia', '🇸🇧 Solomon Islands', '🇸🇴 Somalia', '🇿🇦 South Africa', '🇸🇸 South Sudan',
    '🇪🇸 Spain', '🇱🇰 Sri Lanka', '🇸🇩 Sudan', '🇸🇷 Suriname', '🇸🇪 Sweden',
    '🇨🇭 Switzerland', '🇸🇾 Syria', '🇹🇼 Taiwan', '🇹🇯 Tajikistan', '🇹🇿 Tanzania',
    '🇹🇭 Thailand', '🇹🇱 Timor-Leste', '🇹🇬 Togo', '🇹🇴 Tonga', '🇹🇹 Trinidad and Tobago',
    '🇹🇳 Tunisia', '🇹🇷 Turkey', '🇹🇲 Turkmenistan', '🇹🇻 Tuvalu', '🇺🇬 Uganda',
    '🇺🇦 Ukraine', '🇦🇪 United Arab Emirates', '🇺🇾 Uruguay', '🇺🇿 Uzbekistan', '🇻🇺 Vanuatu',
    '🇻🇦 Vatican City', '🇻🇪 Venezuela', '🇻🇳 Vietnam', '🇾🇪 Yemen', '🇿🇲 Zambia', '🇿🇼 Zimbabwe',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _countries.sort(); // Ensure alphabetical order
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user != null) {
      final profile = await DatabaseService().getUserProfile(user.uid);
      if (profile != null && mounted) {
        setState(() {
          _selectedCountry = profile.country;
          _isLoadingProfile = false;
        });
      } else if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  Future<void> _saveCountry() async {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      // SAFE UPDATE
      await DatabaseService().updateUserFields(user.uid, {'country': _selectedCountry});
        
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Country preference saved.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Error saving settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteAccount() async {
     final user = Provider.of<AuthService>(context, listen: false).currentUser;
     if (user == null) return;
     
     final confirm = await showDialog<bool>(
       context: context,
       builder: (context) => AlertDialog(
         backgroundColor: AppColors.cardDark,
         title: Text("CRITICAL WARNING", style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold)),
         content: Text(
           "You are about to PERMANENTLY DELETE your account.\n\n"
           "• All progression and stats will be wiped.\n"
           "• All favorites will be removed.\n"
           "• This action CANNOT be undone.",
           style: GoogleFonts.outfit(color: Colors.white70)
         ),
         actions: [
           TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("CANCEL")),
           ElevatedButton(
             onPressed: () => Navigator.pop(context, true),
             style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
             child: Text("DELETE ACCOUNT", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
           ),
         ],
       ),
     );

     if (confirm == true && mounted) {
       setState(() => _isSaving = true);
       try {
         // 1. Delete Firestore Data
         await DatabaseService().deleteDataForUser(user.uid);
         
         // 2. Delete Auth User (Might require re-auth if stale, but trying first)
         try {
           await user.delete();
         } catch (e) {
           print("Auth delete error (requires logging in again usually): $e");
           // If sensitive op fails, at least sign out
         }
         
         // 3. Sign Out & Navigate
         if (mounted) {
           await Provider.of<AuthService>(context, listen: false).signOut();
           Navigator.of(context).popUntil((route) => route.isFirst); // Should trigger Auth wrapper to show Login
         }
       } catch (e) {
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error deleting account: $e")));
           setState(() => _isSaving = false);
         }
       }
     }
  }

  Future<void> _submitSuggestion() async {
    final text = _suggestionController.text.trim();
    if (text.isEmpty) return;
    // ... logic ...
    // Reduced duplication by keeping original _submitSuggestion below or implicitly handling it?
    // Wait, I am replacing from line 86 to 285.
    // I need to include _submitSuggestion or rely on what I pasted?
    // I will include _submitSuggestion here to be safe and cleaner.
    
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    
    try {
      await DatabaseService().submitSuggestion(user.uid, text, _selectedCountry);
      if (mounted) {
        _suggestionController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suggestion sent to Command!')),
        );
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Error sending suggestion: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CountryPickerDialog(
        countries: _countries,
        onSelected: (country) {
          setState(() {
            _selectedCountry = country;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Text("SETTINGS & FEEDBACK", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoadingProfile 
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // ... Identity Section ...
                  Text("GLOBAL OPERATIONS IDENTITY", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
                  const SizedBox(height: 16),
                  
                  GestureDetector(
                    onTap: _showCountryPicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _selectedCountry ?? "Select Your Country",
                              style: GoogleFonts.outfit(
                                color: _selectedCountry == null ? Colors.white38 : Colors.white,
                                fontSize: 16
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveCountry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary.withOpacity(0.2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: AppColors.primary.withOpacity(0.5))),
                      ),
                      child: Text("UPDATE IDENTITY", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ),
                  ),

                  const SizedBox(height: 48),

                  Text("TACTICAL SUGGESTIONS", style: GoogleFonts.outfit(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
                  const SizedBox(height: 8),
                  Text("Report bugs, request features, or suggest new machines to add to the database.", style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 16),

                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: TextField(
                      controller: _suggestionController,
                      maxLines: 3, 
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Enter your debriefing notes here...",
                        hintStyle: GoogleFonts.outfit(color: Colors.white24),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _submitSuggestion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                      ),
                      child: _isSaving 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text("SUBMIT TO COMMAND", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16, letterSpacing: 1)),
                    ),
                  ),

                  // DANGER ZONE
                  const SizedBox(height: 64),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Text("DANGER ZONE", style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
                         const SizedBox(height: 12),
                         Text("Permanently delete your account and all associated data. This action is irreversible.", style: GoogleFonts.outfit(color: Colors.white60, fontSize: 12)),
                         const SizedBox(height: 16),
                         SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _deleteAccount,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text("DELETE ACCOUNT", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                            ),
                         ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _CountryPickerDialog extends StatefulWidget {
  final List<String> countries;
  final Function(String) onSelected;

  const _CountryPickerDialog({required this.countries, required this.onSelected});

  @override
  State<_CountryPickerDialog> createState() => _CountryPickerDialogState();
}

class _CountryPickerDialogState extends State<_CountryPickerDialog> {
  late List<String> _filteredCountries;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredCountries = widget.countries;
  }

  void _filterCountries(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredCountries = widget.countries;
      } else {
        _filteredCountries = widget.countries
            .where((country) => country.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: AppColors.backgroundDark,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text("Select Country", style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.outfit(color: Colors.white),
              onChanged: _filterCountries,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: Colors.white38),
                hintText: "Search...",
                hintStyle: GoogleFonts.outfit(color: Colors.white38),
                filled: true,
                fillColor: AppColors.cardDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: _filteredCountries.length,
              separatorBuilder: (context, index) => Divider(color: Colors.white.withOpacity(0.05), height: 1),
              itemBuilder: (context, index) {
                final country = _filteredCountries[index];
                return ListTile(
                  title: Text(country, style: GoogleFonts.outfit(color: Colors.white70)),
                  onTap: () => widget.onSelected(country),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
