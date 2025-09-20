import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import 'base_scaffold.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final CollectionReference schedule =
  FirebaseFirestore.instance.collection('schedule');
  final CollectionReference vehicles =
  FirebaseFirestore.instance.collection('vehicles');

  // 默认显示 2025年9月
  DateTime _focusedDay = DateTime(2025, 9, 1);
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _events = {};
  bool _hasOverdueTasks = false; // 是否有超时任务

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSchedules();
  }

  // ----------------- Load Schedule -------------------
  void _loadSchedules() {
    schedule.snapshots().listen((snapshot) {
      Map<DateTime, List<Map<String, dynamic>>> newEvents = {};
      bool foundOverdue = false;

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['date'] == null) continue;

        final date = DateTime.parse(data['date']);
        final normalizedDate = DateTime(date.year, date.month, date.day);

        if (newEvents[normalizedDate] == null) {
          newEvents[normalizedDate] = [];
        }

        newEvents[normalizedDate]!.add({
          'id': doc.id,
          ...data,
        });

        // 检查超时任务
        if (data['type'] == 'work' &&
            data['status'] == 'Pending' &&
            data['assignedDate'] != null) {
          final assigned = DateTime.parse(data['assignedDate']);
          if (DateTime.now().difference(assigned).inHours > 48) {
            foundOverdue = true;
          }
        }
      }

      setState(() {
        _events = newEvents;
        _hasOverdueTasks = foundOverdue;
      });
    });
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    return _events[DateTime(day.year, day.month, day.day)] ?? [];
  }

// ----------------- Add/Edit Dialog -------------------
  Future<void> _showScheduleDialog({Map<String, dynamic>? event}) async {
    String? selectedType = event?['type'] ?? "appointment";
    TextEditingController titleController =
    TextEditingController(text: event?['title'] ?? "");
    TextEditingController timeController =
    TextEditingController(text: event?['time'] ?? "");
    TextEditingController taskController =
    TextEditingController(text: event?['task'] ?? "");
    String? selectedVehicle = event?['vehicleId'];
    DateTime? selectedDate = event?['date'] != null
        ? DateTime.tryParse(event!['date'])
        : null;

    final vehicleSnapshot = await vehicles.get();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(event == null ? "Add Schedule" : "Edit Schedule"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedType,
                  items: const [
                    DropdownMenuItem(
                        value: "appointment", child: Text("Appointment")),
                    DropdownMenuItem(
                        value: "work", child: Text("Work Assignment")),
                  ],
                  onChanged: (val) {
                    setDialogState(() {
                      selectedType = val;
                    });
                  },
                  decoration: const InputDecoration(labelText: "Type"),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: "Title"),
                ),
                const SizedBox(height: 12),

                ElevatedButton(
                  child: Text(
                    selectedDate == null
                        ? "Pick Date"
                        : "${selectedDate!.year}-${selectedDate!.month}-${selectedDate!.day}",
                  ),
                  onPressed: () async {
                    DateTime today = DateTime.now();
                    DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? today,
                      firstDate: today, // 不允许过去的日期
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        selectedDate = picked;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),

                if (selectedType == "appointment") ...[
                  TextField(
                    controller: timeController,
                    decoration:
                    const InputDecoration(labelText: "Time (e.g. 10:00)"),
                  ),
                  const SizedBox(height: 12),
                ],

                if (selectedType == "work") ...[
                  DropdownButtonFormField<String>(
                    value: selectedVehicle,
                    decoration: const InputDecoration(labelText: "Select Vehicle"),
                    items: vehicleSnapshot.docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return DropdownMenuItem<String>(
                        value: doc.id,
                        child: Text(
                            "${data['make']} ${data['model']} (${data['year']})"),
                      );
                    }).toList(),
                    onChanged: (val) => selectedVehicle = val,
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: taskController,
                    decoration: const InputDecoration(labelText: "Task"),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
          actions: [
            if (event != null)
              TextButton(
                child: const Text("Delete", style: TextStyle(color: Colors.red)),
                onPressed: () async {
                  await schedule.doc(event['id']).delete();
                  Navigator.pop(context);
                },
              ),
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: const Text("Save"),
              onPressed: () async {
                if (titleController.text.isEmpty || selectedDate == null) return;

                // 防止保存过去的日期
                if (selectedDate!.isBefore(
                    DateTime.now().subtract(const Duration(days: 1)))) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("不能添加过去的日期")),
                  );
                  return;
                }

                Map<String, dynamic> newData = {
                  "title": titleController.text,
                  "type": selectedType,
                  "date": selectedDate!.toIso8601String(),
                  "createdAt": FieldValue.serverTimestamp(),
                };

                if (selectedType == "appointment") {
                  newData["time"] = timeController.text;
                } else if (selectedType == "work") {
                  newData["vehicleId"] = selectedVehicle;
                  newData["task"] = taskController.text;
                  newData["status"] = event?['status'] ?? "Pending";
                  newData["assignedDate"] = selectedDate!.toIso8601String();
                }

                if (event == null) {
                  await schedule.add(newData);
                } else {
                  await schedule.doc(event['id']).update(newData);
                }
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }


  // ----------------- Work Complete -------------------
  Future<void> _completeAssignment(
      String assignmentId, String vehicleId, String task, DateTime assignedDate) async {
    await schedule.doc(assignmentId).update({'status': 'Complete'});

    await vehicles.doc(vehicleId).collection('serviceHistory').add({
      'task': task,
      'date': assignedDate.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text("Work marked as complete and added to history")),
    );
  }

  // ----------------- UI -------------------
  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: "Schedule",
      currentIndex: 4,
      body: Column(
        children: [
          if (_hasOverdueTasks)
            Container(
              color: Colors.redAccent,
              padding: const EdgeInsets.all(8),
              child: Row(
                children: const [
                  Icon(Icons.warning, color: Colors.white),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Warning: Some work assignments are overdue by more than 48 hours!",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
            tabs: const [
              Tab(text: "Appointments"),
              Tab(text: "Work Assignments"),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // --- Appointments tab ---
                Column(
                  children: [
                    TableCalendar(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2100, 12, 31),
                      focusedDay: _focusedDay,
                      calendarFormat: CalendarFormat.month, // 固定月视图
                      availableCalendarFormats: const {
                        CalendarFormat.month: 'Month', // 只显示月视图
                      },
                      headerStyle: const HeaderStyle(
                        titleCentered: true, // 标题居中
                        formatButtonVisible: false, // 隐藏切换按钮，但保留箭头
                      ),
                      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                      onDaySelected: (selectedDay, focusedDay) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                        });
                      },
                      eventLoader: _getEventsForDay,
                      calendarBuilders: CalendarBuilders(
                        markerBuilder: (context, day, events) {
                          if (events.isEmpty) return null;

                          List<Widget> markers = [];

                          for (var e in events) {
                            final data = e as Map<String, dynamic>;
                            Color dotColor = Colors.blue; // appointment 默认蓝色

                            if (data['type'] == 'work') {
                              dotColor = Colors.green; // work 默认绿色
                              if (data['status'] == 'Pending' && data['assignedDate'] != null) {
                                final assigned = DateTime.parse(data['assignedDate']);
                                if (DateTime.now().difference(assigned).inHours > 48) {
                                  dotColor = Colors.red; // 超时 -> 红色
                                }
                              }
                            }

                            markers.add(Container(
                              margin: const EdgeInsets.symmetric(horizontal: 0.5),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ));
                          }

                          return Positioned(
                            bottom: 1,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: markers,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView(
                        children: _getEventsForDay(_selectedDay ?? _focusedDay)
                            .where((event) => event['type'] == 'appointment')
                            .map((event) => ListTile(
                          title: Text(event['title'] ?? ''),
                          subtitle: Text(
                            "${event['date'].toString().split('T')[0]} ${event['time'] ?? ''}",
                          ),
                          onTap: () => _showScheduleDialog(event: event),
                        ))
                            .toList(),
                      ),
                    ),
                  ],
                ),

                // --- Work Assignments tab ---
                StreamBuilder<QuerySnapshot>(
                  stream: schedule.where('type', isEqualTo: 'work').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data!.docs;
                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data =
                        docs[index].data() as Map<String, dynamic>;
                        return ListTile(
                          title: Text(data['task'] ?? ''),
                          subtitle: Text(
                              "Status: ${data['status']} • Date: ${data['assignedDate']?.toString().split('T')[0] ?? ''}"),
                          trailing: data['status'] == 'Pending'
                              ? ElevatedButton(
                            onPressed: () => _completeAssignment(
                              docs[index].id,
                              data['vehicleId'],
                              data['task'],
                              DateTime.parse(data['assignedDate']),
                            ),
                            child: const Text("Complete"),
                          )
                              : const Icon(Icons.check, color: Colors.green),
                          onTap: () => _showScheduleDialog(event: {
                            'id': docs[index].id,
                            ...data,
                          }),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showScheduleDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
