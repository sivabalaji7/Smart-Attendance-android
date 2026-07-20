import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student.dart';
import 'package:intl/intl.dart';

class FirebaseService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  // final FirebaseAuth _auth = FirebaseAuth.instance; // Unused in mock mode

  // Get current date in format: YYYY-MM-DD
  String getCurrentDate() {
    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  // Sign in with teacher ID and password (Real Firebase RTDB Mode)
  Future<Map<String, dynamic>?> signIn(String teacherId, String password) async {
    try {
      if (teacherId.isEmpty || password.isEmpty) {
        return null;
      }

      // Query Firebase Realtime Database
      final snapshot = await _database.ref('teachers/$teacherId').get();
      
      if (!snapshot.exists || snapshot.value == null) {
        return null; // Teacher ID not found
      }

      final data = snapshot.value as Map<dynamic, dynamic>;
      
      // Verify password
      if (data['password'] == password) {
        return {
          'id': data['id']?.toString() ?? teacherId,
          'name': data['name']?.toString() ?? '',
          'email': data['email']?.toString() ?? '',
          'subject': data['subject']?.toString() ?? '',
          'className': data['className']?.toString() ?? '',
        };
      } else {
        return null; // Invalid password
      }
    } catch (e) {
      print('Sign in error: $e');
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
  }

  // Get current user
  User? getCurrentUser() {
    return null;
  }

  // Fetch the registered list of students for a specific class from database
  Future<List<Map<String, String>>> fetchClassStudents(String className) async {
    try {
      final snapshot = await _database.ref('classes/$className/students').get();
      if (!snapshot.exists || snapshot.value == null) {
        return [];
      }

      List<Map<String, String>> students = [];
      final data = snapshot.value as Map<dynamic, dynamic>;
      data.forEach((k, v) {
        if (v is Map) {
          students.add({
            'name': v['name']?.toString() ?? '',
            'rollNumber': v['rollNumber']?.toString() ?? k.toString(),
          });
        }
      });
      return students;
    } catch (e) {
      print('Error fetching class students: $e');
      return [];
    }
  }

  /// Shared helper: turns a raw Firebase snapshot value into the full student list.
  List<Student> _parseSnapshot(dynamic value, List<Map<String, String>> classStudents) {
    Map<String, dynamic> data = {};
    if (value != null) {
      (value as Map<dynamic, dynamic>).forEach((k, v) {
        data[k.toString().toLowerCase()] = v;
      });
    }

    List<Student> students = [];
    for (var studentData in classStudents) {
      String name = studentData['name']!;
      String rollNumber = studentData['rollNumber']!;
      bool isPresent = data.containsKey(name.toLowerCase());

      String? checkInTime;
      if (isPresent) {
        var details = data[name.toLowerCase()];
        if (details is Map) {
          checkInTime = details['timestamp']?.toString() ?? details['time']?.toString();
        }
      }

      students.add(Student(
        id: name.toUpperCase(),
        name: _capitalizeWords(name),
        rollNumber: rollNumber,
        status: isPresent ? 'present' : 'absent',
        attendancePercentage: 0,
        lastAbsent: isPresent ? null : 'Today',
        checkInTime: checkInTime,
      ));
    }

    students.sort((a, b) => a.rollNumber.compareTo(b.rollNumber));
    return students;
  }

  /// Real-time stream — Firebase fires this automatically whenever the data changes.
  Stream<List<Student>> getTodayStudents(String className) {
    String today = getCurrentDate();
    return _database
        .ref('attendance/$today/$className')
        .onValue
        .asyncMap((event) async {
          final classStudents = await fetchClassStudents(className);
          return _parseSnapshot(event.snapshot.value, classStudents);
        });
  }

  /// One-shot fetch — used by the refresh button to pull the latest snapshot manually.
  Future<List<Student>> fetchStudentsOnce(String className) async {
    String today = getCurrentDate();
    final classStudents = await fetchClassStudents(className);
    final snapshot = await _database.ref('attendance/$today/$className').get();
    return _parseSnapshot(snapshot.value, classStudents);
  }

  // Fetch attendance history for a student from Firebase
  Future<List<AttendanceRecord>> getStudentHistory(String studentId, String className) async {
    List<AttendanceRecord> history = [];
    int daysChecked = 0;
    int daysToCheck = 15; // Past 3 weeks of weekdays
    int i = 0;

    while (daysChecked < daysToCheck && i < 30) {
      DateTime date = DateTime.now().subtract(Duration(days: i));
      i++;
      
      // Skip weekends
      if (date.weekday > 5) continue;
      
      String dateStr = DateFormat('yyyy-MM-dd').format(date);
      final snapshot = await _database.ref('attendance/$dateStr/$className').get();

      bool isPresent = false;
      if (snapshot.exists && snapshot.value != null) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        if (data.containsKey(studentId.toLowerCase())) {
          isPresent = true;
        }
      }

      history.add(AttendanceRecord(
        date: dateStr,
        status: isPresent ? 'present' : 'absent',
      ));
      
      daysChecked++;
    }

    return history;
  }

  // Writes the full student list to Firebase.
  // Present students get set, absent students get removed.
  // The real-time stream on getTodayStudents() will fire automatically after this.
  Future<bool> updateAttendance(List<Student> students, String className) async {
    try {
      String today = getCurrentDate();
      DatabaseReference ref = _database.ref('attendance/$today/$className');

      for (Student student in students) {
        if (student.status == 'present') {
          await ref.child(student.name.toLowerCase()).set({
            'rollNumber': student.rollNumber,
            'timestamp': student.checkInTime ?? DateFormat('HH:mm:ss').format(DateTime.now()),
          });
        } else {
          await ref.child(student.name.toLowerCase()).remove();
        }
      }

      return true;
    } catch (e) {
      print('Update attendance error: $e');
      return false;
    }
  }

  // Helper function to capitalize words
  String _capitalizeWords(String text) {
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  // --- NEW: Analytics Method ---
  Future<Map<String, dynamic>> getWeeklyAnalytics(String className) async {
    try {
      final classStudents = await fetchClassStudents(className);
      final totalStudents = classStudents.length;
      if (totalStudents == 0) return {};

      // Keep track of absents per student
      Map<String, int> absentCounts = {};
      for (var s in classStudents) {
        absentCounts[s['name']!.toLowerCase()] = 0;
      }

      // Track percentages per day (Mon-Fri)
      List<double> weeklyPercentages = [0.0, 0.0, 0.0, 0.0, 0.0];
      List<Map<String, dynamic>> dailyData = [];
      int totalDaysCounted = 0;
      double sumPercentages = 0.0;

      // Check the past 7 days chronologically
      for (int i = 6; i >= 0; i--) {
        DateTime targetDate = DateTime.now().subtract(Duration(days: i));
        
        // Only count Monday(1) to Friday(5)
        if (targetDate.weekday > 5) continue;
        
        int dayIndex = targetDate.weekday - 1; // 0=Mon, 4=Fri

        String dateStr = DateFormat('yyyy-MM-dd').format(targetDate);
        final snapshot = await _database.ref('attendance/$dateStr/$className').get();

        int presentToday = 0;
        Set<String> presentStudents = {};

        if (snapshot.exists && snapshot.value != null) {
          final data = snapshot.value as Map<dynamic, dynamic>;
          data.forEach((k, v) {
            presentStudents.add(k.toString().toLowerCase());
          });
        }

        // Calculate absent students and valid present students for this day
        for (var s in classStudents) {
          String nameKey = s['name']!.toLowerCase();
          if (presentStudents.contains(nameKey)) {
            presentToday++;
          } else {
            absentCounts[nameKey] = (absentCounts[nameKey] ?? 0) + 1;
          }
        }

        double percent = totalStudents > 0 ? (presentToday / totalStudents) : 0.0;
        weeklyPercentages[dayIndex] = percent;
        
        dailyData.add({
          'date': dateStr,
          'dayName': DateFormat('EEE').format(targetDate),
          'present': presentToday,
          'absent': totalStudents - presentToday,
          'dayIndex': dayIndex,
        });
        
        sumPercentages += percent;
        totalDaysCounted++;
      }

      double avgAttendance = totalDaysCounted > 0 ? (sumPercentages / totalDaysCounted) : 0.0;

      // Find the most absent student
      String mostAbsent = "None";
      int maxAbsents = 0;
      absentCounts.forEach((name, count) {
        if (count > maxAbsents && count > 0) {
          maxAbsents = count;
          mostAbsent = _capitalizeWords(name);
        }
      });

      return {
        'totalStudents': totalStudents,
        'dailyData': dailyData,
        'weeklyPercentages': weeklyPercentages, // length 5 [Mon, Tue, Wed, Thu, Fri]
        'avgAttendance': avgAttendance,
        'mostAbsent': mostAbsent,
      };

    } catch (e) {
      print('Analytics error: $e');
      return {
        'weeklyPercentages': [0.0, 0.0, 0.0, 0.0, 0.0],
        'avgAttendance': 0.0,
        'mostAbsent': 'N/A',
      };
    }
  }
}
