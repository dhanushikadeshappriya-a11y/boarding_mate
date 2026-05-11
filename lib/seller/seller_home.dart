import 'package:flutter/material.dart';
import '../auth/login.dart';
import '../common/edit_profile_page.dart';
import '../services/api_service.dart';
import 'add_boarding.dart';
import 'add_food_page.dart';
import 'add_market.dart';
import 'add_ride.dart';
import 'seller_boarding_list.dart';
import 'orders_page.dart';
import 'rider_dashboard.dart';

class SellerHome extends StatefulWidget {
  const SellerHome({super.key});

  @override
  State<SellerHome> createState() => _SellerHomeState();
}

class _SellerHomeState extends State<SellerHome> {
  Map? myRide;
  bool loadingRide = true;

  @override
  void initState() {
    super.initState();
    _checkRide();
  }

  Future<void> _checkRide() async {
    setState(() => loadingRide = true);
    final rides = await ApiService.getSellerRides();
    setState(() {
      myRide = rides.isNotEmpty ? rides[0] : null;
      loadingRide = false;
    });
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
              child: const Icon(Icons.store, color: Colors.green),
            ),
            const SizedBox(width: 12),
            const Text("Seller Dashboard", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.black),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerProfilePage())),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // WELCOME SECTION
            const Text("Manage your business,", style: TextStyle(fontSize: 16, color: Colors.grey)),
            const Text("Grow your Reach", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 25),

            // STATS / BANNER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.green.shade600, Colors.green.shade400]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text("Total Posts", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  SizedBox(height: 8),
                  Text("Active Listings", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            const SizedBox(height: 35),
            const Text("Quick Actions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            // GRID MENU
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              childAspectRatio: 1.1,
              children: [
                _PremiumMenuCard(
                  icon: Icons.add_home_rounded,
                  label: "Add Boarding",
                  color: Colors.blue,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddBoardingPage())),
                ),
                _PremiumMenuCard(
                  icon: Icons.restaurant_rounded,
                  label: "Add Foods",
                  color: Colors.orange,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddFoodPage())),
                ),
                _PremiumMenuCard(
                  icon: Icons.shopping_bag_rounded,
                  label: "Market Items",
                  color: Colors.purple,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddMarketPage())),
                ),
                _PremiumMenuCard(
                  icon: Icons.directions_bike_rounded,
                  label: myRide == null ? "Register Ride" : "Rider Dashboard",
                  color: Colors.teal,
                  onTap: () async {
                    if (myRide == null) {
                      final registered = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddRidePage()));
                      if (registered == true) _checkRide();
                    } else {
                      final deleted = await Navigator.push(context, MaterialPageRoute(builder: (_) => RiderDashboard(ride: myRide!)));
                      if (deleted == true) _checkRide();
                    }
                  },
                ),
                _PremiumMenuCard(
                  icon: Icons.list_alt_rounded,
                  label: "My Posts",
                  color: Colors.redAccent,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerBoardingListPage())),
                ),
                _PremiumMenuCard(
                  icon: Icons.shopping_basket_rounded,
                  label: "New Orders",
                  color: Colors.indigo,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerOrdersPage())),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumMenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PremiumMenuCard({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

// ================= SELLER PROFILE PAGE =================

class SellerProfilePage extends StatefulWidget {
  const SellerProfilePage({super.key});

  @override
  State<SellerProfilePage> createState() => _SellerProfilePageState();
}

class _SellerProfilePageState extends State<SellerProfilePage> {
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
                    backgroundColor: Colors.green,
                    child: Icon(Icons.person, size: 60, color: Colors.white),
                  ),
                  const SizedBox(height: 15),
                  Text(user?['name'] ?? "Seller User", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(user?['email'] ?? "seller@email.com", style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 30),
                  
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey.shade200)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          _ProfileInfoTile(icon: Icons.badge, title: "Role", subtitle: user?['role']?.toString().toUpperCase() ?? "SELLER"),
                          const Divider(indent: 50),
                          _ProfileInfoTile(icon: Icons.phone, title: "Phone", subtitle: user?['phone'] ?? "Not added"),
                          const Divider(indent: 50),
                          _ProfileInfoTile(icon: Icons.location_on, title: "Location", subtitle: user?['location']?['name'] ?? "Not added"),
                          const Divider(indent: 50),
                          _ProfileInfoTile(icon: Icons.home, title: "Address", subtitle: user?['address'] ?? "Not added"),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text("EDIT PROFILE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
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

class _ProfileInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ProfileInfoTile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: Colors.green, size: 20)),
      title: Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
    );
  }
}
