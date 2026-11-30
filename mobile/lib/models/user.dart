class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.authProvider,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String? authProvider;

  bool get isStaff => role == 'STAFF' || role == 'ADMIN';
  bool get isGuest => role == 'GUEST';
  bool get isAdmin => role == 'ADMIN';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'S';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['userId'] ?? json['guestId'] ?? '')
        .toString();
    final name =
        (json['name'] ??
                [json['firstName'], json['lastName']]
                    .where((part) => part != null && part.toString().isNotEmpty)
                    .join(' '))
            .toString();
    return AppUser(
      id: id,
      name: name.isEmpty ? 'Santo guest' : name,
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'GUEST').toString(),
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      authProvider: json['authProvider'] as String?,
    );
  }
}
