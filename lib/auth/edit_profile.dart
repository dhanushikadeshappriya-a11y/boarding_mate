import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> user;

  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController nameCtrl;
  late TextEditingController emailCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController addressCtrl;

  bool loading = false;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.user['name']);
    emailCtrl = TextEditingController(text: widget.user['email']);
    phoneCtrl = TextEditingController(text: widget.user['phone'] ?? '');
    addressCtrl = TextEditingController(text: widget.user['address'] ?? '');
  }

  Future<void> save() async {
    setState(() => loading = true);

    // final success = await ApiService.updateProfile(
    //   nameCtrl.text.trim(),
    //   phoneCtrl.text.trim(),
    //   addressCtrl.text.trim(),
    // );

    setState(() => loading = false);

    // if (success) {
    //   Navigator.pop(context, true); // ✅ return success
    // } else {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text("Update failed")),
    //   );
    // }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profile")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Name"),
            ),

            // 🔒 EMAIL (READ ONLY)
            TextField(
              controller: emailCtrl,
              enabled: false,
              decoration: const InputDecoration(labelText: "Email"),
            ),

            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: "Phone"),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: addressCtrl,
              decoration: const InputDecoration(labelText: "Address"),
            ),

            const SizedBox(height: 25),

            loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: save,
                    child: const Text("Save Changes"),
                  ),
          ],
        ),
      ),
    );
  }
}
