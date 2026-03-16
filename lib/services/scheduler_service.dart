import '../models/room.dart';
import '../models/subject.dart';
import '../models/teacher.dart';
import '../models/section.dart';
import '../models/scheduled_class.dart';

class SchedulerService {
  List<ScheduledClass> _schedule = [];

  List<ScheduledClass> get schedule => _schedule;

  void clearSchedule() {
    _schedule = [];
  }

  void removeSchedule(int index) {
    if (index >= 0 && index < _schedule.length) {
      _schedule.removeAt(index);
    }
  }

  String? addManualSchedule({
    required Room room,
    required Teacher teacher,
    required Subject subject,
    required Section section,
    required int day,
    required TimeSlot slot,
  }) {
    // Conflict Detection: Room
    if (!isRoomAvailable(room, day, slot)) {
      return "Conflict: Room ${room.name} is already occupied at this time.";
    }

    // Conflict Detection: Teacher
    if (!isTeacherAvailable(teacher, day, slot)) {
      return "Conflict: Teacher ${teacher.name} has a schedule conflict.";
    }

    // Conflict Detection: Section (Students can't be in two places at once)
    if (!isSectionAvailable(section, day, slot)) {
      return "Conflict: Section ${section.name} is already in another class at this time.";
    }

    _schedule.add(ScheduledClass(
      room: room,
      teacher: teacher,
      subject: subject,
      section: section,
      day: day,
      timeSlot: slot,
    ));
    return null;
  }

  bool isRoomAvailable(Room room, int day, TimeSlot slot) {
    return !_schedule.any((sc) =>
        sc.room.name == room.name && 
        sc.day == day && 
        sc.timeSlot.overlaps(slot));
  }

  bool isTeacherAvailable(Teacher teacher, int day, TimeSlot slot) {
    return !_schedule.any((sc) =>
        sc.teacher.name == teacher.name && 
        sc.day == day && 
        sc.timeSlot.overlaps(slot));
  }

  bool isSectionAvailable(Section section, int day, TimeSlot slot) {
    return !_schedule.any((sc) =>
        sc.section.name == section.name && 
        sc.day == day && 
        sc.timeSlot.overlaps(slot));
  }

  Map<String, dynamic> getRoomUtilizationReport(String roomName) {
    var roomClasses = _schedule.where((sc) => sc.room.name == roomName).toList();
    int totalMinutes = roomClasses.fold(0, (sum, sc) {
      int duration = (sc.timeSlot.endHour * 60 + sc.timeSlot.endMinute) - (sc.timeSlot.startHour * 60 + sc.timeSlot.startMinute);
      return sum + duration;
    });
    
    // Assuming 50 hours (3000 minutes) per week
    double utilityPercentage = (totalMinutes / 3000) * 100;

    return {
      'roomName': roomName,
      'totalHours': (totalMinutes / 60).toStringAsFixed(1),
      'utility': utilityPercentage,
      'classes': roomClasses,
    };
  }

  Map<String, dynamic> getTeacherLoadReport(String teacherName) {
    var teacherClasses = _schedule.where((sc) => sc.teacher.name == teacherName).toList();
    int totalUnits = teacherClasses.fold(0, (sum, sc) => sum + sc.subject.units);
    
    return {
      'teacher': teacherName,
      'totalUnits': totalUnits,
      'classes': teacherClasses,
    };
  }

  String generateCsvExport() {
    StringBuffer buffer = StringBuffer();
    buffer.writeln("Day,Time,Section,Subject,Teacher,Room");
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    
    for (var sc in _schedule) {
      buffer.writeln("${days[sc.day - 1]},${sc.timeSlot.startHour}:${sc.timeSlot.startMinute}-${sc.timeSlot.endHour}:${sc.timeSlot.endMinute},${sc.section.name},${sc.subject.name},${sc.teacher.name},${sc.room.name}");
    }
    return buffer.toString();
  }
}
