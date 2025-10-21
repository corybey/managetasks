import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(const TaskApp());
}

class TaskApp extends StatefulWidget {
  const TaskApp({super.key});

  @override
  State<TaskApp> createState() => _TaskAppState();
}

//Dark mode toggle added
class _TaskAppState extends State<TaskApp> {
  bool _isDarkMode = false;

  void toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      theme: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: TaskListScreen(onToggleTheme: toggleTheme, isDarkMode: _isDarkMode),
    );
  }
}

class Task {
  String name;
  bool isCompleted;
  String priority; // "Low", "Medium", "High"

  Task({required this.name, this.isCompleted = false, this.priority = "Low"});

  Map<String, dynamic> toJson() => {
    'name': name,
    'isCompleted': isCompleted,
    'priority': priority,
  };

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      name: json['name'],
      isCompleted: json['isCompleted'],
      priority: json['priority'],
    );
  }
}

//Task list screen with persistent storage
class TaskListScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const TaskListScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _taskController = TextEditingController();
  String _selectedPriority = "Low";
  List<Task> _tasks = [];

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  // Load saved tasks
  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('tasks');
    if (saved != null) {
      final List decoded = jsonDecode(saved);
      setState(() {
        _tasks = decoded.map((t) => Task.fromJson(t)).toList();
      });
    }
  }

  // Save tasks
  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_tasks.map((t) => t.toJson()).toList());
    await prefs.setString('tasks', encoded);
  }

  // Add a new task
  void _addTask() {
    if (_taskController.text.isEmpty) return;
    setState(() {
      _tasks.add(Task(name: _taskController.text, priority: _selectedPriority));
      _sortTasks();
      _taskController.clear();
      _saveTasks();
    });
  }

  // Toggle complete
  void _toggleTask(Task task) {
    setState(() {
      task.isCompleted = !task.isCompleted;
      _saveTasks();
    });
  }

  // Delete task
  void _deleteTask(Task task) {
    setState(() {
      _tasks.remove(task);
      _saveTasks();
    });
  }

  // Change priority
  void _changePriority(Task task, String newPriority) {
    setState(() {
      task.priority = newPriority;
      _sortTasks();
      _saveTasks();
    });
  }

  // Sort by priority: High > Medium > Low
  void _sortTasks() {
    _tasks.sort((a, b) {
      int p(String val) {
        switch (val) {
          case "High":
            return 3;
          case "Medium":
            return 2;
          default:
            return 1;
        }
      }

      return p(b.priority).compareTo(p(a.priority));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Manager'),
        actions: [
          //dark mode button
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Input Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _taskController,
                    decoration: const InputDecoration(labelText: 'Enter task'),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedPriority,
                  items: const [
                    DropdownMenuItem(value: "Low", child: Text("Low")),
                    DropdownMenuItem(value: "Medium", child: Text("Medium")),
                    DropdownMenuItem(value: "High", child: Text("High")),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedPriority = value!);
                  },
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _addTask, child: const Text('Add')),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _tasks.length,
                itemBuilder: (context, index) {
                  final task = _tasks[index];
                  return Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: task.isCompleted,
                        onChanged: (_) => _toggleTask(task),
                      ),
                      title: Text(
                        task.name,
                        style: TextStyle(
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Row(
                        children: [
                          Text("Priority: ${task.priority}"),
                          const SizedBox(width: 8),
                          DropdownButton<String>(
                            value: task.priority,
                            items: const [
                              DropdownMenuItem(
                                value: "Low",
                                child: Text("Low"),
                              ),
                              DropdownMenuItem(
                                value: "Medium",
                                child: Text("Medium"),
                              ),
                              DropdownMenuItem(
                                value: "High",
                                child: Text("High"),
                              ),
                            ],
                            onChanged: (value) => _changePriority(task, value!),
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteTask(task),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
