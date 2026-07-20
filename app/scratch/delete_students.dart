import 'dart:io';

void main() async {
  final urls = [
    'https://smart-attendance-app-5cde7-default-rtdb.asia-southeast1.firebasedatabase.app/classes/CSE-A/students/bob.json',
    'https://smart-attendance-app-5cde7-default-rtdb.asia-southeast1.firebasedatabase.app/classes/CSE-A/students/charlie.json'
  ];
  
  final client = HttpClient();
  try {
    for (var url in urls) {
      final request = await client.deleteUrl(Uri.parse(url));
      final response = await request.close();
      print('Deleted ${url.split('/').last}: ${response.statusCode}');
    }
  } catch (e) {
    print('Error: $e');
  } finally {
    client.close();
  }
}
