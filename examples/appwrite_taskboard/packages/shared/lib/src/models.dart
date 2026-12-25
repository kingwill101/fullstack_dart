/// Minimal user profile returned by Appwrite and by `GET /api/me`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
  );

  final String id;
  final String name;
  final String email;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email};

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.id == id &&
      other.name == name &&
      other.email == email;

  @override
  int get hashCode => Object.hash(id, name, email);

  @override
  String toString() => 'UserProfile(id: $id, name: $name, email: $email)';
}

/// A task row from the Appwrite `tasks` table.
class Task {
  const Task({
    required this.id,
    required this.title,
    this.completed = false,
    this.projectId,
  });

  factory Task.fromJson(Map<String, dynamic> json) => Task(
    id: json['\$id'] as String,
    title: json['title'] as String,
    completed: json['completed'] as bool? ?? false,
    projectId: json['projectId'] as String?,
  );

  final String id;
  final String title;
  final bool completed;
  final String? projectId;

  Map<String, dynamic> toJson() => {
    '\$id': id,
    'title': title,
    'completed': completed,
    if (projectId != null) 'projectId': projectId,
  };

  @override
  bool operator ==(Object other) =>
      other is Task &&
      other.id == id &&
      other.title == title &&
      other.completed == completed &&
      other.projectId == projectId;

  @override
  int get hashCode => Object.hash(id, title, completed, projectId);

  @override
  String toString() =>
      'Task(id: $id, title: $title, completed: $completed, projectId: $projectId)';
}
