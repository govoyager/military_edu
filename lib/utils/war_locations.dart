import 'package:google_maps_flutter/google_maps_flutter.dart';

class WarLocations {
  static const Map<String, LatLng> strategicPoints = {
    'Ladakh': LatLng(35.4020, 77.1085), // Daulat Beg Oldie
    'Arunachal': LatLng(27.5860, 91.8590), // Tawang
    'Sikkim': LatLng(27.3872, 88.8308), // Nathu La
    'Kashmir': LatLng(33.7703, 74.0910), // Poonch
    'Rajasthan': LatLng(29.1919, 73.2067), // Anupgarh
    'Gujarat': LatLng(22.2394, 68.9678), // Dwarka
    'Andaman': LatLng(11.6234, 92.7265), // Port Blair
    'Bay of Bengal': LatLng(17.6868, 83.2185), // Visakhapatnam
    'Lakshadweep': LatLng(10.5667, 72.6417), // Kavaratti
    'Northeast': LatLng(24.8170, 93.9368), // Imphal
  };

  static LatLng? getCoordinates(String locationName) {
    // Check for partial matches
    for (var key in strategicPoints.keys) {
      if (locationName.toLowerCase().contains(key.toLowerCase())) {
        return strategicPoints[key];
      }
    }
    return null;
  }
}
