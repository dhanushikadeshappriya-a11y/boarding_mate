import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'boarding_detail.dart';
import '../common/flutter_map_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class BoardingListPage extends StatefulWidget {
  const BoardingListPage({super.key});

  @override
  State<BoardingListPage> createState() => _BoardingListPageState();
}

class _BoardingListPageState extends State<BoardingListPage> {
  bool loading = true;
  List allBoardings = [];
  List filteredBoardings = [];

  String? selectedLocationId;
  List locations = [];

  bool isAdvancedSearch = false;
  double searchRadius = 5.0;
  LatLng? searchPoint;
  String searchMode = "My Location"; // "My Location" or "Pick on Map"

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    
    List boards;
    if (isAdvancedSearch && searchPoint != null) {
      boards = await ApiService.searchBoardings(searchPoint!.latitude, searchPoint!.longitude, searchRadius);
    } else {
      boards = await ApiService.getBoardings();
    }
    
    final locs = await ApiService.getLocations();

    setState(() {
      allBoardings = boards;
      filteredBoardings = boards;
      locations = locs;
      loading = false;
    });
  }

  void filter() {
    if (isAdvancedSearch) return; // Radius search is handled by API
    setState(() {
      if (selectedLocationId == null || selectedLocationId == "all") {
        filteredBoardings = allBoardings;
      } else {
        filteredBoardings = allBoardings.where((b) => b['location_id']?.toString() == selectedLocationId).toList();
      }
    });
  }

  Future<void> _handleAdvancedSearch() async {
    if (searchMode == "My Location") {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text("Location services are disabled")));
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      final pos = await Geolocator.getCurrentPosition();
      searchPoint = LatLng(pos.latitude, pos.longitude);
    } else if (searchPoint == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text("Please pick a location on map")));
      return;
    }
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(title: const Text("Local Boardings", style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true, elevation: 0),
      body: Column(
        children: [
          // 🔍 MODERN FILTER BAR
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30))),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isAdvancedSearch ? "Advanced Search" : "Quick Search", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Switch(
                      value: isAdvancedSearch,
                      onChanged: (v) => setState(() {
                        isAdvancedSearch = v;
                        if (!v) loadData(); // Reset to normal list
                      }),
                      activeColor: Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (!isAdvancedSearch)
                  DropdownButtonFormField<String>(
                    value: selectedLocationId,
                    hint: const Text("All Locations"),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.green),
                    items: [
                      const DropdownMenuItem(value: "all", child: Text("All Locations")),
                      ...locations.map((loc) => DropdownMenuItem(value: loc['id'].toString(), child: Text(loc['name']))),
                    ],
                    onChanged: (v) {
                      selectedLocationId = v;
                      filter();
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.location_on, color: Colors.green),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                if (isAdvancedSearch) ...[
                  Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: "My Location", label: const Text("Near Me"), icon: const Icon(Icons.my_location)),
                            ButtonSegment(value: "Pick on Map", label: const Text("Map"), icon: const Icon(Icons.map)),
                          ],
                          selected: {searchMode},
                          onSelectionChanged: (v) async {
                            final newMode = v.first;
                            setState(() => searchMode = newMode);
                            if (newMode == "Pick on Map" && searchPoint == null) {
                              final LatLng? res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const FlutterMapPicker()));
                              if (res != null) {
                                setState(() => searchPoint = res);
                                _handleAdvancedSearch();
                              }
                            } else {
                              _handleAdvancedSearch();
                            }
                          },
                          style: SegmentedButton.styleFrom(
                            selectedBackgroundColor: Colors.green,
                            selectedForegroundColor: Colors.white,
                          ),
                        ),
                      ),
                      if (searchMode == "Pick on Map") ...[
                        const SizedBox(width: 10),
                        IconButton.filled(
                          onPressed: () async {
                            final LatLng? res = await Navigator.push(context, MaterialPageRoute(builder: (_) => FlutterMapPicker(initialLocation: searchPoint)));
                            if (res != null) {
                              setState(() => searchPoint = res);
                              _handleAdvancedSearch();
                            }
                          },
                          icon: const Icon(Icons.edit_location_alt),
                          style: IconButton.styleFrom(backgroundColor: Colors.green.shade100, foregroundColor: Colors.green),
                        )
                      ]
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Text("Radius: ", style: TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(
                        child: Slider(
                          value: searchRadius,
                          min: 1.0,
                          max: 50.0,
                          divisions: 49,
                          label: "${searchRadius.toInt()} km",
                          activeColor: Colors.green,
                          onChanged: (v) => setState(() => searchRadius = v),
                          onChangeEnd: (v) => _handleAdvancedSearch(),
                        ),
                      ),
                      Text("${searchRadius.toInt()} km", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          // 🏠 PREMIUM LIST
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator(color: Colors.green))
                : filteredBoardings.isEmpty
                    ? const Center(child: Text("No boardings found for this location"))
                    : ListView.builder(
                        padding: const EdgeInsets.all(15),
                        itemCount: filteredBoardings.length,
                        itemBuilder: (context, index) {
                          final b = filteredBoardings[index];
                          return _PremiumBoardingCard(b: b, onUpdate: loadData);
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _PremiumBoardingCard extends StatelessWidget {
  final Map b;
  final VoidCallback? onUpdate;
  const _PremiumBoardingCard({required this.b, this.onUpdate});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: InkWell(
        onTap: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => BoardingDetailPage(boarding: b)));
          if (result == true) onUpdate?.call();
        },
        borderRadius: BorderRadius.circular(25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // IMAGE PLACEHOLDER
            Stack(
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
                  ),
                  child: b['image'] != null
                      ? ClipRRect(
                          borderRadius: const BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
                          child: Image.network(ApiService.getImageUrl(b['image']), fit: BoxFit.cover),
                        )
                      : const Center(child: Icon(Icons.home_work_outlined, size: 60, color: Colors.grey)),
                ),
                Positioned(
                  top: 15,
                  right: 15,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: b['status'] == 'sold out' ? Colors.red : Colors.green, 
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      b['status'] == 'sold out' ? "UNAVAILABLE" : "AVAILABLE", 

                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
            
            // DETAILS
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          b['title'],
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        "Rs. ${b['price']}",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.green),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(b['location']?['name'] ?? 'Unknown', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  const Divider(),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Click to view details", style: TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.w500)),
                      Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey.shade400),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
