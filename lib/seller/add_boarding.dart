import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../common/flutter_map_picker.dart';
import 'package:latlong2/latlong.dart';

class AddBoardingPage extends StatefulWidget {
  final Map? boarding;

  const AddBoardingPage({super.key, this.boarding});

  @override
  State<AddBoardingPage> createState() => _AddBoardingPageState();
}

class _AddBoardingPageState extends State<AddBoardingPage> {
  final titleCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final capacityCtrl = TextEditingController();
  final filledCtrl = TextEditingController();

  File? _image;
  final picker = ImagePicker();

  String? selectedLocationId;
  List locations = [];
  bool loading = false;
  bool fetchingLocations = true;
  double? latitude;
  double? longitude;
  bool isShared = false;

  @override
  void initState() {
    super.initState();
    loadLocations();
    if (widget.boarding != null) {
      titleCtrl.text = widget.boarding!['title'] ?? '';
      priceCtrl.text = widget.boarding!['price']?.toString() ?? '';
      descCtrl.text = widget.boarding!['description'] ?? '';
      selectedLocationId = widget.boarding!['location_id']?.toString();
      latitude = double.tryParse(widget.boarding!['latitude']?.toString() ?? '');
      longitude = double.tryParse(widget.boarding!['longitude']?.toString() ?? '');
      isShared = widget.boarding!['is_shared'] == 1 || widget.boarding!['is_shared'] == true;
      capacityCtrl.text = widget.boarding!['capacity']?.toString() ?? '';
      filledCtrl.text = widget.boarding!['filled']?.toString() ?? '';
    }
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

  Future<void> submit() async {
    if (titleCtrl.text.isEmpty || selectedLocationId == null || priceCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all required fields")));
      return;
    }

    setState(() => loading = true);

    final error = await ApiService.saveBoarding(
      titleCtrl.text.trim(),
      selectedLocationId!,
      priceCtrl.text.trim(),
      descCtrl.text.trim(),
      _image,
      id: widget.boarding?['id'].toString(),
      lat: latitude,
      lng: longitude,
      isShared: isShared,
      capacity: isShared ? int.tryParse(capacityCtrl.text.trim()) : null,
      filled: isShared ? int.tryParse(filledCtrl.text.trim()) : null,
    );


    setState(() => loading = false);
    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.boarding == null ? "Boarding Post Successful" : "Boarding Updated Successfully")));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $error")));
    }

  }

  @override
  void dispose() {
    titleCtrl.dispose();
    priceCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(widget.boarding == null ? "Post New Boarding" : "Edit Boarding", style: const TextStyle(fontWeight: FontWeight.bold)),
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
                  const Text("Boarding Photos", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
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
                          : (widget.boarding != null && widget.boarding!['image'] != null)
                            ? DecorationImage(image: NetworkImage(ApiService.getImageUrl(widget.boarding!['image'])), fit: BoxFit.cover)
                            : null,
                      ),
                      child: (_image == null && (widget.boarding == null || widget.boarding!['image'] == null))
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 40, color: Colors.green.shade300),
                              const SizedBox(height: 8),
                              const Text("Tap to upload boarding image", style: TextStyle(color: Colors.grey)),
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
                  const Text("Boarding Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 20),

                  // TITLE
                  TextField(
                    controller: titleCtrl,
                    decoration: _inputDecoration("Post Title", Icons.title),
                  ),
                  const SizedBox(height: 15),

                  // LOCATION DROPDOWN
                  DropdownButtonFormField<String>(
                    value: selectedLocationId,
                    hint: const Text("Select Operating Location"),
                    items: locations.map((loc) => DropdownMenuItem(value: loc['id'].toString(), child: Text(loc['name']))).toList(),
                    onChanged: (val) => setState(() => selectedLocationId = val),
                  decoration: _inputDecoration("Location", Icons.location_on),
                  ),
                  const SizedBox(height: 15),

                  // MAP PICKER BUTTON
                  InkWell(
                    onTap: () async {
                      final LatLng? result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => FlutterMapPicker(
                          initialLocation: latitude != null && longitude != null ? LatLng(latitude!, longitude!) : null,
                        )),
                      );
                      if (result != null) {
                        setState(() {
                          latitude = result.latitude;
                          longitude = result.longitude;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: latitude != null ? Colors.green : Colors.grey.shade200, width: latitude != null ? 2 : 1),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.map_outlined, color: latitude != null ? Colors.green : Colors.grey),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              latitude != null ? "Location Picked (${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)})" : "Pick Location on Map",
                              style: TextStyle(color: latitude != null ? Colors.green : Colors.grey.shade600, fontWeight: latitude != null ? FontWeight.bold : FontWeight.normal),
                            ),
                          ),
                          if (latitude != null) const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // PRICE
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration("Monthly Price (Rs.)", Icons.attach_money),
                  ),
                  const SizedBox(height: 15),

                  // SHARED BOARDING
                  SwitchListTile(
                    title: const Text("Shared Boarding", style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text("Enable if this boarding is shared by multiple people"),
                    value: isShared,
                    onChanged: (val) {
                      setState(() {
                        isShared = val;
                      });
                    },
                    activeColor: Colors.green,
                  ),
                  const SizedBox(height: 10),

                  if (isShared) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: capacityCtrl,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration("Total Capacity", Icons.people),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: TextField(
                            controller: filledCtrl,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration("Filled Slots", Icons.person),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                  ],

                  // DESCRIPTION

                  TextField(
                    controller: descCtrl,
                    maxLines: 5,
                    decoration: _inputDecoration("Detailed Description", Icons.description_outlined),
                  ),
                  const SizedBox(height: 35),

                  // SUBMIT BUTTON
                  loading
                      ? const Center(child: CircularProgressIndicator(color: Colors.green))
                      : SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              elevation: 2,
                            ),
                            child: Text(
                              widget.boarding == null ? "PUBLISH POST" : "SAVE CHANGES",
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
