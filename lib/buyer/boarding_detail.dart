import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:payhere_mobilesdk_flutter/payhere_mobilesdk_flutter.dart';
import '../services/api_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class BoardingDetailPage extends StatefulWidget {
  final Map boarding;
  const BoardingDetailPage({super.key, required this.boarding});

  @override
  State<BoardingDetailPage> createState() => _BoardingDetailPageState();
}

class _BoardingDetailPageState extends State<BoardingDetailPage> {
  Map<String, dynamic>? profile;
  bool loadingProfile = true;
  bool isFavorite = false;
  bool loadingFavorite = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _checkFavorite();
  }

  Future<void> _loadProfile() async {
    final data = await ApiService.getProfile();
    if (mounted) {
      setState(() {
        profile = data;
        loadingProfile = false;
      });
    }
  }

  Future<void> _checkFavorite() async {
    final favorites = await ApiService.getFavorites();
    final boardings = favorites['boardings'] as List?;
    final found = boardings?.any((b) => b['id'].toString() == widget.boarding['id'].toString());
    if (mounted) {
      setState(() {
        isFavorite = found ?? false;
        loadingFavorite = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    setState(() => loadingFavorite = true);
    bool ok;
    if (isFavorite) {
      ok = await ApiService.removeFavorite(widget.boarding['id'].toString(), 'boarding');
    } else {
      ok = await ApiService.addFavorite(widget.boarding['id'].toString(), 'boarding');
    }
    if (ok && mounted) {
      setState(() {
        isFavorite = !isFavorite;
        loadingFavorite = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isFavorite ? "Added to favorites" : "Removed from favorites")));
    } else if (mounted) {
      setState(() => loadingFavorite = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update favorite")));
    }
  }




  void _startPayment() {
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Unable to load profile. Please try again.")));
      return;
    }

    Map paymentObject = {
      "sandbox": ApiService.isSandbox,
      "merchant_id": ApiService.merchantId,
      "merchant_secret": ApiService.merchantSecret,
      "notify_url": "http://sample.com/notify",
      "order_id": "BOARD_${widget.boarding['id']}_${DateTime.now().millisecondsSinceEpoch}",
      "items": widget.boarding['title'],
      "amount": widget.boarding['price'].toString(),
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
          sellerId: widget.boarding['seller_id'].toString(),
          itemId: widget.boarding['id'].toString(),
          itemType: 'boarding',
          amount: widget.boarding['price'].toString(),
          paymentId: paymentId,
        );
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Boarding Booked Successfully!")));
          Navigator.pop(context, true); // Return true to refresh list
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
    final seller = widget.boarding['seller'];
    final sellerPhone = seller != null ? seller['phone']?.toString() : null;
    final locationName = widget.boarding['location']?['name'] ?? 'Unknown';

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // 🖼️ PREMIUM IMAGE HEADER
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            actions: [
              IconButton(
                icon: loadingFavorite
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: Colors.red),
                onPressed: _toggleFavorite,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: widget.boarding['image'] != null
                  ? Image.network(ApiService.getImageUrl(widget.boarding['image']), fit: BoxFit.cover)
                  : Container(
                      color: Colors.green.shade50,
                      child: const Icon(Icons.home_work_outlined, size: 80, color: Colors.green),
                    ),
            ),
          ),


          // 📄 DETAILS SECTION
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: widget.boarding['status'] == 'sold out' ? Colors.red : Colors.green, 
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          widget.boarding['status'] == 'sold out' ? "UNAVAILABLE" : "AVAILABLE", 

                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Text(
                        widget.boarding['is_shared'] == 1 || widget.boarding['is_shared'] == true
                            ? "Rs. ${widget.boarding['price']} / person"
                            : "Rs. ${widget.boarding['price']}",
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.green),
                      ),

                    ],
                  ),
                  const SizedBox(height: 20),

                  Text(
                    widget.boarding['title'] ?? '',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 18, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        locationName,
                        style: const TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (widget.boarding['is_shared'] == 1 || widget.boarding['is_shared'] == true) ...[
                    Row(
                      children: [
                        const Icon(Icons.people, size: 18, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          "Shared Boarding: ${widget.boarding['filled']} / ${widget.boarding['capacity']} filled",
                          style: const TextStyle(fontSize: 16, color: Colors.black54, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 30),

                  const Divider(),
                  const SizedBox(height: 20),

                  const Text(
                    "Description",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.boarding['description'] ?? "No description provided for this boarding place.",
                    style: const TextStyle(fontSize: 15, color: Colors.black54, height: 1.6),
                  ),

                  const SizedBox(height: 40),

                   // 📞 ACTIONS
                  Row(
                    children: [
                      // CALL BUTTON
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 55,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.green, width: 2),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            onPressed: () {
                              if (sellerPhone == null || sellerPhone.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Seller phone not available")));
                                return;
                              }
                              ApiService.makeCall(sellerPhone);
                            },
                            child: const Icon(Icons.call, color: Colors.green, size: 24),
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      // PAY BUTTON
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 55,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.payment, color: Colors.white),
                            label: const Text("PAY & BOOK", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              elevation: 4,
                              shadowColor: Colors.green.withOpacity(0.3),
                            ),
                            onPressed: widget.boarding['status'] == 'sold out' ? null : _startPayment,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // 📍 MAP SECTION
                  if (widget.boarding['latitude'] != null && widget.boarding['longitude'] != null) ...[
                    const Text(
                      "Location on Map",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(
                              double.parse(widget.boarding['latitude'].toString()),
                              double.parse(widget.boarding['longitude'].toString()),
                            ),
                            initialZoom: 15.0,
                            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none), // Static map for detail
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                              subdomains: const ['a', 'b', 'c'],
                              userAgentPackageName: 'com.boardingmate.app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(
                                    double.parse(widget.boarding['latitude'].toString()),
                                    double.parse(widget.boarding['longitude'].toString()),
                                  ),
                                  width: 40,
                                  height: 40,
                                  child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
