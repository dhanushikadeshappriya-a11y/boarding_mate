import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class SellerOrdersPage extends StatefulWidget {
  const SellerOrdersPage({super.key});

  @override
  State<SellerOrdersPage> createState() => _SellerOrdersPageState();
}

class _SellerOrdersPageState extends State<SellerOrdersPage> {
  List orders = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => loading = true);
    final data = await ApiService.getSellerOrders();
    setState(() {
      // Filter out 'Ride' type orders as they are managed in RiderDashboard
      orders = data.where((o) => o['item_type'] != 'Ride').toList();
      loading = false;
    });
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("New Orders", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.blue))
          : orders.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadOrders,
                  color: Colors.blue,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _OrderCard(order: order, onCall: () => ApiService.makeCall(order['buyer']?['phone'] ?? ''));
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 20),
          Text("No orders yet", style: TextStyle(fontSize: 18, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map order;
  final VoidCallback onCall;
  const _OrderCard({required this.order, required this.onCall});

  @override
  Widget build(BuildContext context) {
    final buyerName = order['buyer']?['name'] ?? 'Unknown Buyer';
    final amount = order['amount'] ?? '0.00';
    final date = order['created_at'] != null ? DateTime.parse(order['created_at']).toLocal() : DateTime.now();
    
    final String type = order['item_type']?.toString().toLowerCase() ?? '';
    String itemTypeLabel = "Boarding Booking";
    IconData itemIcon = Icons.home_work;
    Color itemColor = Colors.green;

    if (type == 'food') {
      itemTypeLabel = "Food Order";
      itemIcon = Icons.fastfood;
      itemColor = Colors.orange;
    } else if (type == 'marketitem' || type == 'market') {
      itemTypeLabel = "Market Purchase";
      itemIcon = Icons.shopping_bag;
      itemColor = Colors.blue;
    }

    final itemName = order['item_details']?['name'] ?? order['item_details']?['title'] ?? 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: itemColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(itemIcon, color: itemColor),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(itemTypeLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: itemColor)),
                      const SizedBox(height: 4),
                      Text(itemName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text("By $buyerName", style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("Rs. $amount", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.black87)),
                    const SizedBox(height: 4),
                    Text("${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}", style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onCall,
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(25), bottomRight: Radius.circular(25)),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                width: double.infinity,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.call, size: 18, color: Colors.blue.shade600),
                    const SizedBox(width: 8),
                    Text("CALL BUYER", style: TextStyle(color: Colors.blue.shade600, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
