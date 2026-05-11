import 'package:flutter/material.dart';
import '../services/api_service.dart';

class BuyerOrdersPage extends StatefulWidget {
  const BuyerOrdersPage({super.key});

  @override
  State<BuyerOrdersPage> createState() => _BuyerOrdersPageState();
}

class _BuyerOrdersPageState extends State<BuyerOrdersPage> {
  List orders = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => loading = true);
    final data = await ApiService.getBuyerOrders();
    setState(() {
      orders = data;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Orders & Bookings", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : orders.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadOrders,
                  color: Colors.green,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _OrderCard(order: order);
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
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final sellerName = order['seller']?['name'] ?? 'Unknown Seller';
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
    } else if (type == 'ride') {
      itemTypeLabel = "Ride Request";
      itemIcon = Icons.directions_car;
      itemColor = Colors.teal;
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
      child: Padding(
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
                  Text("Seller: $sellerName", style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text("Rs. $amount", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.black87)),
                const SizedBox(height: 4),
                Text("${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}", style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order['status']).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    order['status']?.toString().toUpperCase() ?? 'PAID',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _getStatusColor(order['status'])),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.green;
    switch (status.toLowerCase()) {
      case 'pending': return Colors.orange;
      case 'accepted': return Colors.blue;
      case 'denied': return Colors.red;
      case 'completed': return Colors.green;
      case 'paid': return Colors.green;
      default: return Colors.grey;
    }
  }
}
