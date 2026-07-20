import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:ui';
import '../models/student.dart';
import '../services/firebase_service.dart';
import '../utils/theme_manager.dart';

class StudentDetailScreen extends StatefulWidget {
  final Student student;
  final String className;

  const StudentDetailScreen({super.key, required this.student, required this.className});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<AttendanceRecord>? _attendanceHistory;
  bool _isLoading = true;
  double _realAttendancePercentage = 0.0;
  String _realLastAbsent = 'N/A';

  @override
  void initState() {
    super.initState();
    _loadAttendanceHistory();
  }

  Future<void> _loadAttendanceHistory() async {
    final history = await _firebaseService.getStudentHistory(widget.student.id, widget.className);
    
    // Calculate real data from the history
    if (history.isNotEmpty) {
      int presentCount = history.where((r) => r.status == 'present').length;
      _realAttendancePercentage = (presentCount / history.length) * 100;
      
      // Find last absent date
      try {
        final lastAbsentRecord = history.firstWhere((r) => r.status == 'absent');
        final date = DateTime.parse(lastAbsentRecord.date);
        _realLastAbsent = DateFormat('MMM dd').format(date);
      } catch (e) {
        _realLastAbsent = 'N/A';
      }
    }

    setState(() {
      _attendanceHistory = history;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeManager.isDark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF4B5563);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 30,
              offset: const Offset(0, -10),
            )
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
                  // Handle Bar
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 16),
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Student Profile',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.close_rounded, color: textColor, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Scrollable Content
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Student Profile Card
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF3B82F6).withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                )
                              ],
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 70,
                                  height: 70,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                                  ),
                                  child: Center(
                                    child: Text(
                                      widget.student.name[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  widget.student.name,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Roll No: ${widget.student.rollNumber}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text('Attendance', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                            const SizedBox(height: 4),
                                            _isLoading 
                                                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                                : Text('${_realAttendancePercentage.toInt()}%', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Column(
                                          children: [
                                            const Text('Last Absent', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                            const SizedBox(height: 4),
                                            _isLoading
                                                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                                : Text(_realLastAbsent, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              'Attendance History (Past 15 days)',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          _isLoading
                              ? const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
                              : _attendanceHistory == null || _attendanceHistory!.isEmpty
                                  ? Center(child: Text("No history available", style: TextStyle(color: subTextColor)))
                                  : ListView.builder(
                                      physics: const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      itemCount: _attendanceHistory!.length,
                                      itemBuilder: (context, index) {
                                        final record = _attendanceHistory![index];
                                        final date = DateTime.parse(record.date);
                                        final formattedDate = DateFormat('EEEE, MMM dd, yyyy').format(date);
                                        final isPresent = record.status == 'present';

                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 12),
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: cardColor,
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: borderColor),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.all(10),
                                                    decoration: BoxDecoration(
                                                      color: isPresent ? const Color(0xFFDCFCE7).withOpacity(isDark ? 0.2 : 1) : const Color(0xFFFEE2E2).withOpacity(isDark ? 0.2 : 1),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(
                                                      isPresent ? Icons.check_rounded : Icons.close_rounded,
                                                      size: 16,
                                                      color: isPresent ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Text(
                                                    formattedDate,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      color: textColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Text(
                                                isPresent ? 'Present' : 'Absent',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: isPresent ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                                                ),
                                              )
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ),
    );
  }
}
