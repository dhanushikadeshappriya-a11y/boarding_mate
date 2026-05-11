import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();

  String? selectedLocationId;
  List locations = [];
  bool loading = false;
  bool fetching = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final profile = await ApiService.getProfile();
    final locs = await ApiService.getLocations();

    if (profile != null) {
      nameCtrl.text = profile['name'] ?? '';
      phoneCtrl.text = profile['phone'] ?? '';
      addressCtrl.text = profile['address'] ?? '';
      selectedLocationId = profile['location_id']?.toString();
    }

    setState(() {
      locations = locs;
      fetching = false;
    });
  }

  Future<void> update() async {
    if (nameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Name is required")));
      return;
    }

    setState(() => loading = true);
    final ok = await ApiService.updateProfile(
      name: nameCtrl.text.trim(),
      phone: phoneCtrl.text.trim(),
      address: addressCtrl.text.trim(),
      locationId: selectedLocationId,
    );

    setState(() => loading = false);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile updated successfully")));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Update failed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profile")),
      body: fetching
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(25),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.green,
                    child: Icon(Icons.person, size: 50, color: Colors.white),
                  ),
                  const SizedBox(height: 30),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.person), labelText: "Full Name", border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(prefixIcon: Icon(Icons.phone), labelText: "Phone Number", border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  TextField(controller: addressCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.location_on), labelText: "Address", border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: selectedLocationId,
                    hint: const Text("Select Location"),
                    items: locations.map((loc) => DropdownMenuItem(value: loc['id'].toString(), child: Text(loc['name']))).toList(),
                    onChanged: (v) => setState(() => selectedLocationId = v),
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.map), labelText: "Location", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 40),
                  loading
                      ? const CircularProgressIndicator()
                      : SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: update,
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                            child: const Text("SAVE CHANGES", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                        ),
                ],
              ),
            ),
    );
  }
}
