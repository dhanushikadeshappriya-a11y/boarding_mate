import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'add_boarding.dart';
import 'add_food_page.dart';
import 'add_market.dart';
import 'add_ride.dart';

class SellerBoardingListPage extends StatefulWidget {
  const SellerBoardingListPage({super.key});

  @override
  State<SellerBoardingListPage> createState() => _SellerBoardingListPageState();
}

class _SellerBoardingListPageState extends State<SellerBoardingListPage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text("Manage My Posts", style: TextStyle(fontWeight: FontWeight.bold)),
          elevation: 0,
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Colors.green,
            labelColor: Colors.green,
            unselectedLabelColor: Colors.grey,
            labelStyle: TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: "Boardings", icon: Icon(Icons.home_rounded)),
              Tab(text: "Foods", icon: Icon(Icons.fastfood_rounded)),
              Tab(text: "Market", icon: Icon(Icons.shopping_bag_rounded)),
              Tab(text: "Rides", icon: Icon(Icons.directions_bike_rounded)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
             ListingTab(type: 'boarding'),
             ListingTab(type: 'food'),
             ListingTab(type: 'market'),
             ListingTab(type: 'ride'),
          ],
        ),
      ),
    );
  }
}

class ListingTab extends StatefulWidget {
  final String type;
  const ListingTab({super.key, required this.type});

  @override
  State<ListingTab> createState() => _ListingTabState();
}

class _ListingTabState extends State<ListingTab> {
  List items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future load() async {
    setState(() => loading = true);
    if (widget.type == 'boarding') items = await ApiService.getSellerBoardings();
    else if (widget.type == 'food') items = await ApiService.getSellerFoods();
    else if (widget.type == 'market') items = await ApiService.getSellerMarketItems();
    else if (widget.type == 'ride') items = await ApiService.getSellerRides();
    
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator(color: Colors.green));
    if (items.isEmpty) return const Center(child: Text("You haven't posted anything yet."));

    return ListView.builder(
      padding: const EdgeInsets.all(15),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _PremiumSellerPostCard(
          item: item, 
          type: widget.type, 
          onUpdate: load,
        );
      },
    );
  }
}

class _PremiumSellerPostCard extends StatelessWidget {
  final Map item;
  final String type;
  final VoidCallback onUpdate;

  const _PremiumSellerPostCard({required this.item, required this.type, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    String title = item['title'] ?? item['name'] ?? 'Untitled';
    String subtitle = "";
    IconData icon = Icons.help_outline;
    Color color = Colors.grey;

    if (type == 'boarding') {
      subtitle = "Rs.${item['price']} - ${item['location']?['name'] ?? ''}";
      icon = Icons.home_rounded; color = Colors.blue;
    } else if (type == 'food') {
      subtitle = "Rs.${item['price']} - ${item['location']?['name'] ?? ''}";
      icon = Icons.restaurant_rounded; color = Colors.orange;
    } else if (type == 'market') {
      subtitle = "${item['category']} - Rs.${item['price']}";
      icon = Icons.shopping_bag_rounded; color = Colors.purple;
    } else if (type == 'ride') {
      subtitle = "${item['vehicle_type']} - ${item['vehicle_number']}";
      icon = Icons.directions_bike_rounded; color = Colors.teal;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 55, height: 55,
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
          child: item['image'] != null 
            ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.network(ApiService.getImageUrl(item['image']), fit: BoxFit.cover))
            : Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        trailing: PopupMenuButton<String>(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          onSelected: (val) async {
             if (val == 'edit') {
                Widget page;
                if (type == 'boarding') page = AddBoardingPage(boarding: item);
                else if (type == 'food') page = AddFoodPage(food: item);
                else if (type == 'market') page = AddMarketPage(marketItem: item);
                else page = AddRidePage(ride: item);
                
                await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
                onUpdate();
             } else {
                bool ok = false;
                if (type == 'boarding') ok = await ApiService.deleteBoarding(item['id'].toString());
                else if (type == 'food') ok = await ApiService.deleteFood(item['id'].toString());
                else if (type == 'market') ok = await ApiService.deleteMarketItem(item['id'].toString());
                else ok = await ApiService.deleteRide(item['id'].toString());
                
                if (ok) onUpdate();
             }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text("Edit")])),
            const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text("Delete", style: TextStyle(color: Colors.red))])),
          ],
        ),
      ),
    );
  }
}
