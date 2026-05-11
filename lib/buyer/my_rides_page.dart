import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'ongoing_ride_page.dart';

class MyRidesPage extends StatefulWidget {
  const MyRidesPage({super.key});

  @override
  State<MyRidesPage> createState() => _MyRidesPageState();
}

class _MyRidesPageState extends State<MyRidesPage> {
  List rides = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadRides();
  }

  Future<void> _loadRides() async {
    setState(() => loading = true);
    final allOrders = await ApiService.getBuyerOrders();
    setState(() {
      rides = allOrders.where((o) => o['item_type'] == 'Ride').toList();
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeRides = rides.where((o) => o['status'] == 'ongoing' || o['status'] == 'paid' || o['status'] == 'pending').toList();
    final pastRides = rides.where((o) => o['status'] == 'completed').toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("My Rides", style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: RefreshIndicator(
        onRefresh: _loadRides,
        child: loading 
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (activeRides.isNotEmpty) ...[
                  const Text("Active Rides", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  ...activeRides.map((r) => _buildActiveRideCard(r)),
                  const SizedBox(height: 30),
                ],

                const Text("Ride History", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                if (pastRides.isEmpty && activeRides.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(40), child: Text("No ride history yet")))
                else
                  ...pastRides.map((r) => _buildHistoryTile(r)),
              ],
            ),
      ),
    );
  }

  Widget _buildActiveRideCard(Map r) {
    bool isPending = r['status'] == 'pending';
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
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
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isPending ? "Booking Initialized" : "Ride in Progress", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text("LKR ${r['amount']}", style: TextStyle(color: Colors.grey[700])),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                   Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (c) => OngoingRidePage(
                        order: r,
                        ride: r['item_details'] ?? {},
                      ),
                    ),
                  ).then((_) => _loadRides());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPending ? Colors.orange : Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("Track"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(Map r) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: Colors.grey[100], child: const Icon(Icons.history, color: Colors.grey)),
        title: Text(r['item_details']?['name'] ?? "Taxi Ride", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(r['created_at']?.split('T')[0] ?? "Recently"),
        trailing: Text("LKR ${r['amount']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
      ),
    );
  }
}
