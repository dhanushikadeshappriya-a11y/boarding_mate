import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import 'ongoing_ride_page.dart';
import 'my_rides_page.dart';

class RideScreen extends StatefulWidget {
  const RideScreen({super.key});

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> {
  final MapController _mapController = MapController();
  final searchCtrl = TextEditingController();
  
  LatLng? _userLoc;
  LatLng? _destLoc;
  List<Polyline> _polylines = [];
  List rides = [];
  List searchResults = [];
  bool loading = true;
  bool searching = false;
  Map? selectedRide;
  double? estimatedDistance;
  Map? _activeRide;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _loadRides();
    _checkActiveRide();
  }

  Future<void> _checkActiveRide() async {
    final orders = await ApiService.getBuyerOrders();
    final active = orders.firstWhere(
      (o) => o['item_type'] == 'Ride' && 
             (o['status'] == 'ongoing' || 
              o['status'] == 'pending' || 
              o['status'] == 'accepted' || 
              (o['status'] == 'completed' && o['payment_id'] == 'PENDING')),
      orElse: () => null,
    );
    if (mounted) {
      setState(() {
        _activeRide = active;
      });
    }
  }

  Future<void> _initLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      // Test if location services are enabled.
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location services are disabled. Please enable them.")));
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location permissions are denied.")));
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location permissions are permanently denied. Please enable them in settings.")));
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      setState(() => _userLoc = LatLng(position.latitude, position.longitude));
      _mapController.move(_userLoc!, 15);
    } catch (e) { 
      print("Loc Error: $e"); 
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Could not get location: $e")));
    }
  }

  Future<void> _loadRides() async {
    final data = await ApiService.getRides();
    setState(() {
      rides = data;
      loading = false;
    });
  }

  Future<void> _searchPlace(String q) async {
    if (q.isEmpty) return;
    setState(() => searching = true);
    final results = await LocationService.searchPlaces(q);
    setState(() {
      searchResults = results;
      searching = false;
    });
  }

  Future<void> _selectDestination(Map place) async {
    final dest = LatLng(place['lat'], place['lon']);
    setState(() {
      _destLoc = dest;
      searchResults = [];
      searchCtrl.text = place['name'];
    });
    
    if (_userLoc != null) {
      final route = await LocationService.getRoute(_userLoc!, _destLoc!);
      if (route != null) {
        setState(() {
          estimatedDistance = route['distance'];
          _polylines = [
            Polyline(points: _decodePolyline(route['polyline']), strokeWidth: 4, color: Colors.teal),
          ];
        });
        _fitMap();
      }
    }
  }

  void _fitMap() {
    if (_userLoc == null || _destLoc == null) return;
    final bounds = LatLngBounds(_userLoc!, _destLoc!);
    _mapController.fitBounds(bounds, options: const FitBoundsOptions(padding: EdgeInsets.all(50)));
  }

  List<LatLng> _decodePolyline(String str) {
    // Basic polyline decoder for OSRM
    var list = <LatLng>[];
    int index = 0, len = str.length;
    int lat = 0, lng = 0;
    while (index < len) {
      int b, shift = 0, result = 0;
      do { b = str.codeUnitAt(index++) - 63; result |= (b & 0x1f) << shift; shift += 5; } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;
      shift = 0; result = 0;
      do { b = str.codeUnitAt(index++) - 63; result |= (b & 0x1f) << shift; shift += 5; } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;
      list.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return list;
  }

  Future<void> _bookRide(Map ride) async {
    if (_userLoc == null) {
      await _initLocation();
      if (_userLoc == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location is required to book a ride. Please enable permissions.")));
        return;
      }
    }

    if (estimatedDistance == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a destination first!")));
      return;
    }

    final fare = (double.tryParse(ride['rate_per_km']?.toString() ?? '0') ?? 0) * (estimatedDistance ?? 0);
    
    // Start Payment
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Initializing booking...")));
    
    // 1. Create a PENDING order immediately to lock the rider
    Map? orderData = await ApiService.createOrderWithResponse(
      sellerId: ride['seller_id'].toString(),
      itemId: ride['id'].toString(),
      itemType: "Ride",
      amount: fare.toStringAsFixed(2),
      paymentId: "PENDING",
      status: "pending",
    );

    if (orderData == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Booking failed. Please try again.")));
      return;
    }

    int orderId = orderData['id'];

    // 2. Show Waiting Dialog & Start Polling
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              const Text("Waiting for Rider to Confirm...", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 10),
              Text("Request sent to ${ride['name']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );

    // Polling logic
    Timer.periodic(const Duration(seconds: 4), (timer) async {
      try {
        final buyerOrders = await ApiService.getBuyerOrders();
        final updatedOrder = buyerOrders.firstWhere((o) => o['id'] == orderId, orElse: () => null);

        if (updatedOrder != null) {
          if (updatedOrder['status'] == 'accepted' || updatedOrder['status'] == 'ongoing') {
            timer.cancel();
            if (mounted) {
              Navigator.pop(context); // Close dialog
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (c) => OngoingRidePage(order: updatedOrder, ride: ride))
              );
            }
          } else if (updatedOrder['status'] == 'denied') {
            timer.cancel();
            if (mounted) {
              Navigator.pop(context); // Close dialog
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Rider declined the request. Please choose another rider.")));
            }
          }
        }
      } catch (e) {
        print("Polling error: $e");
      }
      
      // Stop polling if dialog is closed or after 1 minute (timeout)
      if (timer.tick > 15) {
        timer.cancel();
         if (mounted) {
           Navigator.pop(context); // Close dialog
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No response from rider. Please try again or choose another.")));
         }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // THE MAP
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: const LatLng(6.8211, 80.0412), initialZoom: 14),
            children: [
              TileLayer(
                urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                userAgentPackageName: 'com.boardingmate.app',
              ),
              PolylineLayer(polylines: _polylines),
              MarkerLayer(
                markers: [
                  if (_userLoc != null)
                    Marker(point: _userLoc!, child: const Icon(Icons.my_location, color: Colors.blue)),
                  if (_destLoc != null)
                    Marker(point: _destLoc!, child: const Icon(Icons.location_on, color: Colors.red)),
                  ...rides.map((r) {
                    final rLat = double.tryParse(r['latitude']?.toString() ?? '0');
                    final rLng = double.tryParse(r['longitude']?.toString() ?? '0');
                    if (rLat == 0 || rLng == 0) return const Marker(point: LatLng(0,0), child: SizedBox());
                    return Marker(
                      point: LatLng(rLat!, rLng!),
                      child: Icon(r['vehicle_type'] == "Car" ? Icons.directions_car : Icons.electric_rickshaw, color: Colors.green),
                    );
                  }),
                ],
              ),
            ],
          ),

          // SEARCH BOX
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
                    child: TextField(
                      controller: searchCtrl,
                      onSubmitted: _searchPlace,
                      decoration: InputDecoration(
                        hintText: "Where are you going?",
                        prefixIcon: const Icon(Icons.search, color: Colors.teal),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  if (searchResults.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: searchResults.length,
                        itemBuilder: (context, i) => ListTile(
                          title: Text(searchResults[i]['name'], style: const TextStyle(fontSize: 13)),
                          onTap: () => _selectDestination(searchResults[i]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // BACK BUTTON
          Positioned(top: 50, left: 20, child: CircleAvatar(backgroundColor: Colors.white, child: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)))),

          // MY RIDES BUTTON
          Positioned(top: 50, right: 20, child: CircleAvatar(backgroundColor: Colors.white, child: IconButton(icon: const Icon(Icons.history_rounded, color: Colors.teal), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRidesPage()))))),

          // ONGOING RIDE BANNER
          if (_activeRide != null)
            Positioned(
              top: 130,
              left: 20,
              right: 20,
              child: _buildActiveRideBanner(),
            ),
        ],
      ),
      bottomSheet: _destLoc != null ? _buildRideOptions() : null,
    );
  }

  Widget _buildActiveRideBanner() {
    String statusText = "Ride in Progress";
    if (_activeRide!['status'] == 'pending') statusText = "Waiting for Rider...";
    if (_activeRide!['status'] == 'accepted') statusText = "Rider Accepted!";
    if (_activeRide!['status'] == 'completed') statusText = "Ride Finished - Payment Pending";

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) => OngoingRidePage(
              order: _activeRide!,
              ride: _activeRide!['item_details'] ?? {},
            ),
          ),
        ).then((_) => _checkActiveRide());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.blue.shade600,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            const Icon(Icons.directions_car, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(statusText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  const Text("Tap to return to your ride", style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildRideOptions() {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Available Rides Nearby", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text("Distance: ${estimatedDistance?.toStringAsFixed(1) ?? '...'} km", style: const TextStyle(color: Colors.grey)),
          const Divider(height: 30),
          Expanded(
            child: rides.isEmpty 
              ? const Center(child: Text("No riders online right now"))
              : ListView.builder(
                  itemCount: rides.length,
                  itemBuilder: (context, i) {
                    final r = rides[i];
                    final rate = double.tryParse(r['rate_per_km']?.toString() ?? '0') ?? 0;
                    final total = rate * (estimatedDistance ?? 0);
                    
                    return ListTile(
                      leading: Icon(r['vehicle_type'] == "Car" ? Icons.directions_car : Icons.electric_rickshaw, color: Colors.teal),
                      title: Text(r['name'] ?? 'Rider', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${r['vehicle_type']} • LKR ${rate}/km"),
                      trailing: Text("LKR ${total.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                      onTap: () => _bookRide(r),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}
