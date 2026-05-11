import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:payhere_mobilesdk_flutter/payhere_mobilesdk_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class ApiService {
  // Use 10.0.2.2 for Android Emulator, or your machine's local IP for physical devices
  static const String baseUrl = "http://10.0.2.2:8000/api";
  
  // Helper to construct full image URL from relative path
  static String getImageUrl(String? path) {
    if (path == null || path.isEmpty) return "";
    if (path.startsWith("http")) return path; // Already a full URL
    final host = baseUrl.replaceAll("/api", "");
    return "$host/storage/$path";
  }

  // Helper to open phone dialer
  static Future<void> makeCall(String phone) async {
    final Uri url = Uri.parse("tel:$phone");
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        // Fallback for some emulators/devices where canLaunchUrl might fail
        await launchUrl(url);
      }
    } catch (e) {
      print("Could not launch dialer: $e");
    }
  }

  
  // =========================
  // 💳 PAYHERE CONFIG (ADD YOUR KEYS HERE)
  // =========================
  static const String merchantId = "1235474";
  static const String merchantSecret = "NDI1NDA3ODM0NDE1NDk4NDI3MDAyMjQzODU4MDcwODYzMjI5NTUy";
  static const bool isSandbox = true;

  // =========================
  // 🔐 TOKEN HELPERS
  // =========================
  static Future<void> saveAuthData(String token, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("token", token);
    await prefs.setString("role", role);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<Map<String, String>> authHeader() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    return {
      "Authorization": "Bearer $token",
      "Accept": "application/json",
    };
  }

  // =========================
  // 📍 LOCATIONS
  // =========================
  static Future<List<dynamic>> getLocations() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/locations"), 
        headers: {"Accept": "application/json"}
      );
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) {
      return [];
    }
  }

  // =========================
  // 📝 REGISTER / LOGIN / PROFILE
  // =========================
  static Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? phone,
    String? address,
    String? locationId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/register"),
        headers: {"Accept": "application/json", "Content-Type": "application/json"},
        body: jsonEncode({
          "name": name,
          "email": email,
          "password": password,
          "password_confirmation": password,
          "role": role,
          "phone": phone,
          "address": address,
          "location_id": locationId,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 201) {
        print("Registration Failed Status: ${response.statusCode}");
        print("Registration Failed Body: ${response.body}");
      }
      return response.statusCode == 201;
    } catch (e) { 
      print("Registration Exception: $e");
      return false; 
    }
  }

  static Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/login"),
        headers: {"Accept": "application/json", "Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['token'] != null) await saveAuthData(data['token'], data['user']['role']);
        return data;
      } else {
        print("Login Failed Status: ${response.statusCode}");
        print("Login Failed Body: ${response.body}");
        return null;
      }
    } catch (e) { 
      print("Login Exception: $e");
      return null; 
    }
  }

  static Future<Map<String, dynamic>?> getProfile() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/profile"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : null;
    } catch (e) { return null; }
  }

  static Future<bool> updateProfile({
    required String name,
    String? phone,
    String? address,
    String? locationId,
  }) async {
    try {
      final response = await http.put(
        Uri.parse("$baseUrl/profile"),
        headers: await _jsonHeaders(),
        body: jsonEncode({
          "name": name,
          "phone": phone,
          "address": address,
          "location_id": (locationId == null || locationId == "" || locationId == "null") ? null : locationId,
        }),
      );

      if (response.statusCode != 200) {
        print("Update Profile Failed: ${response.statusCode}");
        print("Body: ${response.body}");
      }
      
      return response.statusCode == 200;
    } catch (e) {
      print("Update Profile Error: $e");
      return false;
    }
  }

  // =========================
  // 🏠 SELLER – BOARDINGS
  // =========================
  static Future<String?> saveBoarding(String title, String locId, String price, String desc, File? image, {String? id, double? lat, double? lng, bool? isShared, int? capacity, int? filled}) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(id == null ? "$baseUrl/seller/boardings" : "$baseUrl/seller/boardings/$id"));
      request.headers.addAll(await authHeader());
      request.fields['title'] = title;
      request.fields['location_id'] = locId;
      request.fields['price'] = price;
      request.fields['description'] = desc;
      if (lat != null) request.fields['latitude'] = lat.toString();
      if (lng != null) request.fields['longitude'] = lng.toString();
      if (isShared != null) request.fields['is_shared'] = isShared ? '1' : '0';
      if (capacity != null) request.fields['capacity'] = capacity.toString();
      if (filled != null) request.fields['filled'] = filled.toString();
      
      if (image != null) request.files.add(await http.MultipartFile.fromPath('image', image.path));
      
      var res = await http.Response.fromStream(await request.send());
      
      if (res.statusCode == 201 || res.statusCode == 200) {
        return null; // Success
      } else {
        print("Save Boarding Failed: ${res.statusCode}");
        print("Response Body: ${res.body}");
        try {
          final data = jsonDecode(res.body);
          return data['error'] ?? data['message'] ?? "Operation failed (${res.statusCode})";
        } catch (_) {
          return "Operation failed (${res.statusCode})";
        }
      }
    } catch (e) {
      print("Save Boarding Exception: $e");
      return e.toString();
    }
  }



  static Future<List<dynamic>> getSellerBoardings() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/seller/boardings"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<bool> deleteBoarding(String id) async {
    try {
      final response = await http.delete(Uri.parse("$baseUrl/seller/boardings/$id"), headers: await authHeader());
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  // =========================
  // 🍔 SELLER – FOODS
  // =========================
  static Future<bool> saveFood(String name, String price, String desc, String locId, File? image, {String? id}) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(id == null ? "$baseUrl/seller/foods" : "$baseUrl/seller/foods/$id"));
      request.headers.addAll(await authHeader());
      request.fields['name'] = name;
      request.fields['price'] = price;
      request.fields['description'] = desc;
      request.fields['location_id'] = locId;
      if (image != null) request.files.add(await http.MultipartFile.fromPath('image', image.path));
      var res = await http.Response.fromStream(await request.send());
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getSellerFoods() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/seller/foods"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<bool> deleteFood(String id) async {
    try {
      final response = await http.delete(Uri.parse("$baseUrl/seller/foods/$id"), headers: await authHeader());
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  // =========================
  // 🛍️ SELLER – MARKET ITEMS
  // =========================
  static Future<bool> saveMarketItem(String name, String price, String cat, String locId, File? image, {String? id}) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(id == null ? "$baseUrl/seller/market-items" : "$baseUrl/seller/market-items/$id"));
      request.headers.addAll(await authHeader());
      request.fields['name'] = name;
      request.fields['price'] = price;
      request.fields['category'] = cat;
      request.fields['location_id'] = locId;
      if (image != null) request.files.add(await http.MultipartFile.fromPath('image', image.path));
      var res = await http.Response.fromStream(await request.send());
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getSellerMarketItems() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/seller/market-items"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<bool> deleteMarketItem(String id) async {
    try {
      final response = await http.delete(Uri.parse("$baseUrl/seller/market-items/$id"), headers: await authHeader());
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  // =========================
  // 🚲 SELLER – RIDES
  // =========================
  static Future<bool> saveRide(String name, String type, String num, String locId, File? image, {String? id, String? rate, double? lat, double? lng}) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(id == null ? "$baseUrl/seller/rides" : "$baseUrl/seller/rides/$id"));
      request.headers.addAll(await authHeader());
      request.fields['name'] = name;
      request.fields['vehicle_type'] = type;
      request.fields['vehicle_number'] = num;
      request.fields['location_id'] = locId;
      if (rate != null) request.fields['rate_per_km'] = rate;
      if (lat != null) request.fields['latitude'] = lat.toString();
      if (lng != null) request.fields['longitude'] = lng.toString();
      
      if (image != null) request.files.add(await http.MultipartFile.fromPath('image', image.path));
      var res = await http.Response.fromStream(await request.send());
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getSellerRides() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/seller/rides"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<bool> deleteRide(String id) async {
    try {
      final response = await http.delete(Uri.parse("$baseUrl/seller/rides/$id"), headers: await authHeader());
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<bool> toggleRideStatus(bool isOnline) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/seller/rides/toggle-status"),
        headers: await _jsonHeaders(),
        body: jsonEncode({"is_online": isOnline}),
      );
      print("Toggle Ride Status: ${response.statusCode}");
      print("Response Body: ${response.body}");
      return response.statusCode == 200;
    } catch (e) { 
      print("Toggle Ride Status Error: $e");
      return false; 
    }
  }

  // =========================
  // 🛒 BUYER ROUTES
  // =========================
  static Future<List<dynamic>> getBoardings() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/boardings"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<List<dynamic>> searchBoardings(double lat, double lng, double radius) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/buyer/boardings/search?latitude=$lat&longitude=$lng&radius=$radius"), 
        headers: await authHeader()
      );
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<String> getAiContext() async {
    try {
      final boards = await getBoardings();
      final foods = await getFoods();
      
      String context = "Available Boardings:\n";
      for (var b in boards) {
        String type = b['is_shared'] == 1 || b['is_shared'] == true ? "Shared" : "Private";
        String capacityInfo = "";
        if (b['is_shared'] == 1 || b['is_shared'] == true) {
          capacityInfo = " (Filled: ${b['filled']}/${b['capacity']})";
        }
        context += "- ${b['title']} at ${b['location']?['name']}, Type: $type$capacityInfo, Price: Rs. ${b['price']}. ${b['description']}. Coordinates: [${b['latitude']}, ${b['longitude']}]\n";
      }

      
      context += "\nAvailable Foods:\n";
      for (var f in foods) {
        context += "- ${f['name']}, Price: Rs. ${f['price']}\n";
      }
      
      return context;
    } catch (e) { return "No data available."; }
  }

  static Future<List<dynamic>> getFoods() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/foods"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<List<dynamic>> getMarketItems() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/market-items"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<List<dynamic>> getRides() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/rides"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  // =========================
  // ❤️ FAVORITES
  // =========================
  static Future<Map<String, dynamic>> getFavorites() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/favorites"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : {"boardings": [], "foods": [], "market_items": []};
    } catch (e) {
      return {"boardings": [], "foods": [], "market_items": []};
    }
  }

  static Future<bool> addFavorite(String itemId, String itemType) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/buyer/favorites"),
        headers: await _jsonHeaders(),
        body: jsonEncode({"item_id": int.parse(itemId), "item_type": itemType}),
      );
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> removeFavorite(String itemId, String itemType) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/buyer/favorites"),
        headers: await _jsonHeaders(),
        body: jsonEncode({"item_id": int.parse(itemId), "item_type": itemType}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }


  // =========================
  // 💳 ORDERS & PAYMENTS
  // =========================
  static Future<bool> createOrder({
    required String sellerId,
    required String itemId,
    required String itemType,
    required String amount,
    required String paymentId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/buyer/orders"),
        headers: await _jsonHeaders(),
        body: jsonEncode({
          "seller_id": sellerId,
          "item_id": itemId,
          "item_type": itemType,
          "amount": amount,
          "payment_id": paymentId,
        }),
      );
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<Map?> createOrderWithResponse({
    required String sellerId,
    required String itemId,
    required String itemType,
    required String amount,
    required String paymentId,
    String status = "paid",
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/buyer/orders"),
        headers: await _jsonHeaders(),
        body: jsonEncode({
          "seller_id": sellerId,
          "item_id": itemId,
          "item_type": itemType,
          "amount": amount,
          "payment_id": paymentId,
          "status": status,
        }),
      );
      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['order'];
      }
      return null;
    } catch (e) { return null; }
  }

  static Future<bool> updateOrderStatus(int orderId, String status, {String? paymentId}) async {
    try {
      final body = {"status": status};
      if (paymentId != null) body["payment_id"] = paymentId;

      final response = await http.put(
        Uri.parse("$baseUrl/buyer/orders/$orderId/status"),
        headers: await _jsonHeaders(),
        body: jsonEncode(body),
      );
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  static void startPayHerePayment(BuildContext context, {
    required double amount,
    required String orderId,
    required String itemsDescription,
    required Function(String paymentId) onSuccess,
    required Function(String error) onError,
  }) async {
    Map paymentObject = {
      "sandbox": isSandbox,
      "merchant_id": merchantId,
      "notify_url": "http://sample.com/notify",
      "order_id": orderId,
      "items": itemsDescription,
      "amount": amount.toStringAsFixed(2),
      "currency": "LKR",
      "first_name": "Saman",
      "last_name": "Perera",
      "email": "samanp@gmail.com",
      "phone": "0771234567",
      "address": "No.1, Galle Road",
      "city": "Colombo",
      "country": "Sri Lanka",
      "delivery_address": "No. 1, Galle Road",
      "delivery_city": "Colombo",
      "delivery_country": "Sri Lanka",
      "custom_1": "",
      "custom_2": ""
    };

    PayHere.startPayment(
      paymentObject,
      (paymentId) {
        print("Payment Success. ID: $paymentId");
        onSuccess(paymentId);
      },
      (error) {
        print("Payment Failed. Error: $error");
        onError(error);
      },
      () {
        print("Payment Dismissed");
        onError("Payment Dismissed");
      }
    );
  }

  static Future<List<dynamic>> getSellerOrders() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/seller/orders"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getBuyerOrders() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/orders"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getSellerRideOrders() async {
    try {
      final orders = await getSellerOrders();
      // Filter for 'Ride' type orders if necessary, or just return all
      return orders.where((o) => o['item_type'] == 'Ride').toList();
    } catch (e) { return []; }
  }

  // =========================
  // 🔔 REMINDERS
  // =========================
  static Future<bool> addReminder(String title, String date, String time) async {
    try {
      final response = await http.post(Uri.parse("$baseUrl/buyer/reminders"), headers: await _jsonHeaders(), body: jsonEncode({"title": title, "date": date, "time": time}));
      return response.statusCode == 201;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getReminders() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/buyer/reminders"), headers: await authHeader());
      return response.statusCode == 200 ? jsonDecode(response.body) : [];
    } catch (e) { return []; }
  }

  static Future<void> deleteReminder(int id) async {
    try { await http.delete(Uri.parse("$baseUrl/buyer/reminders/$id"), headers: await authHeader()); } catch (e) {}
  }

  // =========================
  // 🔒 HELPERS
  // =========================
  static Future<Map<String, String>> _jsonHeaders() async {
    var headers = await authHeader();
    headers['Content-Type'] = 'application/json';
    return headers;
  }
}