import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Deep Blue / Purple Gradient Theme
  static const Color backgroundDark = Color(0xFF050511); // Very dark blue/black
  static const Color backgroundLight = Color(0xFF1A1A2E); 
  
  static const Color primary = Color(0xFF00D1FF); // Vibrant Tactical Cyan
  static const Color secondary = Color(0xFFEC4899); // Pink accent for contrast
  
  static const Color cardDark = Color(0xFF16213E); // Dark card
  static const Color cardLight = Colors.white; // For the bottom sheet area
  
  static const Color textWhite = Colors.white;
  static const Color textBlack = Color(0xFF111827);
  static const Color textGrey = Color(0xFF9CA3AF);
  
  // Gradient for main background
  static const LinearGradient mainGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0F2027),
      Color(0xFF203A43),
      Color(0xFF2C5364),
    ],
  );
  
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00D1FF), Color(0xFF0066FF)],
  );
}

class AppTextStyles {
  static TextStyle header = GoogleFonts.outfit(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.textWhite, 
    letterSpacing: 0.5,
  );
  
  static TextStyle subHeader = GoogleFonts.outfit(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textBlack,
  );
  
  static TextStyle body = GoogleFonts.outfit(
    fontSize: 14,
    color: AppColors.textGrey,
  );
}

class TheaterOfOperations {
  // Mapping of Location -> Allowed Forces
  static const Map<String, List<String>> locations = {
    'Ladakh (LAC)': ['Armed Forces', 'Airforce'], // Updated
    'Arunachal Pradesh': ['Armed Forces', 'Airforce'],
    'Sikkim Sector': ['Armed Forces', 'Airforce'],
    'Jammu & Kashmir (LoC)': ['Armed Forces', 'Airforce'], // Updated
    'Punjab–Rajasthan Border': ['Armed Forces', 'Airforce'],
    'Gujarat Coast (Arabian Sea front)': ['Navy', 'Airforce', 'Armed Forces', 'Marines'], // Updated
    'Andaman & Nicobar Islands': ['Navy', 'Airforce', 'Armed Forces', 'Marines'],
    'Bay of Bengal Coast (Odisha–Andhra)': ['Navy', 'Airforce', 'Armed Forces', 'Marines'],
    'Lakshadweep Islands': ['Navy', 'Airforce', 'Marines'],
    'Northeast India (Assam–Manipur–Mizoram)': ['Armed Forces', 'Airforce'],
  };

  static const List<String> specialTheaters = [
    'Ladakh (LAC)',
    'Jammu & Kashmir (LoC)',
    'Andaman & Nicobar Islands',
    'Gujarat Coast (Arabian Sea front)',
  ];

  static List<String> get names => locations.keys.toList();
}
