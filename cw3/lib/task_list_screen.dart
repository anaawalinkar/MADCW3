import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class Task {
  String name;
  bool isCompleted;
  Priority priority;
  String id;

  Task({
    required this.name,
    required this.priority,
    this.isCompleted = false,
  }) : id = DateTime.now().millisecondsSinceEpoch.toString();

  Task.fromJson(Map<String, dynamic> json)
      : name = json['name'],
        isCompleted = json['isCompleted'],
        priority = Priority.values.firstWhere(
          (e) => e.toString() == 'Priority.${json['priority']}',
          orElse: () => Priority.medium,
        ),
        id = json['id'];

  Map<String, dynamic> toJson() => {
        'name': name,
        'isCompleted': isCompleted,
        'priority': priority.toString().split('.').last,
        'id': id,
      };
}

enum Priority { low, medium, high }

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final List<Task> _tasks = [];
  final TextEditingController _taskController = TextEditingController();
  Priority _selectedPriority = Priority.medium;
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _loadTheme();
  }

  // Load tasks from shared preferences
  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = prefs.getStringList('tasks');
    if (tasksJson != null) {
      setState(() {
        _tasks.clear();
        for (final taskJson in tasksJson) {
          final taskMap = json.decode(taskJson);
          _tasks.add(Task.fromJson(taskMap));
        }
        _sortTasks();
      });
    }
  }

  // Save tasks to shared preferences
  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = _tasks.map((task) => json.encode(task.toJson())).toList();
    await prefs.setStringList('tasks', tasksJson);
  }

  // Load theme preference
  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    });
  }

  // Save theme preference
  Future<void> _saveTheme(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isDark);
  }

  // Sort tasks by priority (High -> Medium -> Low)
  void _sortTasks() {
    _tasks.sort((a, b) {
      final priorityOrder = {Priority.high: 0, Priority.medium: 1, Priority.low: 2};
      return priorityOrder[a.priority]!.compareTo(priorityOrder[b.priority]!);
    });
  }

  // Add new task
  void _addTask() {
    final taskName = _taskController.text.trim();
    if (taskName.isEmpty) return;

    setState(() {
      _tasks.add(
        Task(
          name: taskName,
          priority: _selectedPriority,
        ),
      );
      _sortTasks();
      _saveTasks();
      _taskController.clear();
      _selectedPriority = Priority.medium;
    });
  }

  // Toggle task completion
  void _toggleTaskCompletion(int index) {
    setState(() {
      _tasks[index].isCompleted = !_tasks[index].isCompleted;
      _saveTasks();
    });
  }

  // Delete task
  void _deleteTask(int index) {
    setState(() {
      _tasks.removeAt(index);
      _saveTasks();
    });
  }

  // Update task priority
  void _updateTaskPriority(int index, Priority newPriority) {
    setState(() {
      _tasks[index].priority = newPriority;
      _sortTasks();
      _saveTasks();
    });
  }

  // Toggle theme
  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
      _saveTheme(_isDarkMode);
    });
  }

  // Get priority color
  Color _getPriorityColor(Priority priority) {
    switch (priority) {
      case Priority.high:
        return Colors.red;
      case Priority.medium:
        return Colors.orange;
      case Priority.low:
        return Colors.green;
    }
  }

  // Get priority text
  String _getPriorityText(Priority priority) {
    switch (priority) {
      case Priority.high:
        return 'High';
      case Priority.medium:
        return 'Medium';
      case Priority.low:
        return 'Low';
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Task Manager'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            IconButton(
              icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),
              onPressed: _toggleTheme,
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Task input section
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _taskController,
                      decoration: const InputDecoration(
                        hintText: 'Enter a new task',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _addTask(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Priority dropdown
                  DropdownButton<Priority>(
                    value: _selectedPriority,
                    onChanged: (Priority? newValue) {
                      setState(() {
                        _selectedPriority = newValue!;
                      });
                    },
                    items: Priority.values.map((Priority priority) {
                      return DropdownMenuItem<Priority>(
                        value: priority,
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _getPriorityColor(priority),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(_getPriorityText(priority)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addTask,
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Task list
              Expanded(
                child: _tasks.isEmpty
                    ? const Center(
                        child: Text(
                          'No tasks yet. Add a new task!',
                          style: TextStyle(fontSize: 18),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _tasks.length,
                        itemBuilder: (context, index) {
                          final task = _tasks[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: Checkbox(
                                value: task.isCompleted,
                                onChanged: (_) => _toggleTaskCompletion(index),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      task.name,
                                      style: TextStyle(
                                        decoration: task.isCompleted
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                        color: task.isCompleted
                                            ? Colors.grey
                                            : null,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Priority display and changer
                                  DropdownButton<Priority>(
                                    value: task.priority,
                                    onChanged: (Priority? newValue) {
                                      if (newValue != null) {
                                        _updateTaskPriority(index, newValue);
                                      }
                                    },
                                    items: Priority.values.map((Priority priority) {
                                      return DropdownMenuItem<Priority>(
                                        value: priority,
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: _getPriorityColor(priority),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              _getPriorityText(priority),
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteTask(index),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }
}