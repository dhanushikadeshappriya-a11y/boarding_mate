import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../buyer/ongoing_ride_page.dart';
import 'add_ride.dart';

class RiderDashboard extends StatefulWidget {
  final Map ride;
  const RiderDashboard({super.key, required this.ride});

  @override
  State<RiderDashboard> createState() => _RiderDashboardState();
}

class _RiderDashboardState extends State<RiderDashboard> with WidgetsBindingObserver {
  Map? currentRide;
  List orders = [];
  bool loadingOrders = true;
  bool loadingRide = true;
  bool updatingLocation = false;
  bool isOnline = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initData();
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (isOnline) _loadOrders(showLoading: false);
    });
  }

  Future<void> _initData() async {
    currentRide = widget.ride;
    setState(() => loadingRide = false);
    _setStatus(true);
    _loadOrders();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _setStatus(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setStatus(true);
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _setStatus(false);
    }
  }

  Future<void> _setStatus(bool online) async {
    await ApiService.toggleRideStatus(online);
    if (mounted) setState(() => isOnline = online);
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    if (showLoading) setState(() => loadingOrders = true);
    final data = await ApiService.getSellerRideOrders();
    if (mounted) {
      setState(() {
        orders = data;
        loadingOrders = false;
      });
    }
  }

  Future<void> _updateLocation() async {
    setState(() => updatingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw "Location services are disabled.";
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) throw "Permissions permanently denied";
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      bool ok = await ApiService.saveRide(
        currentRide!['name'],
        currentRide!['vehicle_type'],
        currentRide!['vehicle_number'],
        currentRide!['location_id'].toString(),
        null,
        id: currentRide!['id'].toString(),
        rate: currentRide!['rate_per_km'].toString(),
        lat: position.latitude,
        lng: position.longitude,
      );
      if (ok) {
        setState(() {
          currentRide!['latitude'] = position.latitude;
          currentRide!['longitude'] = position.longitude;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location updated successfully!")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
    setState(() => updatingLocation = false);
  }

  Future<void> _editRate() async {
    final ctrl = TextEditingController(text: currentRide!['rate_per_km'].toString());
    bool? save = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Update Rate per KM"),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "New Rate (LKR)", suffixText: "/km"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Update", style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (save == true && ctrl.text.isNotEmpty) {
      setState(() => loadingOrders = true);
      bool ok = await ApiService.saveRide(
        currentRide!['name'],
        currentRide!['vehicle_type'],
        currentRide!['vehicle_number'],
        currentRide!['location_id'].toString(),
        null,
        id: currentRide!['id'].toString(),
        rate: ctrl.text,
        lat: currentRide!['latitude'],
        lng: currentRide!['longitude'],
      );
      if (ok) {
        setState(() => currentRide!['rate_per_km'] = ctrl.text);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Rate updated!")));
      }
      setState(() => loadingOrders = false);
    }
  }

  Future<void> _deleteRide() async {
    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Ride Registration?"),
        content: const Text("This will permanently remove your rider profile."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      bool ok = await ApiService.deleteRide(currentRide!['id'].toString());
      if (ok) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loadingRide) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (currentRide == null) return const Scaffold(body: Center(child: Text("Rider Profile Not Found")));

    final activeOrder = orders.firstWhere(
      (o) => o['status'] == 'ongoing' || o['status'] == 'paid' || o['status'] == 'pending' || o['status'] == 'accepted',
      orElse: () => null,
    );

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          _buildHeader(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (activeOrder != null) _buildActiveRideCard(activeOrder),
                  const SizedBox(height: 10),
                  _buildStats(),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Ride History & Requests", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (isOnline) const Text("LIVE", style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
          loadingOrders 
            ? const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
            : orders.where((o) => o['id'] != activeOrder?['id']).isEmpty 
              ? const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(40), child: Text("No ride activity yet"))))
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final filteredOrders = orders.where((o) => o['id'] != activeOrder?['id']).toList();
                      return _buildOrderTile(filteredOrders[i]);
                    },
                    childCount: orders.where((o) => o['id'] != activeOrder?['id']).length,
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.network("https://images.unsplash.com/photo-1449965408869-eaa3f722e40d?q=80&w=1000&auto=format&fit=crop", fit: BoxFit.cover),
            Container(color: Colors.black.withOpacity(0.4)),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(currentRide!['name'], style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  Text("${currentRide!['vehicle_type']} • ${currentRide!['vehicle_number']}", style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(onPressed: _deleteRide, icon: const Icon(Icons.delete_forever, color: Colors.white)),
      ],
    );
  }

  Widget _buildStats() {
    return Row(
      children: [
        _statCard("Rate", "LKR ${currentRide!['rate_per_km']}/km", Icons.monetization_on, _editRate),
        const SizedBox(width: 15),
        _statCard("Status", isOnline ? "ONLINE" : "OFFLINE", Icons.circle, null, color: isOnline ? Colors.green : Colors.red),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon, VoidCallback? onTap, {Color? color}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color ?? Colors.grey),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveRideCard(activeOrder) {
    bool isPending = activeOrder['status'] == 'pending';
    bool canTrack = activeOrder['status'] == 'accepted' || activeOrder['status'] == 'ongoing' || activeOrder['status'] == 'paid';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isPending ? Colors.orange[50] : Colors.blue[50],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isPending ? Colors.orange : Colors.blue, width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(isPending ? Icons.hourglass_top : Icons.local_taxi, color: isPending ? Colors.orange : Colors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isPending ? "New Trip Request!" : "Ride Ongoing",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isPending ? Colors.orange[900] : Colors.blue[900]),
                ),
              ),
              if (canTrack)
                IconButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => OngoingRidePage(order: activeOrder, ride: currentRide!, isRider: true))),
                  icon: const Icon(Icons.map_rounded, color: Colors.blue),
                ),
            ],
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(activeOrder['buyer']?['name'] ?? "Buyer"),
            subtitle: Text("Fare: LKR ${activeOrder['amount']}"),
            trailing: IconButton(
              onPressed: () async {
                final phone = activeOrder['buyer']?['phone'];
                if (phone != null) await ApiService.makeCall(phone);
              },
              icon: const Icon(Icons.phone, color: Colors.green),
            ),
          ),
          if (isPending) ...[
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _updateStatus(activeOrder['id'], 'accepted'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                    child: const Text("ACCEPT"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _updateStatus(activeOrder['id'], 'denied'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                    child: const Text("DECLINE"),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _updateStatus(int orderId, String status) async {
    setState(() => loadingOrders = true);
    bool ok = await ApiService.updateOrderStatus(orderId, status);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Ride $status!")));
      if (status == 'accepted') {
        // After accepting, fetch the latest order info and navigate to the map
        final rideOrders = await ApiService.getSellerRideOrders();
        final newOrder = rideOrders.firstWhere((o) => o['id'] == orderId);
        if (mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (c) => OngoingRidePage(order: newOrder, ride: currentRide!, isRider: true)));
        }
      }
      _loadOrders();
    } else {
      setState(() => loadingOrders = false);
    }
  }

  Widget _buildOrderTile(Map order) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5)]),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: Colors.grey[100], child: const Icon(Icons.history, color: Colors.grey)),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order['buyer']?['name'] ?? "Past Buyer", style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(order['created_at'] != null ? order['created_at'].toString().split('T')[0] : "Recent", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Text("LKR ${order['amount']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        ],
      ),
    );
  }
}
