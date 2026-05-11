import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class MarketListPage extends StatefulWidget {
  const MarketListPage({super.key});

  @override
  State<MarketListPage> createState() => _MarketListPageState();
}

class _MarketListPageState extends State<MarketListPage> {
  List items = [];
  bool loading = true;
  List<String> favoriteMarketItemIds = [];

  @override
  void initState() {
    super.initState();
    loadItems();
  }

  Future<void> loadItems() async {
    setState(() => loading = true);
    final results = await Future.wait([
      ApiService.getMarketItems(),
      ApiService.getFavorites(),
    ]);
    setState(() {
      items = results[0] as List;
      final favs = results[1] as Map<String, dynamic>;
      final favItems = favs['market_items'] as List?;
      favoriteMarketItemIds = favItems?.map((m) => m['id'].toString()).toList() ?? [];
      loading = false;
    });
  }

  Future<void> _toggleFavorite(String itemId, bool isFav) async {
    bool ok;
    if (isFav) {
      ok = await ApiService.removeFavorite(itemId, 'market_item');
    } else {
      ok = await ApiService.addFavorite(itemId, 'market_item');
    }
    if (ok) {
      final favs = await ApiService.getFavorites();
      final favItems = favs['market_items'] as List?;
      setState(() {
        favoriteMarketItemIds = favItems?.map((m) => m['id'].toString()).toList() ?? [];
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isFav ? "Removed from favorites" : "Added to favorites")));
    }
  }




  Future<void> _buyItem(Map item) async {
    final amount = double.tryParse(item['price']?.toString() ?? '0') ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid item price")));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Processing Payment...")));

    ApiService.startPayHerePayment(
      context,
      amount: amount,
      orderId: "MARKET_${item['id']}_${DateTime.now().millisecondsSinceEpoch}",
      itemsDescription: "Purchase of ${item['name']}",
      onSuccess: (paymentId) async {
        final ok = await ApiService.createOrder(
          sellerId: item['seller_id'].toString(),
          itemId: item['id'].toString(),
          itemType: "MarketItem",
          amount: amount.toStringAsFixed(2),
          paymentId: paymentId,
        );

        if (ok) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Purchase Successful! Order sent to seller.")));
            loadItems(); // Refresh to potentially show 'Sold' or just update list
          }
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Payment recorded, but order creation failed. Please contact support.")));
        }
      },
      onError: (err) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Payment Failed: $err")));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(title: const Text("Student Market", style: TextStyle(fontWeight: FontWeight.bold)), elevation: 0),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : Column(
              children: [
                // SEARCH BAR (Visual only)
                Container(
                  padding: const EdgeInsets.all(20),
                  color: Colors.white,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Search for books, electronics...",
                      prefixIcon: const Icon(Icons.search, color: Colors.blueAccent),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                ),

                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text("No items found in market"))
                      : GridView.builder(
                          padding: const EdgeInsets.all(15),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.7, mainAxisSpacing: 15, crossAxisSpacing: 15),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final sellerPhone = item['seller']?['phone']?.toString();
                            final isFav = favoriteMarketItemIds.contains(item['id'].toString());

                            return _PremiumMarketCard(
                              item: item, 
                              isFavorite: isFav,
                              onCall: () => ApiService.makeCall(sellerPhone ?? ''),
                              onBuy: () => _buyItem(item),
                              onFavorite: () => _toggleFavorite(item['id'].toString(), isFav),
                            );

                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _PremiumMarketCard extends StatelessWidget {
  final Map item;
  final bool isFavorite;
  final VoidCallback onCall;
  final VoidCallback onBuy;
  final VoidCallback onFavorite;
  const _PremiumMarketCard({required this.item, required this.isFavorite, required this.onCall, required this.onBuy, required this.onFavorite});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // IMAGE
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
                  child: item['image'] != null
                      ? Image.network(ApiService.getImageUrl(item['image']), width: double.infinity, height: double.infinity, fit: BoxFit.cover)
                      : Container(
                          width: double.infinity,
                          height: double.infinity,
                          color: Colors.blueAccent.withOpacity(0.05),
                          child: const Icon(Icons.shopping_bag_outlined, size: 50, color: Colors.blueAccent),
                        ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.blueAccent, borderRadius: BorderRadius.circular(10)),
                    child: Text(item['category'] ?? 'ITEM', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), shape: BoxShape.circle),
                    child: IconButton(
                      icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: Colors.red, size: 18),
                      onPressed: onFavorite,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                    ),
                  ),
                ),
              ],
            ),
          ),


          // DETAILS
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1),
                const SizedBox(height: 4),
                Text("Rs. ${item['price']}", style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 15)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(child: Text(item['location']?['name'] ?? 'Unknown', style: const TextStyle(color: Colors.grey, fontSize: 11), maxLines: 1)),
                  ],
                ),
                const SizedBox(height: 12),
                
                // BUTTONS
                Row(
                  children: [
                    // CALL ICON BUTTON
                    Container(
                      height: 35,
                      width: 45,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.phone, size: 18, color: Colors.blueAccent),
                        onPressed: onCall,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // BUY NOW BUTTON
                    Expanded(
                      child: SizedBox(
                        height: 35,
                        child: ElevatedButton(
                          onPressed: onBuy,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent, 
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), 
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text("BUY NOW", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
