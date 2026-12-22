import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_colors.dart';
import 'settings_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}
class _AdminScreenState extends State<AdminScreen> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .snapshots(),
      builder: (context, usersSnapshot) {
        if (usersSnapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Error loading students')),
          );
        }

        if (!usersSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final studentsCount = usersSnapshot.data!.docs.length;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('tasks')
              .snapshots(),
          builder: (context, tasksSnapshot) {
            if (tasksSnapshot.hasError) {
              return const Scaffold(
                body: Center(child: Text('Error loading tasks')),
              );
            }

            if (!tasksSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final tasks = tasksSnapshot.data!.docs;
            final totalTasks = tasks.length;

            final completedTasks = tasks.where((task) {
              return task.data()['completed'] == true;
            }).length;

            final pendingTasks = totalTasks - completedTasks;

            return Scaffold(
              backgroundColor: backgroundGray,
              appBar: AppBar(
                backgroundColor: backgroundGray,
                elevation: 0,
                title: const Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    color: darkText,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                actions: const [
                  Padding(
                    padding: EdgeInsets.only(right: 15),
                    child: CircleAvatar(
                      backgroundColor: pinkCard,
                      child: Icon(
                        Icons.admin_panel_settings,
                        color: darkText,
                      ),
                    ),
                  ),
                ],
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Welcome, Admin! 👋',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Manage your StudyFlow platform.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 25),

                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                      childAspectRatio: 1.15,
                      children: [
                        buildAdminCard(
                          studentsCount.toString(),
                          'Students',
                          Icons.people_alt_rounded,
                          purpleCard,
                        ),
                        buildAdminCard(
                          totalTasks.toString(),
                          'Total Tasks',
                          Icons.assignment_rounded,
                          blueCard,
                        ),
                        buildAdminCard(
                          pendingTasks.toString(),
                          'Pending Tasks',
                          Icons.pending_actions_rounded,
                          pinkCard,
                        ),
                        buildAdminCard(
                          completedTasks.toString(),
                          'Completed Tasks',
                          Icons.task_alt_rounded,
                          primaryGreen,
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    const Text(
                      'Quick Management',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 18),

                    buildManagementButton(
                      'Manage Students',
                      Icons.people_alt_rounded,
                      purpleCard,
                      onTap: () {
                        showStudentsDialog(context);
                      },
                    ),
                    const SizedBox(height: 13),

                    buildManagementButton(
                      'Manage Tasks',
                      Icons.assignment_rounded,
                      blueCard,
                      onTap: () {
                        showTasksDialog(context);
                      },
                    ),
                    const SizedBox(height: 13),

                    buildManagementButton(
                      'View Reports',
                      Icons.bar_chart_rounded,
                      pinkCard,
                      onTap: () {
                        showAdminReport(context);
                      },
                    ),
                    const SizedBox(height: 13),

                    buildManagementButton(
                      'Settings',
                      Icons.settings_rounded,
                      primaryGreen,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                            const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
  void showStudentsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registered Students'),
        content: SizedBox(
          width: 400,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('role', isEqualTo: 'student')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Error loading students');
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final students = snapshot.data!.docs;

              if (students.isEmpty) {
                return const Text('No students registered yet.');
              }

              return ListView.builder(
                shrinkWrap: true,
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final student = students[index].data();

                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person),
                    ),
                    title: Text(student['name'] ?? 'No Name'),
                    subtitle: Text(student['email'] ?? 'No Email'),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  void showTasksDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('All Tasks'),
        content: SizedBox(
          width: 400,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('tasks')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Error loading tasks');
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final tasks = snapshot.data!.docs;

              if (tasks.isEmpty) {
                return const Text('No tasks available.');
              }

              return ListView.builder(
                shrinkWrap: true,
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index].data();

                  return ListTile(
                    leading: Icon(
                      task['completed'] == true
                          ? Icons.check_circle
                          : Icons.pending_actions,
                      color: task['completed'] == true
                          ? Colors.green
                          : Colors.orange,
                    ),
                    title: Text(task['title'] ?? 'Untitled'),
                    subtitle: Text(
                      task['completed'] == true
                          ? 'Completed'
                          : 'Pending',
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  void showAdminReport(BuildContext context) {
    final usersQuery = FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'student')
        .get();

    final tasksQuery = FirebaseFirestore.instance
        .collection('tasks')
        .get();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Report'),
        content: FutureBuilder(
          future: Future.wait([usersQuery, tasksQuery]),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Error loading report');
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final students = snapshot.data![0].docs;
            final tasks = snapshot.data![1].docs;

            final completed = tasks.where(
                  (task) => task.data()['completed'] == true,
            ).length;

            final pending = tasks.length - completed;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Students: ${students.length}'),
                Text('Total Tasks: ${tasks.length}'),
                Text('Completed Tasks: $completed'),
                Text('Pending Tasks: $pending'),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  Widget buildAdminCard(
      String number,
      String title,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: darkText),
          const SizedBox(height: 12),
          Text(
            number,
            style: const TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildManagementButton(
      String title,
      IconData icon,
      Color color, {
        VoidCallback? onTap,
      }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 19,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: Icon(icon, color: darkText),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 17),
          ],
        ),
      ),
    );
  }
}
