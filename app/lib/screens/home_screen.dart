import 'package:flutter/material.dart';
import 'dart:ui';
import '../models/student.dart';
import '../services/firebase_service.dart';
import '../widgets/student_card.dart';
import '../utils/theme_manager.dart';
import 'student_detail_screen.dart';
import 'manual_attendance_screen.dart';
import 'profile_screen.dart';
import 'package:intl/intl.dart';
import 'analytics_screen.dart';
import '../widgets/infinity_loader.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> teacherData;

  const HomeScreen({super.key, required this.teacherData});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  int _bottomNavIndex = 0; // 0 = Dashboard, 1 = Analytics
  int _currentTab = 0; // 0: All, 1: Present, 2: Absent
  late final String _className;
  bool _isRefreshing = false;
  int _refreshCounter = 0;

  late Stream<List<Student>> _studentStream;

  @override
  void initState() {
    super.initState();
    final rawClass = widget.teacherData['className']?.toString() ?? '';
    _className = rawClass.isEmpty ? 'No Class Assigned' : rawClass;
    
    if (rawClass.isEmpty) {
      _studentStream = Stream.value([]);
    } else {
      _studentStream = _firebaseService.getTodayStudents(_className).asBroadcastStream();
    }
  }

  Future<void> _refreshData() async {
    if (_isRefreshing) return;
    setState(() {
      _isRefreshing = true;
      _refreshCounter++;
      
      if (_className.isNotEmpty && _className != 'No Class Assigned') {
        _studentStream = _firebaseService.getTodayStudents(_className).asBroadcastStream();
      } else {
        _studentStream = Stream.value([]);
      }
    });

    // Guarantee the animation plays for at least 1.5s
    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted) {
      setState(() {
        _isRefreshing = false;
      });
    }
  }

  void _showManualAttendance(BuildContext context, List<Student> students) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ManualAttendanceScreen(students: students, className: _className),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeManager.isDark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // 1. Base Layer: IndexedStack keeps all 3 tabs alive in the background
          IndexedStack(
            index: _bottomNavIndex,
            children: [
              _buildDashboard(isDark, bgColor, textColor, cardColor),
              AnalyticsScreen(
                key: ValueKey('analytics_$_refreshCounter'),
                className: _className,
                onNavigateBack: () => setState(() => _bottomNavIndex = 0),
              ),
              ProfileScreen(
                key: ValueKey('profile_$_refreshCounter'),
                teacherData: widget.teacherData,
                onNavigateBack: () => setState(() => _bottomNavIndex = 0),
              ),
            ],
          ),
          // 2. Floating Glass Bottom Navigation
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 70,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B).withOpacity(0.9) : const Color(0xFF0F172A).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildNavItem(Icons.dashboard_rounded, 'Dashboard', 0),
                      _buildNavItem(Icons.analytics_rounded, 'Analytics', 1),
                      _buildNavItem(Icons.person_rounded, 'Me', 2),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(bool isDark, Color bgColor, Color textColor, Color cardColor) {
    return StreamBuilder<List<Student>>(
      stream: _studentStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: Theme.of(context).primaryColor));
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: TextStyle(color: textColor)));
        }

        final allStudents = snapshot.data ?? [];
        final presentCount = allStudents.where((s) => s.status == 'present').length;
        final totalCount = allStudents.length;
        final attendancePercent = totalCount == 0 ? 0.0 : (presentCount / totalCount);

        final filteredStudents = allStudents.where((s) {
          if (_currentTab == 1) return s.status == 'present';
          if (_currentTab == 2) return s.status == 'absent';
          return true;
        }).toList();

              return CustomScrollView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  // 1. Dynamic Sliver Header
                  SliverAppBar(
                    expandedHeight: 280.0,
                    floating: false,
                    pinned: true,
                    backgroundColor: bgColor,
                    elevation: 0,
                    iconTheme: IconThemeData(color: textColor),
                    centerTitle: true,
                    title: Text(
                      "Today's Overview",
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        letterSpacing: -0.5,
                      ),
                    ),
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.edit_calendar_rounded),
                        color: textColor,
                        onPressed: _className == 'No Class Assigned' 
                            ? null 
                            : () => _showManualAttendance(context, allStudents),
                        tooltip: 'Manual Attendance',
                      ),
                      const SizedBox(width: 8),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      background: Padding(
                        padding: const EdgeInsets.only(top: 100, left: 24, right: 24),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.teacherData['name'] ?? 'Teacher',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                    Text(
                                      _className,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark ? Colors.white70 : const Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      StreamBuilder(
                                        stream: Stream.periodic(const Duration(seconds: 1)),
                                        builder: (context, snapshot) {
                                          return Text(
                                            DateFormat('hh:mm a').format(DateTime.now()),
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                              color: textColor,
                                            ),
                                          );
                                        }
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        DateFormat('EEEE, MMM d').format(DateTime.now()),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark ? Colors.white70 : const Color(0xFF64748B),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            // Advanced Circular Analytics Chart
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark ? Colors.black26 : const Color(0xFF0F172A).withOpacity(0.04),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  )
                                ],
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 70,
                                    height: 70,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        CircularProgressIndicator(
                                          value: 1.0,
                                          strokeWidth: 8,
                                          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                                        ),
                                        CircularProgressIndicator(
                                          value: attendancePercent,
                                          strokeWidth: 8,
                                          backgroundColor: Colors.transparent,
                                          color: const Color(0xFF3B82F6),
                                          strokeCap: StrokeCap.round,
                                        ),
                                        Center(
                                          child: Text(
                                            '${(attendancePercent * 100).toInt()}%',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                              color: textColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Attendance Health', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                                        const SizedBox(height: 4),
                                        Text('$presentCount of $totalCount students present today.', style: TextStyle(color: isDark ? Colors.white60 : const Color(0xFF64748B), fontSize: 13, height: 1.4)),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 2. Floating Tabs (Sticky)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _SliverAppBarDelegate(
                      minHeight: 70,
                      maxHeight: 70,
                      child: Container(
                        color: bgColor,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isDark ? Colors.black12 : const Color(0xFF0F172A).withOpacity(0.03),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    )
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    _buildTab(0, 'All', isDark),
                                    _buildTab(1, 'Present', isDark),
                                    _buildTab(2, 'Absent', isDark),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(25),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: GestureDetector(
                                  onTap: _refreshData,
                                  child: Container(
                                    width: 50,
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF1E293B).withOpacity(0.9) : const Color(0xFF0F172A).withOpacity(0.9),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
                                    ),
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 300),
                                        child: _isRefreshing 
                                          ? const InfinityLoader(key: ValueKey('loader'), color: Colors.white, size: 24)
                                          : const Icon(Icons.refresh_rounded, key: ValueKey('icon'), color: Colors.white, size: 22),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Student List
                  SliverPadding(
                    padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 100),
                    sliver: filteredStudents.isEmpty
                        ? SliverFillRemaining(
                            child: Center(
                              child: Text(
                                'No students found.',
                                style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade500),
                              ),
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final student = filteredStudents[index];
                                return StudentCard(
                                  student: student,
                                  onTap: () {
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (context) => StudentDetailScreen(
                                        student: student,
                                        className: _className,
                                      ),
                                    );
                                  },
                                );
                              },
                              childCount: filteredStudents.length,
                            ),
                          ),
                  ),
                ],
              );
            },
          );
  }

  // Drawer logic completely removed as per request

  Widget _buildTab(int index, String title, bool isDark) {
    final isSelected = _currentTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isSelected ? Colors.white : (isDark ? Colors.white54 : const Color(0xFF64748B)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _bottomNavIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _bottomNavIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.white54, size: 24),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              )
            ]
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({required this.minHeight, required this.maxHeight, required this.child});
  final double minHeight;
  final double maxHeight;
  final Widget child;
  @override double get minExtent => minHeight;
  @override double get maxExtent => maxHeight;
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) { return SizedBox.expand(child: child); }
  @override bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight || minHeight != oldDelegate.minHeight || child != oldDelegate.child;
  }
}
