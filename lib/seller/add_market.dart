import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class AddMarketPage extends StatefulWidget {
  final Map? marketItem; // for edit support
  const AddMarketPage({super.key, this.marketItem});

  @override
  State<AddMarketPage> createState() => _AddMarketPageState();
}

class _AddMarketPageState extends State<AddMarketPage> {
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  
  String category = "Books";
  final List<String> categories = [
    "Books", 
    "Electronics", 
    "Furniture", 
    "Stationery", 
    "Lab Equipment"
  ];

  File? _image;
  final picker = ImagePicker();
  
  String? selectedLocationId;
  List locations = [];
  bool loading = false;
  bool fetchingLocations = true;

  @override
  void initState() {
    super.initState();
    loadLocations();
    if (widget.marketItem != null) {
      nameCtrl.text = widget.marketItem!['name'] ?? '';
      priceCtrl.text = widget.marketItem!['price'].toString();
      category = widget.marketItem!['category'] ?? "Books";
      selectedLocationId = widget.marketItem!['location_id']?.toString();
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

  Future save() async {
    if (nameCtrl.text.isEmpty || priceCtrl.text.isEmpty || selectedLocationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all required fields")));
      return;
    }

    setState(() => loading = true);

    bool ok = await ApiService.saveMarketItem(
      nameCtrl.text.trim(),
      priceCtrl.text.trim(),
      category,
      selectedLocationId!,
      _image,
      id: widget.marketItem?['id'].toString(),
    );

    setState(() => loading = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Item listed successfully")));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to list item. Try again.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(widget.marketItem == null ? "Sell Market Item" : "Edit Market Item", style: const TextStyle(fontWeight: FontWeight.bold)),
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
                  const Text("Item Photo", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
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
                          : (widget.marketItem != null && widget.marketItem!['image'] != null)
                            ? DecorationImage(image: NetworkImage(ApiService.getImageUrl(widget.marketItem!['image'])), fit: BoxFit.cover)
                            : null,
                      ),
                      child: (_image == null && (widget.marketItem == null || widget.marketItem!['image'] == null))
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_shopping_cart_outlined, size: 40, color: Colors.green.shade300),
                              const SizedBox(height: 8),
                              const Text("Tap to upload item image", style: TextStyle(color: Colors.grey)),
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
                  const Text("Item Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 20),

                  // NAME
                  TextField(
                    controller: nameCtrl,
                    decoration: _inputDecoration("Item Name / Model", Icons.shopping_bag_outlined),
                  ),
                  const SizedBox(height: 15),

                  // PRICE
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration("Asking Price (Rs.)", Icons.attach_money),
                  ),
                  const SizedBox(height: 15),

                  // CATEGORY DROPDOWN
                  DropdownButtonFormField<String>(
                    value: category,
                    items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setState(() => category = v!),
                    decoration: _inputDecoration("Category", Icons.category_outlined),
                  ),
                  const SizedBox(height: 15),

                  // LOCATION DROPDOWN
                  DropdownButtonFormField<String>(
                    value: selectedLocationId,
                    hint: const Text("Select Item Location"),
                    items: locations.map((loc) => DropdownMenuItem(value: loc['id'].toString(), child: Text(loc['name']))).toList(),
                    onChanged: (val) => setState(() => selectedLocationId = val),
                    decoration: _inputDecoration("Pickup Location", Icons.location_on),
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
                              widget.marketItem == null ? "LIST NEW ITEM" : "SAVE CHANGES",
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
