import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../services/task_service.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends StatelessWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          FutureBuilder<Task?>(
            future: TaskService.instance.getTask(taskId),
            builder: (context, snapshot) {
              final task = snapshot.data;
              if (task == null) {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: FutureBuilder<Task?>(
        future: TaskService.instance.getTask(taskId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final task = snapshot.data;
          if (task == null) {
            return const Center(
              child: Text('Task not found or already deleted.'),
            );
          }
          final color = task.priority == 'High'
              ? Colors.red
              : task.priority == 'Medium'
              ? Colors.orange
              : Colors.green;
          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      avatar: Icon(
                        task.isCompleted ? Icons.check_circle : Icons.schedule,
                        size: 16,
                      ),
                      label: Text(task.isCompleted ? 'Completed' : 'Pending'),
                      backgroundColor: task.isCompleted
                          ? Colors.green.shade100
                          : Colors.orange.shade100,
                    ),
                    const Spacer(),
                    Chip(
                      label: Text(task.priority),
                      backgroundColor: color.withValues(alpha: 0.15),
                      labelStyle: TextStyle(color: color),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  task.description.isEmpty
                      ? 'No description provided.'
                      : task.description,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 24),
                _info(
                  Icons.calendar_today_outlined,
                  'Due: ${DateFormat('MMM d, yyyy, h:mm a').format(task.dueDate)}',
                ),
                const SizedBox(height: 12),
                _info(
                  Icons.event_available_outlined,
                  'Created: ${DateFormat('MMM d, yyyy').format(task.createdAt)}',
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5146D8),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      await TaskService.instance.setCompleted(
                        task,
                        !task.isCompleted,
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: Text(
                      task.isCompleted
                          ? 'Mark as Pending'
                          : 'Mark as Completed',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _info(IconData icon, String text) => Row(
    children: [
      Icon(icon, color: Colors.black54, size: 19),
      const SizedBox(width: 10),
      Expanded(child: Text(text)),
    ],
  );

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete task?'),
        content: const Text('This task will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await TaskService.instance.deleteTask(taskId);
      if (context.mounted) Navigator.pop(context);
    }
  }
}
