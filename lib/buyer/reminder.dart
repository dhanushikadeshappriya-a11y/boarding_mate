import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class ReminderPage extends StatefulWidget {
  const ReminderPage({super.key});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();
  TimeOfDay selectedTime = const TimeOfDay(hour: 7, minute: 0);

  final TextEditingController noteCtrl = TextEditingController();

  List reminders = [];
  bool loading = true;

  String formatDate(DateTime d) {
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  Future<void> loadReminders() async {
    setState(() => loading = true);
    final data = await ApiService.getReminders();
    setState(() {
      reminders = data;
      loading = false;
    });
  }

  Future<void> addReminder() async {
    if (noteCtrl.text.trim().isEmpty) return;

    final date = formatDate(selectedDay);
    final time = selectedTime.format(context);

    final success = await ApiService.addReminder(
      noteCtrl.text.trim(),
      date,
      time,
    );

    if (success) {
      // ✅ SCHEDULE LOCAL NOTIFICATION
      DateTime scheduledDateTime = DateTime(
        selectedDay.year,
        selectedDay.month,
        selectedDay.day,
        selectedTime.hour,
        selectedTime.minute,
      );

      // Only schedule if it's in the future
      if (scheduledDateTime.isAfter(DateTime.now())) {
        await NotificationService().scheduleNotification(
          DateTime.now().millisecond, // Unique ID
          "Reminder: ${noteCtrl.text.trim()}",
          "It's time for your scheduled reminder!",
          scheduledDateTime,
        );
      }

      noteCtrl.clear();
      Navigator.pop(context); // Close bottom sheet
      loadReminders();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Failed to add reminder")),
      );
    }
  }

  Future<void> deleteReminder(int id) async {
    await ApiService.deleteReminder(id);
    loadReminders();
  }

  @override
  void initState() {
    super.initState();
    loadReminders();
  }

  @override
  void dispose() {
    noteCtrl.dispose();
    super.dispose();
  }

  void _showAddReminderSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) => Container(
          padding: const EdgeInsets.all(25),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("New Reminder", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
              const SizedBox(height: 25),
              
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText: "Reminder Title",
                  prefixIcon: const Icon(Icons.edit_calendar_outlined, color: Colors.green),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 15),

              InkWell(
                onTap: () async {
                  final picked = await showTimePicker(context: context, initialTime: selectedTime);
                  if (picked != null) {
                    setBottomSheetState(() => selectedTime = picked);
                    setState(() => selectedTime = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(15)),
                  child: Row(
                    children: [
                      const Icon(Icons.alarm, color: Colors.green),
                      const SizedBox(width: 15),
                      Text("Selected Time: ${selectedTime.format(context)}", style: const TextStyle(fontSize: 16)),
                      const Spacer(),
                      const Icon(Icons.keyboard_arrow_right, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: addReminder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 0,
                  ),
                  child: const Text("SAVE REMINDER", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(title: const Text("Student Reminders", style: TextStyle(fontWeight: FontWeight.bold)), elevation: 0),
      body: SingleChildScrollView(
        child: Column(
          children: [
           // 📅 PREMIUM CALENDAR
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
            ),
            child: TableCalendar(
              focusedDay: focusedDay,
              firstDay: DateTime(2020),
              lastDay: DateTime(2030),
              calendarFormat: CalendarFormat.month,
              selectedDayPredicate: (day) => isSameDay(day, selectedDay),
              onDaySelected: (selected, focused) {
                setState(() {
                  selectedDay = selected;
                  focusedDay = focused;
                });
              },
              calendarStyle: CalendarStyle(
                selectedDecoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                todayDecoration: BoxDecoration(color: Colors.green.withOpacity(0.3), shape: BoxShape.circle),
                todayTextStyle: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
              ),
              headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true, titleTextStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 25, vertical: 10),
            child: Row(
              children: [
                Text("Schedule List", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
              ],
            ),
          ),

          // 📋 ALL REMINDERS
          loading
              ? const Center(child: CircularProgressIndicator(color: Colors.green))
              : reminders.isEmpty
                  ? const Center(child: Padding(
                      padding: EdgeInsets.only(top: 50, bottom: 50),
                      child: Text("No reminders recorded yet.", style: TextStyle(color: Colors.blueGrey)),
                    ))
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: reminders.length,
                      itemBuilder: (context, index) {
                        final r = reminders[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
                              child: const Icon(Icons.alarm, color: Colors.green, size: 24),
                            ),
                            title: Text(r['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            subtitle: Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text("${r['date']} • ${r['time']}", style: const TextStyle(fontSize: 13, color: Colors.grey)),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                              onPressed: () => deleteReminder(r['id']),
                            ),
                          ),
                        );
                      },
                    ),
          const SizedBox(height: 100), // Padding for FAB
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddReminderSheet,
        backgroundColor: Colors.green,
        icon: const Icon(Icons.add_task),
        label: const Text("New Reminder", style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
