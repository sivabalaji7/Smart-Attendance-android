import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'utils/theme_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // TRY to initialize Firebase, but don't crash if it fails (for offline testing)
  try {
    await Firebase.initializeApp();
    print('Firebase initialized successfully');
  } catch (e) {
    print('Firebase initialization failed (running in offline mode): $e');
    // Continue anyway - app will work in offline mode
  }
  
  final prefs = await SharedPreferences.getInstance();
  final String? teacherDataString = prefs.getString('teacherData');
  Map<String, dynamic>? initialTeacherData;
  
  if (teacherDataString != null) {
    try {
      initialTeacherData = jsonDecode(teacherDataString);
    } catch (e) {
      print('Error parsing teacher data: $e');
    }
  }
  
  runApp(MyApp(initialTeacherData: initialTeacherData));
}

class MyApp extends StatelessWidget {
  final Map<String, dynamic>? initialTeacherData;
  
  const MyApp({super.key, this.initialTeacherData});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeMode,
      builder: (context, mode, child) {
        return MaterialApp(
          title: 'Student Attendance',
          debugShowCheckedModeBanner: false,
          theme: ThemeManager.lightTheme,
          darkTheme: ThemeManager.darkTheme,
          themeMode: mode,
          home: initialTeacherData != null 
              ? HomeScreen(teacherData: initialTeacherData!) 
              : const LoginScreen(),
        );
      },
    );
  }
}
