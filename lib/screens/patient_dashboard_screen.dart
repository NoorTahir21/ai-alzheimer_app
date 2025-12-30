// lib/screens/patient_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import 'face_recognition_screen.dart'; // Add this import

class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  String _filter = 'all';

  List<DocumentSnapshot> _filterReminders(List<DocumentSnapshot> reminders) {
    final now = DateTime.now();
    
    return reminders.where((reminder) {
      final data = reminder.data() as Map<String, dynamic>;
      final scheduleTime = data['scheduleTime'] != null
          ? (data['scheduleTime'] as Timestamp).toDate()
          : null;
      
      if (scheduleTime == null) return false;
      
      switch (_filter) {
        case 'today':
          return scheduleTime.day == now.day &&
                 scheduleTime.month == now.month &&
                 scheduleTime.year == now.year;
        case 'upcoming':
          return scheduleTime.isAfter(now);
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _markAsCompleted(DocumentSnapshot reminder) async {
    try {
      await reminder.reference.update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });
      
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('✓ Reminder marked as completed'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      
      print('✅ Reminder marked as completed: ${reminder.id}');
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
      
      print('❌ Error marking reminder as completed: $e');
    }
  }

  Future<void> _handleLogout() async {
    print('🔴 Logout button pressed'); // Debug
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () {
              print('❌ Logout cancelled');
              Navigator.pop(context, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              print('✅ Logout confirmed');
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    
    print('🔵 Confirm result: $confirm');
    
    if (confirm == true) {
      try {
        print('🔄 Signing out...');
        await FirebaseAuth.instance.signOut();
        print('✅ Signed out successfully');
        
        if (!mounted) {
          print('❌ Widget not mounted');
          return;
        }
        
        print('🚀 Navigating to login...');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
        print('✅ Navigation complete');
      } catch (e) {
        print('❌ Logout error: $e');
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("My Reminders", style: TextStyle(fontSize: 20)),
            Text("Stay on track with your schedule", style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: Column(
        children: [
          // Face Recognition Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FaceRecognitionScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade400, Colors.purple.shade600],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.face_retouching_natural,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Who is this person?',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Tap to identify',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Filter Chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            color: Colors.white,
            child: Row(
              children: [
                const Icon(Icons.filter_list, color: Colors.grey),
                const SizedBox(width: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', 'all'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Today', 'today'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Upcoming', 'upcoming'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Reminders List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('reminders')
                  .where('patientId', isEqualTo: uid)
                  .orderBy('scheduleTime', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => setState(() {}),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allReminders = snapshot.data!.docs;
                final filteredReminders = _filterReminders(allReminders);

                if (filteredReminders.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _filter == 'all' 
                              ? "No reminders yet"
                              : _filter == 'today'
                                  ? "No reminders for today"
                                  : "No upcoming reminders",
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Your caregiver will add reminders for you",
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12.0),
                  itemCount: filteredReminders.length,
                  itemBuilder: (context, index) {
                    final reminder = filteredReminders[index];
                    final data = reminder.data() as Map<String, dynamic>;
                    
                    final scheduleTime = data['scheduleTime'] != null
                        ? (data['scheduleTime'] as Timestamp).toDate()
                        : null;
                    
                    final timeString = scheduleTime != null
                        ? '${scheduleTime.hour.toString().padLeft(2, '0')}:${scheduleTime.minute.toString().padLeft(2, '0')}'
                        : 'Not set';
                    
                    final dateString = scheduleTime != null
                        ? '${scheduleTime.day}/${scheduleTime.month}/${scheduleTime.year}'
                        : '';

                    final now = DateTime.now();
                    final isCompleted = data['status'] == 'completed';
                    final isPast = scheduleTime != null && scheduleTime.isBefore(now) && !isCompleted;
                    final isUpcoming = scheduleTime != null && scheduleTime.isAfter(now);
                    final isToday = scheduleTime != null && 
                        scheduleTime.day == now.day &&
                        scheduleTime.month == now.month &&
                        scheduleTime.year == now.year;
                    final isSoon = scheduleTime != null && 
                        scheduleTime.difference(now).inMinutes < 60 &&
                        isUpcoming;

                    Color cardColor = Colors.white;
                    Color accentColor = Colors.blue;
                    
                    if (isCompleted) {
                      cardColor = Colors.green.shade50;
                      accentColor = Colors.green;
                    } else if (isSoon) {
                      cardColor = Colors.orange.shade50;
                      accentColor = Colors.orange;
                    } else if (isPast) {
                      cardColor = Colors.red.shade50;
                      accentColor = Colors.red;
                    } else if (isToday) {
                      cardColor = Colors.blue.shade50;
                      accentColor = Colors.blue;
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      elevation: isCompleted ? 1 : 3,
                      color: cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSoon ? Colors.orange.shade300 : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: InkWell(
                        onTap: isCompleted ? null : () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Row(
                                children: [
                                  Icon(Icons.info_outline, color: accentColor),
                                  const SizedBox(width: 8),
                                  const Text('Reminder Details'),
                                ],
                              ),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['title'] ?? 'No title',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(data['description'] ?? 'No description'),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Icon(Icons.access_time, size: 18, color: Colors.grey.shade600),
                                      const SizedBox(width: 8),
                                      Text('$timeString on $dateString'),
                                    ],
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Close'),
                                ),
                                if (!isCompleted && !isPast)
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _markAsCompleted(reminder);
                                    },
                                    child: const Text('Mark Complete'),
                                  ),
                              ],
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: accentColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      isCompleted 
                                          ? Icons.check_circle
                                          : isSoon
                                              ? Icons.notifications_active
                                              : Icons.notifications,
                                      color: accentColor,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          data['title'] ?? 'No title',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                            decoration: isCompleted 
                                                ? TextDecoration.lineThrough 
                                                : null,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.access_time,
                                              size: 16,
                                              color: accentColor,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              timeString,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: accentColor,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isToday && !isCompleted)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade700,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'TODAY',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                data['description'] ?? 'No description',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    dateString,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCompleted
                                          ? Colors.green.shade100
                                          : isPast
                                              ? Colors.red.shade100
                                              : isSoon
                                                  ? Colors.orange.shade100
                                                  : Colors.blue.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      isCompleted
                                          ? 'Completed'
                                          : isPast
                                              ? 'Missed'
                                              : isSoon
                                                  ? 'Soon'
                                                  : 'Pending',
                                      style: TextStyle(
                                        color: isCompleted
                                            ? Colors.green.shade900
                                            : isPast
                                                ? Colors.red.shade900
                                                : isSoon
                                                    ? Colors.orange.shade900
                                                    : Colors.blue.shade900,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (!isCompleted && !isPast) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _markAsCompleted(reminder),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: accentColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(Icons.check_circle_outline),
                                    label: const Text('Mark as Complete'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filter = value;
        });
      },
      backgroundColor: Colors.white,
      selectedColor: Colors.blue.shade700,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? Colors.blue.shade700 : Colors.grey.shade300,
        ),
      ),
    );
  }
}