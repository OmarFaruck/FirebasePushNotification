import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/task.dart';

class TaskService {
  TaskService._();
  static final TaskService instance = TaskService._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tasks {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _db.collection('users').doc(uid).collection('tasks');
  }

  Stream<List<Task>> watchTasks() {
    return _tasks
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((d) => Task.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<String> addTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required String priority,
  }) async {
    final ref = _tasks.doc();
    final task = Task(
      id: ref.id,
      title: title.trim(),
      description: description.trim(),
      dueDate: dueDate,
      priority: priority,
      isCompleted: false,
      createdAt: DateTime.now(),
    );
    await ref.set(task.toMap());
    return ref.id;
  }

  Future<void> updateTask(Task task) =>
      _tasks.doc(task.id).update(task.toMap());
  Future<void> setCompleted(Task task, bool value) =>
      _tasks.doc(task.id).update({'isCompleted': value});
  Future<void> deleteTask(String id) => _tasks.doc(id).delete();

  Future<Task?> getTask(String id) async {
    final doc = await _tasks.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return Task.fromMap(doc.id, doc.data()!);
  }
}
