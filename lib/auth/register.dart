import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();

  String role = "buyer";
  String? selectedLocationId;
  List locations = [];
  bool loading = false;
  bool fetchingLocations = true;

  @override
  void initState() {
    super.initState();
    loadLocations();
  }

  Future<void> loadLocations() async {
    try {
      print("Fetching locations from: ${ApiService.baseUrl}/locations");
      final data = await ApiService.getLocations();
      print("Locations received: ${data.length}");
      if (mounted) {
        setState(() {
          locations = data;
          fetchingLocations = false;
        });
      }
    } catch (e) {
      print("Error loading locations: $e");
      if (mounted) {
        setState(() => fetchingLocations = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to load locations: $e")));
      }
    }
  }

  Future<void> register() async {
    if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Name, Email & Password are required")));
      return;
    }

    if (role == "seller" && (phoneCtrl.text.isEmpty || selectedLocationId == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Phone and Location are required for Sellers")));
      return;
    }

    setState(() => loading = true);

    final ok = await ApiService.register(
      name: nameCtrl.text.trim(),
      email: emailCtrl.text.trim(),
      password: passCtrl.text.trim(),
      role: role,
      phone: phoneCtrl.text.trim(),
      address: addressCtrl.text.trim(),
      locationId: selectedLocationId,
    );

    if (!mounted) return;
    setState(() => loading = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Register success! Please login.")));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Register failed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.green.shade700, Colors.green.shade400],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Column(
            children: [
              const SizedBox(height: 80),
              const Icon(Icons.apartment, size: 80, color: Colors.white),
              const SizedBox(height: 10),
              const Text(
                "Join Boarding Mate",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 40),

              // REGISTER CARD
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
                  ],
                ),
                child: Column(
                  children: [
                    TextField(controller: nameCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.person), labelText: "Name")),
                    const SizedBox(height: 15),
                    TextField(controller: emailCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.email), labelText: "Email")),
                    const SizedBox(height: 15),
                    TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(prefixIcon: Icon(Icons.lock), labelText: "Password")),
                    const SizedBox(height: 15),
                    
                    // ROLE DROPDOWN
                    DropdownButtonFormField<String>(
                      value: role,
                      items: const [
                        DropdownMenuItem(value: "buyer", child: Text("Buyer")),
                        DropdownMenuItem(value: "seller", child: Text("Seller")),
                      ],
                      onChanged: (v) => setState(() => role = v!),
                      decoration: const InputDecoration(prefixIcon: Icon(Icons.badge), labelText: "User Role"),
                    ),
                    const SizedBox(height: 15),

                    // SELLER SPECIFIC FIELDS
                    if (role == "seller") ...[
                      TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(prefixIcon: Icon(Icons.phone), labelText: "Phone Number")),
                      const SizedBox(height: 15),
                      fetchingLocations 
                        ? const CircularProgressIndicator()
                        : DropdownButtonFormField<String>(
                            value: selectedLocationId,
                            hint: const Text("Select Your Location"),
                            items: locations.map((loc) => DropdownMenuItem(value: loc['id'].toString(), child: Text(loc['name']))).toList(),
                            onChanged: (v) => setState(() => selectedLocationId = v),
                            decoration: const InputDecoration(prefixIcon: Icon(Icons.location_on), labelText: "Store Location"),
                          ),
                      const SizedBox(height: 15),
                    ],

                    TextField(controller: addressCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.home), labelText: "Address (optional)")),
                    const SizedBox(height: 30),

                    loading
                        ? const CircularProgressIndicator(color: Colors.green)
                        : SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: register,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade600,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                              child: const Text("REGISTER", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                            ),
                          ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Have an account? "),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                          child: const Text(
                            "Login Now",
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }
}
