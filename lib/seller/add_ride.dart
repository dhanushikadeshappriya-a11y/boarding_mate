import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../services/api_service.dart';

class AddRidePage extends StatefulWidget {
  final Map? ride; // for edit support
  const AddRidePage({super.key, this.ride});

  @override
  State<AddRidePage> createState() => _AddRidePageState();
}

class _AddRidePageState extends State<AddRidePage> {
  final nameCtrl = TextEditingController();
  final vehicleNumCtrl = TextEditingController();
  final rateCtrl = TextEditingController();

  double? lat;
  double? lng;
  bool gettingLocation = false;

  String selectedVehicleType = "Bike";
  final List<String> vehicleTypes = ["Bike", "Tuk-Tuk", "Car"];
  
  String? selectedLocationId;
  List locations = [];
  File? _image;
  final picker = ImagePicker();
  bool loading = false;
  bool fetchingLocations = true;

  @override
  void initState() {
    super.initState();
    loadLocations();
    if (widget.ride != null) {
      nameCtrl.text = widget.ride!['name'] ?? '';
      selectedVehicleType = widget.ride!['vehicle_type'] ?? "Bike";
      vehicleNumCtrl.text = widget.ride!['vehicle_number'] ?? '';
      rateCtrl.text = widget.ride!['rate_per_km']?.toString() ?? '';
      selectedLocationId = widget.ride!['location_id']?.toString();
      lat = double.tryParse(widget.ride!['latitude']?.toString() ?? '0.0');
      lng = double.tryParse(widget.ride!['longitude']?.toString() ?? '0.0');
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => gettingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition();
        setState(() {
          lat = position.latitude;
          lng = position.longitude;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location captured successfully!")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not get location. Check GPS.")));
    }
    setState(() => gettingLocation = false);
  }

  Future<void> loadLocations() async {
    final data = await ApiService.getLocations();
    setState(() {
      locations = data;
      fetchingLocations = false;
    });
  }

  Future pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile != null) {
      setState(() => _image = File(pickedFile.path));
    }
  }

  Future save() async {
    if (nameCtrl.text.isEmpty || vehicleNumCtrl.text.isEmpty || selectedLocationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all required fields")));
      return;
    }

    setState(() => loading = true);

    bool ok = await ApiService.saveRide(
      nameCtrl.text.trim(),
      selectedVehicleType,
      vehicleNumCtrl.text.trim(),
      selectedLocationId!,
      _image,
      id: widget.ride?['id'].toString(),
      rate: rateCtrl.text.trim(),
      lat: lat,
      lng: lng,
    );

    setState(() => loading = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ride registered successfully")));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to register ride. Try again.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(widget.ride == null ? "Register a Ride" : "Edit Ride Service", style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: fetchingLocations
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Vehicle / Driver Photo", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 15),

                  // MODERN IMAGE PICKER AREA
                  GestureDetector(
                    onTap: pickImage,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200, width: 2),
                        image: (_image != null) 
                          ? DecorationImage(image: FileImage(_image!), fit: BoxFit.cover)
                          : (widget.ride != null && widget.ride!['image'] != null)
                            ? DecorationImage(image: NetworkImage(ApiService.getImageUrl(widget.ride!['image'])), fit: BoxFit.cover)
                            : null,
                      ),
                      child: (_image == null && (widget.ride == null || widget.ride!['image'] == null))
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.directions_car_filled_outlined, size: 40, color: Colors.green.shade300),
                              const SizedBox(height: 8),
                              const Text("Tap to upload vehicle or driver photo", style: TextStyle(color: Colors.grey)),
                            ],
                          )
                        : Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              margin: const EdgeInsets.all(12),
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                              child: const Icon(Icons.edit, color: Colors.white, size: 20),
                            ),
                          ),
                    ),
                  ),

                  const SizedBox(height: 30),
                  const Text("Ride Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 20),

                  // DRIVER NAME
                  TextField(
                    controller: nameCtrl,
                    decoration: _inputDecoration("Driver Full Name", Icons.person_outline),
                  ),
                  const SizedBox(height: 15),

                  // VEHICLE TYPE DROPDOWN
                  DropdownButtonFormField<String>(
                    value: selectedVehicleType,
                    items: vehicleTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setState(() => selectedVehicleType = v!),
                    decoration: _inputDecoration("Vehicle Type", Icons.car_rental_outlined),
                  ),
                  const SizedBox(height: 15),
                  
                  // VEHICLE NUMBER
                  TextField(
                    controller: vehicleNumCtrl,
                    decoration: _inputDecoration("Vehicle Registration Number", Icons.numbers_outlined),
                  ),
                  const SizedBox(height: 15),

                  // LOCATION DROPDOWN
                  DropdownButtonFormField<String>(
                    value: selectedLocationId,
                    hint: const Text("Select Main Operating Location"),
                    items: locations.map((loc) => DropdownMenuItem(value: loc['id'].toString(), child: Text(loc['name']))).toList(),
                    onChanged: (val) => setState(() => selectedLocationId = val),
                    decoration: _inputDecoration("Location Base", Icons.location_on),
                  ),

                  const SizedBox(height: 15),

                  // RATE PER KM
                  TextField(
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration("Rate Per Kilometer (LKR)", Icons.money),
                  ),

                  const SizedBox(height: 25),
                  const Text("Service Status", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 10),
                  
                  // GPS BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: gettingLocation ? null : _getCurrentLocation,
                      icon: gettingLocation 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location),
                      label: Text(lat != null ? "LOCATION SET: ${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}" : "SET CURRENT LOCATION (START SHIFT)"),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: BorderSide(color: lat != null ? Colors.green : Colors.grey),
                        foregroundColor: lat != null ? Colors.green : Colors.black87,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 35),

                  // SUBMIT BUTTON
                  loading
                      ? const Center(child: CircularProgressIndicator(color: Colors.green))
                      : SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              elevation: 2,
                            ),
                            child: Text(
                              widget.ride == null ? "REGISTER RIDE" : "UPDATE SERVICE",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ),
                ],
              ),
            ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.green),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Colors.green, width: 2)),
    );
  }
}
