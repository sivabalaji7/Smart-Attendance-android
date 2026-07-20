import 'dart:convert';
import 'dart:io';

void main() async {
  final url = 'https://smart-attendance-app-5cde7-default-rtdb.asia-southeast1.firebasedatabase.app/attendance.json';
  
  final now = DateTime.now();
  final data = {};
  
  for (int i = 0; i < 7; i++) {
    DateTime d = now.subtract(Duration(days: i));
    if (d.weekday > 5) continue; // Skip weekends
    
    String dateStr = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    
    Map<String, dynamic> cseA = {};
    
    // Vary attendance to make the graph interesting
    bool sivabalajiPresent = i != 1 && i != 4; 
    bool bobPresent = i != 2;
    bool charliePresent = i != 3 && i != 4;
    
    if (sivabalajiPresent) cseA['sivabalaji'] = {'rollNumber': '001', 'timestamp': '09:00:00'};
    if (bobPresent) cseA['bob'] = {'rollNumber': '002', 'timestamp': '09:05:00'};
    if (charliePresent) cseA['charlie'] = {'rollNumber': '003', 'timestamp': '09:10:00'};
    
    data[dateStr] = {
      'CSE-A': cseA
    };
  }
  
  final client = HttpClient();
  try {
    final request = await client.patchUrl(Uri.parse(url));
    request.headers.set('Content-Type', 'application/json');
    request.write(jsonEncode(data));
    
    final response = await request.close();
    print('Seed Status: ${response.statusCode}');
  } catch (e) {
    print('Error: $e');
  } finally {
    client.close();
  }
  
  // Also seed the students list for CSE-A
  final studentsUrl = 'https://smart-attendance-app-5cde7-default-rtdb.asia-southeast1.firebasedatabase.app/classes/CSE-A.json';
  final client2 = HttpClient();
  try {
    final req2 = await client2.patchUrl(Uri.parse(studentsUrl));
    req2.headers.set('Content-Type', 'application/json');
    req2.write(jsonEncode({
      'students': {
        'sivabalaji': {'name': 'sivabalaji', 'rollNumber': '001'},
        'bob': {'name': 'Bob', 'rollNumber': '002'},
        'charlie': {'name': 'Charlie', 'rollNumber': '003'},
      }
    }));
    final res2 = await req2.close();
    print('Students Seed Status: ${res2.statusCode}');
  } catch (e) {
    print('Error: $e');
  } finally {
    client2.close();
  }
}
