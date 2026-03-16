import 'package:flutter/material.dart';
import 'models/room.dart';
import 'models/subject.dart';
import 'models/teacher.dart';
import 'models/course.dart';
import 'models/user.dart';
import 'models/section.dart';
import 'models/scheduled_class.dart';
import 'services/scheduler_service.dart';

void main() {
  runApp(const RoomSyncApp());
}

class RoomSyncApp extends StatelessWidget {
  const RoomSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoomSync',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey, brightness: Brightness.light),
        useMaterial3: true,
      ),
      home: const DashboardScreen(
        currentUser: User(
          id: 'U1',
          name: 'BSIT Chair',
          email: 'chair@bsit.edu',
          role: UserRole.courseAdmin,
          courseId: 'C1',
        ),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  final User currentUser;
  const DashboardScreen({super.key, required this.currentUser});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final SchedulerService _schedulerService = SchedulerService();
  int _selectedDay = 1;
  String _activeModule = 'Dashboard';

  // Manual Assignment State
  String _manualTeacherName = '';
  String _manualSubjectName = '';
  String _manualRoomName = '';
  String _manualSectionName = ''; // Changed to text input
  int _manualDay = 1;
  String _manualStartTime = "7:30am";
  String _manualEndTime = "9:30am";

  // Setting State
  bool _darkMode = false;
  bool _notificationsEnabled = true;
  String _institutionName = "AMC College";

  final List<String> _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

  String getDayName(int day) {
    if (day >= 1 && day <= 6) return _dayNames[day - 1];
    return 'Unknown';
  }

  Map<String, int> parseTime(String timeStr) {
    timeStr = timeStr.trim().toUpperCase();
    final regExp = RegExp(r'^(\d{1,2})(?::(\d{2}))?\s*([AP]M)?$');
    final match = regExp.firstMatch(timeStr);

    if (match != null) {
      int hour = int.parse(match.group(1)!);
      int minute = match.group(2) != null ? int.parse(match.group(2)!) : 0;
      String? amPm = match.group(3);

      if (amPm == 'PM' && hour < 12) hour += 12;
      if (amPm == 'AM' && hour == 12) hour = 0;
      
      if (amPm == null && hour > 0 && hour < 7) hour += 12;

      return {'hour': hour, 'minute': minute};
    }
    return {'hour': 8, 'minute': 0};
  }

  String formatTime(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    int h = hour % 12;
    if (h == 0) h = 12;
    final m = minute.toString().padLeft(2, '0');
    return "$h:$m $period";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('RoomSync - $_activeModule'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary),
              accountName: Text(widget.currentUser.name),
              accountEmail: Text(widget.currentUser.email),
              currentAccountPicture: const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.person, size: 40)),
            ),
            _buildDrawerItem(Icons.dashboard, 'Dashboard'),
            _buildDrawerItem(Icons.book, 'Manage Subjects'),
            _buildDrawerItem(Icons.assignment_ind, 'Teacher Assignments'),
            _buildDrawerItem(Icons.meeting_room, 'Manage Rooms'),
            _buildDrawerItem(Icons.groups, 'Manage Sections'),
            _buildDrawerItem(Icons.add_task, 'Schedule Management'),
            _buildDrawerItem(Icons.event_available, 'Room Availability'),
            _buildDrawerItem(Icons.assessment, 'Reports'),
            const Divider(),
            _buildDrawerItem(Icons.settings, 'Settings'),
          ],
        ),
      ),
      body: _buildActiveModule(),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title) {
    bool isSelected = _activeModule == title;
    return ListTile(
      leading: Icon(icon, color: isSelected ? Theme.of(context).colorScheme.primary : null),
      title: Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : null)),
      selected: isSelected,
      onTap: () {
        setState(() => _activeModule = title);
        Navigator.pop(context);
      },
    );
  }

  Widget _buildActiveModule() {
    switch (_activeModule) {
      case 'Manage Subjects': return _buildManageSubjects();
      case 'Teacher Assignments': return _buildManualAssignment();
      case 'Manage Rooms': return _buildManageRooms();
      case 'Manage Sections': return _buildManageSections();
      case 'Schedule Management': return _buildScheduleManagement();
      case 'Room Availability': return _buildRoomAvailability();
      case 'Reports': return _buildReports();
      case 'Settings': return _buildSettings();
      case 'Dashboard':
      default: return _buildDashboard();
    }
  }

  // --- MODULE: DASHBOARD ---
  Widget _buildDashboard() {
    final scheduledRoomNames = _schedulerService.schedule.map((sc) => sc.room.name).toSet().toList();
    final scheduledTeacherNames = _schedulerService.schedule.map((sc) => sc.teacher.name).toSet().toList();
    final scheduledSubjectNames = _schedulerService.schedule.map((sc) => sc.subject.name).toSet().toList();
    final scheduledSections = _schedulerService.schedule.map((sc) => sc.section.name).toSet().toList();
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _statCard('Subjects', scheduledSubjectNames.length.toString(), Colors.blue, Icons.book),
              _statCard('Rooms', scheduledRoomNames.length.toString(), Colors.green, Icons.meeting_room),
              _statCard('Sections', scheduledSections.length.toString(), Colors.orange, Icons.groups),
            ],
          ),
          const SizedBox(height: 24),
          const Text('Live Room Status', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          scheduledRoomNames.isEmpty 
            ? const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No rooms assigned yet.')))
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: scheduledRoomNames.length,
                itemBuilder: (context, i) {
                  final roomName = scheduledRoomNames[i];
                  bool isOccupied = _schedulerService.schedule.any((sc) => sc.room.name == roomName && sc.day == DateTime.now().weekday);
                  return Card(
                    child: ListTile(
                      leading: Icon(Icons.meeting_room, color: isOccupied ? Colors.red : Colors.green),
                      title: Text(roomName),
                      subtitle: const Text('Status: Manual Entry Room'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOccupied ? Colors.red[50] : Colors.green[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isOccupied ? 'Occupied' : 'Available',
                          style: TextStyle(color: isOccupied ? Colors.red : Colors.green, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }

  // --- MODULE: MANAGE SUBJECTS ---
  Widget _buildManageSubjects() {
    final scheduledSubjects = _schedulerService.schedule.map((sc) => sc.subject.name).toSet().toList();
    
    if (scheduledSubjects.isEmpty) {
      return const Center(child: Text('No subjects have been scheduled yet. Go to Teacher Assignments.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: scheduledSubjects.length,
      itemBuilder: (context, i) {
        final subName = scheduledSubjects[i];
        final subSchedules = _schedulerService.schedule.where((sc) => sc.subject.name == subName).toList();
        
        return Card(
          child: ExpansionTile(
            leading: const Icon(Icons.book, color: Colors.blue),
            title: Text(subName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Total Scheduled Slots: ${subSchedules.length}'),
            children: subSchedules.map((sc) => ListTile(
              dense: true,
              title: Text('Instructor: ${sc.teacher.name} | Sec: ${sc.section.name}'),
              subtitle: Text('Room: ${sc.room.name} | ${getDayName(sc.day)}: ${formatTime(sc.timeSlot.startHour, sc.timeSlot.startMinute)} - ${formatTime(sc.timeSlot.endHour, sc.timeSlot.endMinute)}'),
            )).toList(),
          ),
        );
      },
    );
  }

  // --- MODULE: MANUAL ASSIGNMENT ---
  Widget _buildManualAssignment() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text('Manually Assign Teacher & Schedule', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(labelText: 'Teacher Name', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _manualTeacherName = v),
          ),
          const SizedBox(height: 12),
          TextFormField(
            decoration: const InputDecoration(labelText: 'Subject Name', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _manualSubjectName = v),
          ),
          const SizedBox(height: 12),
          TextFormField(
            decoration: const InputDecoration(labelText: 'Room Name', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _manualRoomName = v),
          ),
          const SizedBox(height: 12),
          TextFormField(
            decoration: const InputDecoration(labelText: 'Section Name (e.g. BSIT-1A)', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _manualSectionName = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Select Day', border: OutlineInputBorder()),
            value: _manualDay,
            items: List.generate(_dayNames.length, (index) {
              return DropdownMenuItem(value: index + 1, child: Text(_dayNames[index]));
            }),
            onChanged: (v) => setState(() => _manualDay = v!),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(labelText: 'Start Time (e.g. 7:30am)', border: OutlineInputBorder()),
                  initialValue: _manualStartTime,
                  onChanged: (v) => setState(() => _manualStartTime = v),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(labelText: 'End Time (e.g. 9:30am)', border: OutlineInputBorder()),
                  initialValue: _manualEndTime,
                  onChanged: (v) => setState(() => _manualEndTime = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            onPressed: () {
              if (_manualTeacherName.isNotEmpty && _manualSubjectName.isNotEmpty && _manualRoomName.isNotEmpty && _manualSectionName.isNotEmpty) {
                final start = parseTime(_manualStartTime);
                final end = parseTime(_manualEndTime);

                final manualTeacher = Teacher(
                  id: 'M_T_${DateTime.now().millisecondsSinceEpoch}',
                  name: _manualTeacherName,
                  expertiseSubjectIds: const [],
                  courseId: 'C1',
                  availableDays: const [1,2,3,4,5,6],
                  availableTimeSlots: [TimeSlot(startHour: start['hour']!, startMinute: start['minute']!, endHour: end['hour']!, endMinute: end['minute']!)],
                );
                
                final manualSubject = Subject(
                  id: 'M_S_${DateTime.now().millisecondsSinceEpoch}',
                  name: _manualSubjectName,
                  units: 3,
                  requirements: const [],
                  courseId: 'C1',
                );

                final manualRoom = Room(
                  id: 'M_R_${DateTime.now().millisecondsSinceEpoch}',
                  name: _manualRoomName,
                  capacity: 40,
                  equipment: const [],
                );

                final manualSection = Section(
                  id: 'M_SEC_${DateTime.now().millisecondsSinceEpoch}',
                  name: _manualSectionName,
                  courseId: 'C1',
                );
                
                final error = _schedulerService.addManualSchedule(
                  room: manualRoom,
                  teacher: manualTeacher,
                  subject: manualSubject,
                  section: manualSection,
                  day: _manualDay,
                  slot: TimeSlot(startHour: start['hour']!, startMinute: start['minute']!, endHour: end['hour']!, endMinute: end['minute']!),
                );
                if (error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                } else {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Assignment Saved!'), backgroundColor: Colors.green));
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields.')));
              }
            },
            icon: const Icon(Icons.save),
            label: const Text('Save Assignment'),
          ),
          const Divider(height: 40),
          const Text('Existing Assignments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _schedulerService.schedule.length,
            itemBuilder: (context, i) {
              final sc = _schedulerService.schedule[i];
              return Card(
                child: ListTile(
                  title: Text('${sc.teacher.name} - ${sc.subject.name} (${sc.section.name})'),
                  subtitle: Text('${sc.room.name} | ${getDayName(sc.day)} | ${formatTime(sc.timeSlot.startHour, sc.timeSlot.startMinute)} - ${formatTime(sc.timeSlot.endHour, sc.timeSlot.endMinute)}'),
                  trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => setState(() => _schedulerService.removeSchedule(i))),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- MODULE: MANAGE ROOMS ---
  Widget _buildManageRooms() {
    final scheduledRoomNames = _schedulerService.schedule.map((sc) => sc.room.name).toSet().toList();
    return ListView.builder(
      itemCount: scheduledRoomNames.length,
      itemBuilder: (context, i) {
        final roomName = scheduledRoomNames[i];
        final roomSchedule = _schedulerService.schedule.where((sc) => sc.room.name == roomName).toList();
        return Card(
          child: ExpansionTile(
            leading: const Icon(Icons.meeting_room),
            title: Text(roomName),
            subtitle: Text('Total Slots: ${roomSchedule.length}'),
            children: roomSchedule.map((sc) => ListTile(
                dense: true,
                title: Text('${sc.subject.name} (${sc.section.name})'),
                subtitle: Text('Teacher: ${sc.teacher.name} | ${getDayName(sc.day)}: ${formatTime(sc.timeSlot.startHour, sc.timeSlot.startMinute)} - ${formatTime(sc.timeSlot.endHour, sc.timeSlot.endMinute)}'),
              )).toList(),
          ),
        );
      },
    );
  }

  // --- MODULE: MANAGE SECTIONS ---
  Widget _buildManageSections() {
    final scheduledSections = _schedulerService.schedule.map((sc) => sc.section.name).toSet().toList();

    if (scheduledSections.isEmpty) {
      return const Center(child: Text('No sections have been scheduled yet. Go to Teacher Assignments.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: scheduledSections.length,
      itemBuilder: (context, i) {
        final sectionName = scheduledSections[i];
        final sectionSchedule = _schedulerService.schedule.where((sc) => sc.section.name == sectionName).toList();
        
        return Card(
          child: ExpansionTile(
            leading: const Icon(Icons.groups, color: Colors.orange),
            title: Text(sectionName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Scheduled Classes: ${sectionSchedule.length}'),
            children: sectionSchedule.map((sc) => ListTile(
                  dense: true,
                  title: Text(sc.subject.name),
                  subtitle: Text('Room: ${sc.room.name} | Teacher: ${sc.teacher.name}\n${getDayName(sc.day)}: ${formatTime(sc.timeSlot.startHour, sc.timeSlot.startMinute)} - ${formatTime(sc.timeSlot.endHour, sc.timeSlot.endMinute)}'),
                )).toList(),
          ),
        );
      },
    );
  }

  // --- MODULE: SCHEDULE MANAGEMENT ---
  Widget _buildScheduleManagement() {
    return DefaultTabController(
      length: _dayNames.length,
      child: Scaffold(
        appBar: TabBar(
          isScrollable: true,
          tabs: _dayNames.map((day) => Tab(text: day)).toList(),
          labelColor: Colors.blueGrey,
        ),
        body: TabBarView(
          children: List.generate(_dayNames.length, (index) {
            final dayInt = index + 1;
            final daySchedules = _schedulerService.schedule
                .where((sc) => sc.day == dayInt)
                .toList()
              ..sort((a, b) {
                int aMin = a.timeSlot.startHour * 60 + a.timeSlot.startMinute;
                int bMin = b.timeSlot.startHour * 60 + b.timeSlot.startMinute;
                return aMin.compareTo(bMin);
              });

            if (daySchedules.isEmpty) {
              return const Center(child: Text('No classes scheduled for this day.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: daySchedules.length,
              itemBuilder: (context, i) {
                final sc = daySchedules[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blueGrey[50],
                      child: Text(sc.section.name.length > 2 ? sc.section.name.substring(sc.section.name.length - 2) : '?', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                    title: Text('${sc.subject.name} (${sc.section.name})', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Teacher: ${sc.teacher.name} | Room: ${sc.room.name}'),
                    trailing: Text('${formatTime(sc.timeSlot.startHour, sc.timeSlot.startMinute)}\n${formatTime(sc.timeSlot.endHour, sc.timeSlot.endMinute)}', 
                      textAlign: TextAlign.end, style: const TextStyle(color: Colors.blueGrey, fontSize: 10)),
                  ),
                );
              },
            );
          }),
        ),
      ),
    );
  }

  // --- MODULE: ROOM AVAILABILITY ---
  Widget _buildRoomAvailability() {
    final scheduledRoomNames = _schedulerService.schedule.map((sc) => sc.room.name).toSet().toList();
    
    if (scheduledRoomNames.isEmpty) {
      return const Center(child: Text('Add assignments to see room availability.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: scheduledRoomNames.length,
      itemBuilder: (context, i) {
        final roomName = scheduledRoomNames[i];
        
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blueGrey[50],
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Text(roomName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_dayNames.length, (dayIndex) {
                      final dayInt = dayIndex + 1;
                      final isOccupied = _schedulerService.schedule.any(
                        (sc) => sc.room.name == roomName && sc.day == dayInt
                      );
                      
                      return Container(
                        width: 85,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        decoration: BoxDecoration(
                          color: isOccupied ? Colors.red[50] : Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isOccupied ? Colors.red[200]! : Colors.green[200]!),
                        ),
                        child: Column(
                          children: [
                            Text(_dayNames[dayIndex].substring(0, 3), 
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isOccupied ? Colors.red[900] : Colors.green[900])),
                            const SizedBox(height: 4),
                            Icon(isOccupied ? Icons.cancel : Icons.check_circle, 
                              size: 16, color: isOccupied ? Colors.red : Colors.green),
                            const SizedBox(height: 2),
                            Text(isOccupied ? 'Occupied' : 'Free', 
                              style: TextStyle(fontSize: 10, color: isOccupied ? Colors.red[700] : Colors.green[700])),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- MODULE: REPORTS ---
  Widget _buildReports() {
    final scheduledRoomNames = _schedulerService.schedule.map((sc) => sc.room.name).toSet().toList();
    final scheduledTeacherNames = _schedulerService.schedule.map((sc) => sc.teacher.name).toSet().toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: const TabBar(
          tabs: [
            Tab(text: 'Room Utilization'),
            Tab(text: 'Teacher Load'),
          ],
        ),
        body: TabBarView(
          children: [
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: scheduledRoomNames.length,
              itemBuilder: (context, i) {
                final report = _schedulerService.getRoomUtilizationReport(scheduledRoomNames[i]);
                return Card(
                  child: ListTile(
                    title: Text(report['roomName']),
                    subtitle: LinearProgressIndicator(value: report['utility'] / 100),
                    trailing: Text('${report['utility'].toStringAsFixed(1)}% Usage'),
                  ),
                );
              },
            ),
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: scheduledTeacherNames.length,
              itemBuilder: (context, i) {
                final report = _schedulerService.getTeacherLoadReport(scheduledTeacherNames[i]);
                return Card(
                  child: ListTile(
                    title: Text(report['teacher']),
                    subtitle: Text('Total Assigned: ${report['totalUnits']} Units'),
                    trailing: const Icon(Icons.person),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- MODULE: SETTINGS ---
  Widget _buildSettings() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('System Configuration', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.school),
                title: const Text('Institution Name'),
                subtitle: Text(_institutionName),
                trailing: const Icon(Icons.edit),
                onTap: () => _showEditSettingDialog('Institution Name', _institutionName, (v) => setState(() => _institutionName = v)),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode),
                title: const Text('Dark Mode'),
                value: _darkMode,
                onChanged: (v) => setState(() => _darkMode = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.notifications),
                title: const Text('Conflict Notifications'),
                value: _notificationsEnabled,
                onChanged: (v) => setState(() => _notificationsEnabled = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text('Database Management', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Clear All Schedule Data', style: TextStyle(color: Colors.red)),
            subtitle: const Text('Permanently delete all manual assignments'),
            onTap: () {
              setState(() => _schedulerService.clearSchedule());
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All data cleared.')));
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Export CSV Backup'),
            onTap: () {
              final csv = _schedulerService.generateCsvExport();
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('CSV Export Ready'),
                  content: SingleChildScrollView(child: Text(csv)),
                  actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showEditSettingDialog(String title, String currentVal, Function(String) onSave) {
    final controller = TextEditingController(text: currentVal);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit $title'),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: title)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () {
            onSave(controller.text);
            Navigator.pop(ctx);
          }, child: const Text('Save')),
        ],
      ),
    );
  }

  Widget _statCard(String label, String val, Color col, IconData icon) {
    return Expanded(
      child: Card(
        color: col.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Icon(icon, color: col),
              const SizedBox(height: 4),
              Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}
