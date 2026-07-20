class Student {
  final String id;
  final String name;
  final String rollNumber;
  String status; // 'present' or 'absent'
  final int attendancePercentage;
  final String? lastAbsent;
  final String? checkInTime;
  List<AttendanceRecord>? attendanceHistory;

  Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.status,
    required this.attendancePercentage,
    this.lastAbsent,
    this.checkInTime,
    this.attendanceHistory,
  });

  // Create a copy of student with modified fields
  Student copyWith({
    String? id,
    String? name,
    String? rollNumber,
    String? status,
    int? attendancePercentage,
    String? lastAbsent,
    String? checkInTime,
    List<AttendanceRecord>? attendanceHistory,
  }) {
    return Student(
      id: id ?? this.id,
      name: name ?? this.name,
      rollNumber: rollNumber ?? this.rollNumber,
      status: status ?? this.status,
      attendancePercentage: attendancePercentage ?? this.attendancePercentage,
      lastAbsent: lastAbsent ?? this.lastAbsent,
      checkInTime: checkInTime ?? this.checkInTime,
      attendanceHistory: attendanceHistory ?? this.attendanceHistory,
    );
  }
}

class AttendanceRecord {
  final String date;
  final String status; // 'present' or 'absent'

  AttendanceRecord({
    required this.date,
    required this.status,
  });
}

class Teacher {
  final String id;
  final String name;
  final String email;
  final String subject;
  final String className;

  Teacher({
    required this.id,
    required this.name,
    required this.email,
    required this.subject,
    required this.className,
  });
}