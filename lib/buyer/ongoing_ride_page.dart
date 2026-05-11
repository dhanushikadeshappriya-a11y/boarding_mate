import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class OngoingRidePage extends StatefulWidget {
  final Map order;
  final Map ride;
  final bool isRider;

  const OngoingRidePage({
    super.key,
    required this.order,
    required this.ride,
    this.isRider = false,
  });

  @override
  State<OngoingRidePage> createState() => _OngoingRidePageState();
}

class _OngoingRidePageState extends State<OngoingRidePage> {
  bool completing = false;
  final MapController _mapController = MapController();
  Timer? _statusTimer;
  bool _paymentDialogShown = false;
  
  LatLng get _riderLoc => LatLng(
    double.tryParse(widget.ride['latitude']?.toString() ?? '6.8213') ?? 6.8213,
    double.tryParse(widget.ride['longitude']?.toString() ?? '80.0416') ?? 80.0416,
  );

  // Mock destination for visual beauty
  LatLng get _destLoc => LatLng(_riderLoc.latitude + 0.005, _riderLoc.longitude + 0.005);

  @override
  void initState() {
    super.initState();
    if (!widget.isRider) {
      _startStatusPolling();
    }
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  void _startStatusPolling() {
    _checkStatus();
    _statusTimer = Timer.periodic(const Duration(seconds: 5), (timer) => _checkStatus());
  }

  Future<void> _checkStatus() async {
    try {
      final buyerOrders = await ApiService.getBuyerOrders();
      final updatedOrder = buyerOrders.firstWhere((o) => o['id'] == widget.order['id'], orElse: () => null);
      
      if (updatedOrder != null && updatedOrder['status'] == 'completed' && !_paymentDialogShown) {
        _paymentDialogShown = true;
        _statusTimer?.cancel();
        _showPaymentChoice(updatedOrder);
      }
    } catch (e) {
      print("Polling error: $e");
    }
  }

  void _showPaymentChoice(Map order) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => WillPopScope(
        onWillPop: () async => false,
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 60),
              const SizedBox(height: 20),
              const Text("Ride Completed!", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text("Total Fare: LKR ${order['amount']}", style: const TextStyle(fontSize: 18, color: Colors.blue, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              const Text("How would you like to pay?", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _payWithCash(order),
                      icon: const Icon(Icons.money),
                      label: const Text("CASH"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _payWithCard(order),
                      icon: const Icon(Icons.credit_card),
                      label: const Text("CARD"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _payWithCash(Map order) async {
    Navigator.pop(context); // Close sheet
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Processing Cash Payment...")));
    await ApiService.updateOrderStatus(order['id'], "completed", paymentId: "CASH");
    if (mounted) {
      Navigator.pop(context); // Back to Home
    }
  }

  Future<void> _payWithCard(Map order) async {
    Navigator.pop(context); // Close sheet
    ApiService.startPayHerePayment(
      context,
      amount: double.tryParse(order['amount'].toString()) ?? 0,
      orderId: "RIDE_${order['id']}",
      itemsDescription: "Ride payment for order #${order['id']}",
      onSuccess: (paymentId) async {
        await ApiService.updateOrderStatus(order['id'], "completed", paymentId: paymentId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Payment Successful!")));
          Navigator.pop(context); // Back to Home
        }
      },
      onError: (err) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Payment Error: $err")));
           _paymentDialogShown = false; // Reset to allow retry
           _startStatusPolling(); // Restart polling
        }
      },
    );
  }

  Future<void> _callSOS() async {
    ApiService.makeCall('119');
  }

  Future<void> _callPartner() async {
    final phone = widget.isRider 
        ? (widget.order['buyer'] != null ? widget.order['buyer']['phone'] : null)
        : (widget.ride['seller'] != null ? widget.ride['seller']['phone'] : widget.ride['phone']);
    if (phone == null) return;
    
    ApiService.makeCall(phone);
  }

  Future<void> _completeRide() async {
    setState(() => completing = true);
    bool ok = await ApiService.updateOrderStatus(widget.order['id'], "completed");
    if (ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ride Completed!")));
        Navigator.pop(context);
      }
    }
    if (mounted) setState(() => completing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 🗺️ REAL MAP BACKGROUND
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              center: _riderLoc,
              zoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                subdomains: ['a', 'b', 'c'],
                userAgentPackageName: 'com.boardingmate.app',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [_riderLoc, _destLoc],
                    strokeWidth: 4.0,
                    color: Colors.blue.withOpacity(0.7),
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _riderLoc,
                    child: const Icon(Icons.local_taxi, color: Colors.blue, size: 30),
                  ),
                  Marker(
                    point: _destLoc,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 30),
                  ),
                ],
              ),
            ],
          ),
          
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(0.2),
                  Colors.transparent,
                  Colors.white.withOpacity(0.5),
                ],
              ),
            ),
          ),
          
          // 🛡️ TOP SAFETY BAR
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.security, color: Colors.green, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          "Safety Shield Active",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey[800]),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _callSOS,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.emergency, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text("SOS 119", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 🎛️ BOTTOM INFO PANEL
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundImage: NetworkImage(ApiService.getImageUrl(widget.ride['image'])),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isRider ? "Partner: ${widget.order['buyer']?['name'] ?? 'Buyer'}" : "Rider: ${widget.ride['name']}",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            Text(
                              widget.ride['vehicle_type'] ?? "Standard Ride",
                              style: TextStyle(color: Colors.grey[600], fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "LKR ${widget.order['amount']}",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue),
                          ),
                          const Text("Total Fare", style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 40),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _callPartner,
                          icon: const Icon(Icons.phone),
                          label: const Text("Call Partner"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[50],
                            foregroundColor: Colors.blue,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      if (widget.isRider)
                        Expanded(
                          child: ElevatedButton(
                            onPressed: completing ? null : _completeRide,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: completing 
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("Complete Ride"),
                          ),
                        ),
                      if (!widget.isRider)
                        const Expanded(
                          child: Column(
                            children: [
                              Text("Ride in Progress", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                              Text("Estimated: 15 mins", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
