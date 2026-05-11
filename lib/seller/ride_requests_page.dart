import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class RideRequestsPage extends StatefulWidget {
  const RideRequestsPage({super.key});

  @override
  State<RideRequestsPage> createState() => _RideRequestsPageState();
}

class _RideRequestsPageState extends State<RideRequestsPage> {
  List orders = [];
  bool loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    loadOrders();
    // Simple polling: Check for new rides every 10 seconds
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) => loadOrders(showLoading: false));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> loadOrders({bool showLoading = true}) async {
    if (showLoading) setState(() => loading = true);
    final data = await ApiService.getSellerRideOrders();
    if (mounted) {
      setState(() {
        orders = data;
        loading = false;
      });
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Incoming Ride Requests", style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(onPressed: loadOrders, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : orders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.no_drinks_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 10),
                      const Text("No active ride requests", style: TextStyle(color: Colors.grey, fontSize: 16)),
                      const Text("Keep this page open to receive rides", style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final buyer = order['buyer'];
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 15),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("NEW RIDE REQUEST", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.2)),
                              Text("#${order['id']}", style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                            ],
                          ),
                          const Divider(height: 25),
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Colors.green.shade100,
                                radius: 25,
                                child: Text(buyer?['name']?[0] ?? 'U', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(buyer?['name'] ?? 'Unknown Buyer', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 4),
                                    Text("Est. Fare: LKR ${order['amount']}", style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => ApiService.makeCall(buyer?['phone'] ?? ''),
                              icon: const Icon(Icons.call, color: Colors.white),
                              label: const Text("CALL BUYER TO COORDINATE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
