enum DoctorStatus { pending, approved, rejected }

DoctorStatus _statusFromString(String? raw) {
  switch (raw) {
    case 'approved':
      return DoctorStatus.approved;
    case 'rejected':
      return DoctorStatus.rejected;
    default:
      return DoctorStatus.pending;
  }
}

String _initialsFrom(String name) {
  final cleaned = name.replaceAll('د.', '').trim();
  final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1);
  return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}';
}

class DoctorRegistration {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String specialty;
  final String hospital;
  final String licenseNumber;
  final String experience;
  final DateTime? registeredAt;
  DoctorStatus status;
  final String avatarInitials;

  DoctorRegistration({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    required this.hospital,
    required this.licenseNumber,
    required this.experience,
    required this.registeredAt,
    required this.status,
    required this.avatarInitials,
  });

  /// Builds a [DoctorRegistration] from the JSON shape returned by the
  /// backend (see /admin/doctors/pending/ and /admin/doctors/).
  /// Falls back gracefully since not every endpoint returns every field.
  factory DoctorRegistration.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? json['username'] ?? json['full_name'] ?? '').toString();
    DateTime? registeredAt;
    final rawDate = json['created_at'] ?? json['registered_at'] ?? json['date_joined'];
    if (rawDate != null) {
      registeredAt = DateTime.tryParse(rawDate.toString());
    }

    return DoctorRegistration(
      id: (json['id'] ?? '').toString(),
      name: name,
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      specialty: (json['specialty'] ?? json['specialization'] ?? '').toString(),
      hospital: (json['hospital'] ?? '').toString(),
      licenseNumber: (json['license_number'] ?? json['licenseNumber'] ?? '').toString(),
      experience: (json['experience'] ?? '').toString(),
      registeredAt: registeredAt,
      status: _statusFromString(json['status']?.toString()),
      avatarInitials: _initialsFrom(name),
    );
  }
}
