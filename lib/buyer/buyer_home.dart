import 'package:flutter/material.dart';
import '../auth/login.dart';
import '../common/edit_profile_page.dart';
import '../services/api_service.dart';
import 'ongoing_ride_page.dart';
import 'boarding_list.dart';
import 'boarding_detail.dart';
import 'buyer_orders_page.dart';


import '../buyer/food_list_page.dart';
import 'ride_screen.dart';
import 'chatbot.dart';
import 'market_list.dart';
import 'reminder.dart';

class BuyerHome extends StatefulWidget {
  const BuyerHome({super.key});

  @override
  State<BuyerHome> createState() => _BuyerHomeState();
}

class _BuyerHomeState extends State<BuyerHome> {
  int _currentIndex = 0;
  Map? _activeRide;
  bool _loadingActive = true;

  @override
  void initState() {
    super.initState();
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
        _loadingActive = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.apartment, color: Colors.green),
            ),
            const SizedBox(width: 12),
            const Text("Boarding Mate", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.black),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BuyerProfilePage())),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // WELCOME SECTION
            const Text("Hello Student,", style: TextStyle(fontSize: 16, color: Colors.grey)),
            const Text("Find what you need", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            if (_activeRide != null) ...[
              _buildActiveRideBanner(),
              const SizedBox(height: 20),
            ],

            // BANNER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.green.shade700, Colors.green.shade400], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 10))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Need a place to stay?", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text("Browse the best boardings near your university.", style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 15),
                  ElevatedButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoardingListPage())),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Browse Now", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 35),
            const Text("Our Services", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            // GRID MENU
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              childAspectRatio: 0.85,
              children: [
                _BuyerMenuItem(icon: Icons.house_rounded, label: "Boarding", color: Colors.blue, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoardingListPage()))),
                _BuyerMenuItem(icon: Icons.fastfood_rounded, label: "Foods", color: Colors.orange, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FoodListPage()))),
                _BuyerMenuItem(icon: Icons.directions_car_rounded, label: "Rides", color: Colors.teal, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RideScreen()))),
                _BuyerMenuItem(icon: Icons.smart_toy_rounded, label: "AI Chat", color: Colors.indigo, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen()))),
                _BuyerMenuItem(icon: Icons.alarm_on_rounded, label: "Reminders", color: Colors.redAccent, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReminderPage()))),
                _BuyerMenuItem(icon: Icons.shopping_basket_rounded, label: "Market", color: Colors.purple, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketListPage()))),
              ],
            ),
          ],
        ),
      ),

      bottomNavigationBar: Container(
        decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: Colors.green,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            setState(() => _currentIndex = index);
            if (index == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesPage()));
            if (index == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Home"),
            BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), label: "Favorites"),
            BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: "Settings"),
          ],
        ),
      ),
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
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade600, Colors.blue.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.directions_car_filled, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                  ),
                  const Text(
                    "Tap to return to your current ride",
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _BuyerMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _BuyerMenuItem({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 28)),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

// ================= BUYER PROFILE PAGE =================

class BuyerProfilePage extends StatefulWidget {
  const BuyerProfilePage({super.key});

  @override
  State<BuyerProfilePage> createState() => _BuyerProfilePageState();
}

class _BuyerProfilePageState extends State<BuyerProfilePage> {
  Map<String, dynamic>? user;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() => loading = true);
    final data = await ApiService.getProfile();
    setState(() {
      user = data;
      loading = false;
    });
  }

  void logout(BuildContext context) {
    ApiService.logout();
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Profile"), elevation: 0),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 55,
                    backgroundColor: Colors.blue,
                    child: Icon(Icons.person, size: 60, color: Colors.white),
                  ),
                  const SizedBox(height: 15),
                  Text(user?['name'] ?? "Buyer User", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(user?['email'] ?? "buyer@email.com", style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 30),

                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey.shade200)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          _InfoTile(icon: Icons.badge, title: "Role", subtitle: user?['role']?.toString().toUpperCase() ?? "BUYER", color: Colors.blue),
                          const Divider(indent: 50),
                          _InfoTile(icon: Icons.phone, title: "Phone", subtitle: user?['phone'] ?? "Not added", color: Colors.blue),
                          const Divider(indent: 50),
                          _InfoTile(icon: Icons.location_on, title: "Preferred Location", subtitle: user?['location']?['name'] ?? "Not added", color: Colors.blue),
                          const Divider(indent: 50),
                          _InfoTile(icon: Icons.home, title: "Address", subtitle: user?['address'] ?? "Not added", color: Colors.blue),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey.shade200)),
                    child: ListTile(
                      leading: const Icon(Icons.shopping_bag, color: Colors.green),
                      title: const Text("My Orders & Bookings", style: TextStyle(fontWeight: FontWeight.bold)),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const BuyerOrdersPage()));
                      },
                    ),
                  ),

                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(

                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text("EDIT PROFILE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      onPressed: () async {
                        final updated = await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilePage()));
                        if (updated == true) loadProfile();
                      },
                    ),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: const Text("LOGOUT", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      onPressed: () => logout(context),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _InfoTile({required this.icon, required this.title, required this.subtitle, required this.color});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
      title: Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
    );
  }
}

// FAVORITES PAGE AND SETTINGS PAGE (Placeholder UI)
// FAVORITES PAGE AND SETTINGS PAGE (Placeholder UI)
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  Map<String, dynamic> favorites = {"boardings": [], "foods": [], "market_items": []};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    setState(() => loading = true);
    final data = await ApiService.getFavorites();
    setState(() {
      favorites = data;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Favorites"), elevation: 0),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : RefreshIndicator(
              onRefresh: loadFavorites,
              color: Colors.green,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (favorites['boardings'] != null && favorites['boardings'].isNotEmpty) ...[
                    const Text("Boardings", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                    const SizedBox(height: 10),
                    ...favorites['boardings'].map((b) => _buildItemTile(b, 'boarding')).toList(),
                    const SizedBox(height: 20),
                  ],
                  if (favorites['foods'] != null && favorites['foods'].isNotEmpty) ...[
                    const Text("Foods", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
                    const SizedBox(height: 10),
                    ...favorites['foods'].map((f) => _buildItemTile(f, 'food')).toList(),
                    const SizedBox(height: 20),
                  ],
                  if (favorites['market_items'] != null && favorites['market_items'].isNotEmpty) ...[
                    const Text("Market Items", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purple)),
                    const SizedBox(height: 10),
                    ...favorites['market_items'].map((m) => _buildItemTile(m, 'market_item')).toList(),
                    const SizedBox(height: 20),
                  ],
                  if (favorites['boardings'].isEmpty && favorites['foods'].isEmpty && favorites['market_items'].isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 50),
                        child: Text("No favorites added yet.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildItemTile(Map item, String type) {
    String title = item['title'] ?? item['name'] ?? 'N/A';
    String subtitle = "Rs. ${item['price']}";
    String? imageUrl = item['image'];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 0,
      borderOnForeground: false,
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: imageUrl != null
              ? Image.network(ApiService.getImageUrl(imageUrl), width: 50, height: 50, fit: BoxFit.cover)
              : Container(width: 50, height: 50, color: Colors.grey.shade200, child: const Icon(Icons.image_not_supported, color: Colors.grey)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w500)),
        trailing: IconButton(
          icon: const Icon(Icons.favorite, color: Colors.red),
          onPressed: () async {
            bool ok = await ApiService.removeFavorite(item['id'].toString(), type);
            if (ok) {
              loadFavorites();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Removed from favorites")));
            }
          },
        ),
        onTap: () {
          if (type == 'boarding') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => BoardingDetailPage(boarding: item))).then((_) => loadFavorites());
          }
        },
      ),
    );
  }
}


class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notif = true;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(title: const Text("Notifications"), value: notif, onChanged: (v) => setState(() => notif = v)),
          const Divider(),
          const ListTile(leading: Icon(Icons.info_outline), title: Text("About"), subtitle: Text("Boarding Mate v1.1.0")),
        ],
      ),
    );
  }
}
