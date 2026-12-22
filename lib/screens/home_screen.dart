import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  final CollectionReference tasksCollection =
  FirebaseFirestore.instance.collection('tasks');

  String get userId => FirebaseAuth.instance.currentUser!.uid;

  // Add or edit a task
  Future<void> showTaskDialog({DocumentSnapshot? task}) async {
    final isEditing = task != null;
    final data = task?.data() as Map<String, dynamic>?;

    final titleController =
    TextEditingController(text: data?['title'] ?? '');
    final descriptionController =
    TextEditingController(text: data?['description'] ?? '');

    DateTime selectedDate = data?['dueDate'] != null
        ? (data!['dueDate'] as Timestamp).toDate()
        : DateTime.now();

    bool completed = data?['completed'] ?? false;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                isEditing ? 'Update Task' : 'Add New Task',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: 'Task Name',
                          prefixIcon: const Icon(Icons.task_alt),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter the task name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Description',
                          prefixIcon: const Icon(Icons.description),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.calendar_month,
                          color: Colors.green,
                        ),
                        title: const Text('Due Date'),
                        subtitle: Text(
                          '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                        ),
                        trailing: const Icon(Icons.edit_calendar),
                        onTap: () async {
                          final pickedDate = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );

                          if (pickedDate != null) {
                            setDialogState(() {
                              selectedDate = pickedDate;
                            });
                          }
                        },
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Completed'),
                        activeColor: Colors.green,
                        value: completed,
                        onChanged: (value) {
                          setDialogState(() {
                            completed = value ?? false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),

                TextButton(

                  onPressed: () {
                    setDialogState(() {
                      formKey.currentState?.reset();
                      titleController.clear();
                      descriptionController.clear();
                      selectedDate = DateTime.now();
                      completed = false;
                    });
                  },
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: darkText,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final Map<String, dynamic> taskData = {
                      'title': titleController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'dueDate': Timestamp.fromDate(selectedDate),
                      'completed': completed,
                      'ownerId': userId,
                    };

                    try {
            if (isEditing) {
            await tasksCollection.doc(task.id).update(taskData);
            } else {
            taskData['createdAt'] =
            FieldValue.serverTimestamp();
            await tasksCollection.add(taskData);
            }

                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);

                      if (!mounted) return;
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing
                                ? 'Task updated successfully!'
                                : 'Task added successfully!',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } on FirebaseException catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Error: ${e.message}'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  // Delete a task
  Future<void> deleteTask(String taskId) async {
    try {
      await tasksCollection.doc(taskId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.message}')),
      );
    }
  }
  // Change task status
  Future<void> toggleTask(String taskId, bool completed) async {
    try {
      await tasksCollection.doc(taskId).update({
        'completed': completed,
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.message}')),
      );
    }
  }

  String formatDate(dynamic value) {
    if (value == null) return 'No date';

    final date = (value as Timestamp).toDate();
    return '${date.day}/${date.month}/${date.year}';
  }

  void calculateCompletionRate(List<DocumentSnapshot> tasks) {
    if (tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tasks available to calculate.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final int totalTasks = tasks.length;

    final int completedTasks = tasks
        .where((task) => task['completed'] == true)
        .length;

    final double completionRate =
        (completedTasks / totalTasks) * 100;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Task Completion Rate'),
        content: Text(
          'Total Tasks: $totalTasks\n'
              'Completed Tasks: $completedTasks\n'
              'Completion Rate: ${completionRate.toStringAsFixed(1)}%',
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
  // Display the task report
  Future<void> showReport(List<DocumentSnapshot> tasks) async {
    final totalTasks = tasks.length;

    final completedTasks = tasks.where((task) {
      final data = task.data() as Map<String, dynamic>;
      return data['completed'] == true;
    }).length;

    final pendingTasks = totalTasks - completedTasks;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: backgroundGray,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(Icons.assessment, color: Colors.green, size: 28),
              SizedBox(width: 10),
              Text(
                'Tasks Report',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  reportCard(
                    'Total Tasks',
                    totalTasks.toString(),
                    Icons.menu_book_rounded,
                    purpleCard,
                  ),
                  const SizedBox(height: 10),
                  reportCard(
                    'Completed Tasks',
                    completedTasks.toString(),
                    Icons.check_circle,
                    pinkCard,
                  ),
                  const SizedBox(height: 10),
                  reportCard(
                    'Pending Tasks',
                    pendingTasks.toString(),
                    Icons.pending_actions,
                    blueCard,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Task Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (tasks.isEmpty)
                    const Text(
                      'No tasks available in the report.',
                      style: TextStyle(color: Colors.black54),
                    )
                  else
                    ...tasks.map((task) {
                      final data =
                      task.data() as Map<String, dynamic>;

                      final isCompleted = data['completed'] == true;

                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['title'] ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Due Date: ${formatDate(data['dueDate'])}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              isCompleted ? 'Completed' : 'Pending',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCompleted
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget reportCard(
      String title,
      String number,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, size: 30, color: darkText),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: darkText,
              ),
            ),
          ),
          Text(
            number,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGray,
      appBar: AppBar(
        backgroundColor: backgroundGray,
        elevation: 0,
        toolbarHeight: 75,
        title: const Text(
          'StudyFlow',
          style: TextStyle(
            color: darkText,
            fontSize: 29,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: CircleAvatar(
              radius: 23,
              backgroundColor: pinkCard,
              child: const Icon(
                Icons.person,
                color: darkText,
                size: 27,
              ),
            ),
          ),
        ],
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: tasksCollection
            .where('ownerId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Something went wrong. Please try again.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final List<DocumentSnapshot> tasks =
          snapshot.data!.docs.toList();

          tasks.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;

            final aDate = (aData['dueDate'] as Timestamp).toDate();
            final bDate = (bData['dueDate'] as Timestamp).toDate();

            return aDate.compareTo(bDate);
          });

          final totalTasks = tasks.length;

          final completedTasks = tasks.where((task) {
            final data = task.data() as Map<String, dynamic>;
            return data['completed'] == true;
          }).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hello, Student! 👋',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Let's make today productive!",
                  style: TextStyle(
                    fontSize: 17,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 28),

                Row(
                  children: [
                    Expanded(
                      child: buildCard(
                        totalTasks.toString().padLeft(2, '0'),
                        'Total Tasks',
                        Icons.menu_book_rounded,
                        purpleCard,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: buildCard(
                        completedTasks.toString().padLeft(2, '0'),
                        'Completed',
                        Icons.check_circle_rounded,
                        pinkCard,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                const Text(
                  'My Tasks',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 15),

                if (tasks.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No tasks yet!',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Add your first task to get started.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  )
                else
                  ...tasks.map((task) {
                    final data = task.data() as Map<String, dynamic>;
                    final isCompleted = data['completed'] == true;

                    return buildTask(
                      task: task,
                      title: data['title'] ?? '',
                      description: data['description'] ?? '',
                      date: formatDate(data['dueDate']),
                      completed: isCompleted,
                    );
                  }),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 62,
                  child: ElevatedButton.icon(
                    onPressed: () => showTaskDialog(),
                    icon: const Icon(
                      Icons.add_circle_outline,
                      size: 25,
                    ),
                    label: const Text(
                      'Add New Task',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      foregroundColor: darkText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: OutlinedButton.icon(
                    onPressed: () => showReport(tasks),
                    icon: const Icon(Icons.assessment_outlined),
                    label: const Text(
                      'View Report',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkText,
                      side: const BorderSide(
                        color: Color(0xFF329B60),
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton.icon(
                    onPressed: () => calculateCompletionRate(tasks),
                    icon: const Icon(Icons.calculate_outlined),
                    label: const Text(
                      'Calculate',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purpleCard,
                      foregroundColor: darkText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),

      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF329B60),
        unselectedItemColor: Colors.grey,
        selectedFontSize: 14,
        unselectedFontSize: 13,
        iconSize: 27,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.task_alt_rounded),
            label: 'Tasks',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget buildCard(
      String number,
      String title,
      IconData icon,
      Color color,
      ) {
    return Container(
      height: 155,
      padding: const EdgeInsets.all(19),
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
          Icon(icon, size: 31, color: darkText),
          const SizedBox(height: 12),
          Text(
            number,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTask({
    required DocumentSnapshot task,
    required String title,
    required String description,
    required String date,
    required bool completed,
  }) {
    final color = completed ? Colors.green : blueCard;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Checkbox(
            value: completed,
            activeColor: Colors.green,
            onChanged: (value) {
              toggleTask(task.id, value ?? false);
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: darkText,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 13,
                      color: color,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      date,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      completed ? 'Completed' : 'Pending',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: completed ? Colors.green : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                showTaskDialog(task: task);
              } else if (value == 'delete') {
                deleteTask(task.id);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 19),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red, size: 19),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


