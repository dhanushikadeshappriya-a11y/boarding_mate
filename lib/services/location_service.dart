import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class LocationService {
  // Free Nominatim Search
  static Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    try {
      final url = "https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5";
      final res = await http.get(Uri.parse(url), headers: {'User-Agent': 'BoardingMateApp'});
      if (res.statusCode == 200) {
        List data = jsonDecode(res.body);
        return data.map((e) => {
          "name": e['display_name'],
          "lat": double.parse(e['lat']),
          "lon": double.parse(e['lon'])
        }).toList();
      }
    } catch (e) { print("Search Error: $e"); }
    return [];
  }

  // Free OSRM Routing
  static Future<Map<String, dynamic>?> getRoute(LatLng start, LatLng end) async {
    try {
      final url = "https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=polyline";
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          return {
            "polyline": route['geometry'],
            "distance": route['distance'] / 1000.0, // convert to km
            "duration": route['duration'] / 60.0, // convert to minutes
          };
        }
      }
    } catch (e) { print("Route Error: $e"); }
    return null;
  }
}
