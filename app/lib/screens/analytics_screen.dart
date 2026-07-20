import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/theme_manager.dart';
import '../services/firebase_service.dart';

class AnalyticsScreen extends StatefulWidget {
  final String className;
  final VoidCallback onNavigateBack;

  const AnalyticsScreen({
    super.key,
    required this.className,
    required this.onNavigateBack,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  late Future<Map<String, dynamic>> _analyticsFuture;

  @override
  void initState() {
    super.initState();
    _analyticsFuture = _firebaseService.getWeeklyAnalytics(widget.className);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeManager.isDark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
    final cardColor = isDark ? Colors.white.withOpacity(0.05) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
          onPressed: widget.onNavigateBack,
        ),
        title: Text(
          'Analytics Overview',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _analyticsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading analytics', style: TextStyle(color: textColor)),
            );
          }

          final data = snapshot.data ?? {};
          final List<Map<String, dynamic>> dailyData = List<Map<String, dynamic>>.from(data['dailyData'] ?? []);
          final double avgPercent = data['avgAttendance'] ?? 0.0;
          final String mostAbsent = data['mostAbsent'] ?? 'None';
          final int totalStudents = data['totalStudents'] ?? 0;
          
          final double yInterval = 25.0; // Y-axis will show 0, 25, 50, 75, 100

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Text(
                  widget.className,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Weekly Attendance Performance',
                  style: TextStyle(
                    fontSize: 15,
                    color: subTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 32),
                
                // Average Ring Card
                _buildGlassCard(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 100,
                        height: 100,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: avgPercent,
                              strokeWidth: 10,
                              backgroundColor: isDark ? Colors.white12 : Colors.black12,
                              color: const Color(0xFF3B82F6),
                              strokeCap: StrokeCap.round,
                            ),
                            Center(
                              child: Text(
                                '${(avgPercent * 100).toInt()}%',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().scale(delay: 200.ms, duration: 600.ms, curve: Curves.easeOutBack),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Average Attendance',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'The overall attendance health of your class this week.',
                              style: TextStyle(
                                fontSize: 14,
                                color: subTextColor,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Interactive Line Chart (Stock Market Style)
                _buildGlassCard(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Attendance Trend',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 40),
                      SizedBox(
                        height: 220,
                        child: dailyData.isEmpty ? Center(child: Text('No data yet', style: TextStyle(color: subTextColor))) : LineChart(
                          LineChartData(
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: yInterval,
                              getDrawingHorizontalLine: (value) {
                                return FlLine(
                                  color: isDark ? Colors.white12 : Colors.black12,
                                  strokeWidth: 1,
                                );
                              },
                            ),
                            titlesData: FlTitlesData(
                              show: true,
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 30,
                                  interval: 1,
                                  getTitlesWidget: (value, meta) {
                                    if (value.toInt() >= 0 && value.toInt() < dailyData.length) {
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 10.0),
                                        child: Text(
                                          dailyData[value.toInt()]['dayName'],
                                          style: TextStyle(
                                            color: subTextColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      );
                                    }
                                    return const Text('');
                                  },
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: yInterval,
                                  reservedSize: 28,
                                  getTitlesWidget: (value, meta) {
                                    if (value % yInterval == 0 && value <= 100) {
                                      return Text(
                                        '${value.toInt()}%',
                                        style: TextStyle(
                                          color: subTextColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                        textAlign: TextAlign.center,
                                      );
                                    }
                                    return const Text('');
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            minX: 0,
                            maxX: (dailyData.length - 1).toDouble(),
                            minY: 0,
                            maxY: 110, // max is 100%, added padding to top
                            lineBarsData: [
                              LineChartBarData(
                                spots: dailyData.asMap().entries.map((e) {
                                  double percent = totalStudents > 0 
                                      ? ((e.value['present'] as int) / totalStudents) * 100 
                                      : 0.0;
                                  return FlSpot(e.key.toDouble(), percent);
                                }).toList(),
                                isCurved: true,
                                preventCurveOverShooting: true,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
                                ),
                                barWidth: 4,
                                isStrokeCapRound: true,
                                dotData: FlDotData(
                                  show: true,
                                  getDotPainter: (spot, percent, barData, index) {
                                    return FlDotCirclePainter(
                                      radius: 4,
                                      color: const Color(0xFF2563EB),
                                      strokeWidth: 2,
                                      strokeColor: isDark ? Colors.white : Colors.white,
                                    );
                                  },
                                ),
                                belowBarData: BarAreaData(
                                  show: true,
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFF2563EB).withOpacity(0.3),
                                      const Color(0xFF2563EB).withOpacity(0.0),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                            ],
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                fitInsideHorizontally: true,
                                fitInsideVertically: true,
                                getTooltipColor: (touchedSpot) => isDark ? const Color(0xFF1E293B) : Colors.black87,
                                getTooltipItems: (touchedSpots) {
                                  return touchedSpots.map((LineBarSpot touchedSpot) {
                                    final dataIndex = touchedSpot.x.toInt();
                                    final present = dailyData[dataIndex]['present'];
                                    final absent = dailyData[dataIndex]['absent'];
                                    final date = dailyData[dataIndex]['date'];
                                    
                                    return LineTooltipItem(
                                      '$date\n',
                                      const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                      children: [
                                        TextSpan(
                                          text: 'Present: $present\n',
                                          style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold),
                                        ),
                                        TextSpan(
                                          text: 'Absent: $absent',
                                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    );
                                  }).toList();
                                },
                              ),
                              handleBuiltInTouches: true,
                            ),
                          ),
                        ),
                      ).animate().scaleY(delay: 300.ms, duration: 600.ms, curve: Curves.easeOutBack, alignment: Alignment.bottomCenter),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Most Absent Alert
                _buildGlassCard(
                  cardColor: const Color(0xFFEF4444).withOpacity(isDark ? 0.15 : 0.1),
                  borderColor: const Color(0xFFEF4444).withOpacity(0.3),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 28),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Attention Required',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? Colors.red[200] : Colors.red[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              mostAbsent != 'N/A' ? '$mostAbsent has the most absences' : 'No absences this week!',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 80),
              ].animate(interval: 100.ms).fade(duration: 600.ms).slideY(begin: 0.1, end: 0),
            ),
          );
        }
      ),
    );
  }

  Widget _buildGlassCard({required Widget child, required Color cardColor, required Color borderColor}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 24,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
