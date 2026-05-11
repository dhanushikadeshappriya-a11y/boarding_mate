import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:payhere_mobilesdk_flutter/payhere_mobilesdk_flutter.dart';
import '../services/api_service.dart';

class FoodListPage extends StatefulWidget {
  const FoodListPage({super.key});

  @override
  State<FoodListPage> createState() => _FoodListPageState();
}

class _FoodListPageState extends State<FoodListPage> {
  List foods = [];
  Map<String, dynamic>? profile;
  bool loading = true;
  List<String> favoriteFoodIds = [];

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  Future<void> loadInitialData() async {
    setState(() => loading = true);
    final results = await Future.wait([
      ApiService.getFoods(),
      ApiService.getProfile(),
      ApiService.getFavorites(),
    ]);
    setState(() {
      foods = results[0] as List;
      profile = results[1] as Map<String, dynamic>?;
      final favs = results[2] as Map<String, dynamic>;
      final favFoods = favs['foods'] as List?;
      favoriteFoodIds = favFoods?.map((f) => f['id'].toString()).toList() ?? [];
      loading = false;
    });
  }

  Future<void> _toggleFavorite(String itemId, bool isFav) async {
    bool ok;
    if (isFav) {
      ok = await ApiService.removeFavorite(itemId, 'food');
    } else {
      ok = await ApiService.addFavorite(itemId, 'food');
    }
    if (ok) {
      final favs = await ApiService.getFavorites();
      final favFoods = favs['foods'] as List?;
      setState(() {
        favoriteFoodIds = favFoods?.map((f) => f['id'].toString()).toList() ?? [];
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isFav ? "Removed from favorites" : "Added to favorites")));
    }
  }




  void _startPayment(Map food) {
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Unable to load profile. Please try again.")));
      return;
    }

    Map paymentObject = {
      "sandbox": ApiService.isSandbox,
      "merchant_id": ApiService.merchantId,
      "merchant_secret": ApiService.merchantSecret,
      "notify_url": "http://sample.com/notify",
      "order_id": "FOOD_${food['id']}_${DateTime.now().millisecondsSinceEpoch}",
      "items": food['name'],
      "amount": food['price'].toString(),
      "currency": "LKR",
      "first_name": profile!['name']?.split(' ').first ?? "Guest",
      "last_name": profile!['name']?.split(' ').last ?? "User",
      "email": profile!['email'] ?? "",
      "phone": profile!['phone'] ?? "",
      "address": profile!['address'] ?? "N/A",
      "city": "Colombo",
      "country": "Sri Lanka",
    };

    PayHere.startPayment(
      paymentObject,
      (paymentId) async {
        print("Payment Success: $paymentId");
        final success = await ApiService.createOrder(
          sellerId: food['seller_id'].toString(),
          itemId: food['id'].toString(),
          itemType: 'food',
          amount: food['price'].toString(),
          paymentId: paymentId,
        );
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Order placed successfully! Seller will contact you soon.")));
        }
      },
      (error) {
        print("Payment Failed: $error");
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Payment Failed: $error")));
      },
      () {
        print("Payment Dismissed");
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(title: const Text("Delicious Foods", style: TextStyle(fontWeight: FontWeight.bold)), elevation: 0),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : Column(
              children: [
                // FOOD CATEGORY CHIPS (Visual only for now)
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    children: [
                      _CategoryChip(label: "All", selected: true),
                      _CategoryChip(label: "Rice"),
                      _CategoryChip(label: "Kottu"),
                      _CategoryChip(label: "Snacks"),
                      _CategoryChip(label: "Drinks"),
                    ],
                  ),
                ),

                Expanded(
                  child: foods.isEmpty
                      ? const Center(child: Text("No foods available"))
                      : ListView.builder(
                          padding: const EdgeInsets.all(15),
                          itemCount: foods.length,
                          itemBuilder: (context, index) {
                            final food = foods[index];
                            final sellerPhone = food['seller']?['phone']?.toString();
                            final isFav = favoriteFoodIds.contains(food['id'].toString());

                            return _PremiumFoodCard(
                              food: food,
                              isFavorite: isFav,
                              onCall: () => ApiService.makeCall(sellerPhone ?? ''),
                              onPay: () => _startPayment(food),
                              onFavorite: () => _toggleFavorite(food['id'].toString(), isFav),
                            );
                          },
                        ),

                ),
              ],
            ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  const _CategoryChip({required this.label, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Chip(
        label: Text(label),
        backgroundColor: selected ? Colors.orange : Colors.white,
        labelStyle: TextStyle(color: selected ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
        elevation: 1,
        shadowColor: Colors.black.withOpacity(0.1),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey.shade200)),
      ),
    );
  }
}

class _PremiumFoodCard extends StatelessWidget {
  final Map food;
  final bool isFavorite;
  final VoidCallback onCall;
  final VoidCallback onPay;
  final VoidCallback onFavorite;
  const _PremiumFoodCard({required this.food, required this.isFavorite, required this.onCall, required this.onPay, required this.onFavorite});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // IMAGE
              ClipRRect(
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(25), bottomLeft: Radius.circular(25)),
                child: food['image'] != null
                    ? Image.network(ApiService.getImageUrl(food['image']), width: 130, height: 130, fit: BoxFit.cover)
                    : Container(
                        width: 130,
                        height: 130,
                        color: Colors.orange.shade50,
                        child: const Icon(Icons.fastfood, size: 50, color: Colors.orange),
                      ),
              ),

              // DETAILS
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(food['name'] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1)),
                          IconButton(
                            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: Colors.red, size: 20),
                            onPressed: onFavorite,
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                          ),
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(10)),
                            child: Text("Rs. ${food['price']}", style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Text(food['location']?['name'] ?? 'Unknown', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(food['description'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          // ACTIONS
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                // CALL BUTTON (Smaller)
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: onCall,
                    icon: const Icon(Icons.call, size: 16),
                    label: const Text("CALL", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                      side: const BorderSide(color: Colors.orange),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // PAY BUTTON (Primary)
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: onPay,
                    icon: const Icon(Icons.payment, size: 16, color: Colors.white),
                    label: const Text("PAY & ORDER", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
