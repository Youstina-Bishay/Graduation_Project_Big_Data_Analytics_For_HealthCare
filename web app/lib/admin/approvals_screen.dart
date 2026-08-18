import 'package:flutter/material.dart';

import '../api_service.dart';
import 'admin_shell.dart';
import 'api_service.dart' hide ApiException;
import 'doctor.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  DoctorRegistration? _selectedDoctor;

  bool _isLoading = true;
  String? _loadError;
  List<DoctorRegistration> _pending = [];

  // Per-doctor in-flight action (approve/reject), keyed by doctor id.
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final raw = await ApiServiceAdmin.instance.fetchPendingDoctors();
      final doctors = raw
          .whereType<Map<String, dynamic>>()
          .map(DoctorRegistration.fromJson)
          .toList();
      if (!mounted) return;
      setState(() {
        _pending = doctors;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e is ApiException ? e.message : 'Failed to load pending requests';
        _isLoading = false;
      });
    }
  }

  Future<void> _approve(DoctorRegistration doc) async {
    setState(() => _busyIds.add(doc.id));
    try {
      await ApiServiceAdmin.instance.approveDoctor(doc.id);
      if (!mounted) return;
      setState(() {
        _pending.removeWhere((d) => d.id == doc.id);
        _busyIds.remove(doc.id);
        if (_selectedDoctor?.id == doc.id) _selectedDoctor = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${doc.name} has been approved', style: const TextStyle(fontFamily: 'Cairo')),
        backgroundColor: AppColorsAdmin.success,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyIds.remove(doc.id));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          e is ApiException ? e.message : 'Failed to approve doctor',
          style: const TextStyle(fontFamily: 'Cairo'),
        ),
        backgroundColor: AppColorsAdmin.danger,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _reject(DoctorRegistration doc) async {
    setState(() => _busyIds.add(doc.id));
    try {
      await ApiServiceAdmin.instance.rejectDoctor(doc.id);
      if (!mounted) return;
      setState(() {
        _pending.removeWhere((d) => d.id == doc.id);
        _busyIds.remove(doc.id);
        if (_selectedDoctor?.id == doc.id) _selectedDoctor = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${doc.name} has been rejected', style: const TextStyle(fontFamily: 'Cairo')),
        backgroundColor: AppColorsAdmin.danger,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyIds.remove(doc.id));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          e is ApiException ? e.message : 'Failed to reject doctor',
          style: const TextStyle(fontFamily: 'Cairo'),
        ),
        backgroundColor: AppColorsAdmin.danger,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBar(title: 'Registrations'),
        Expanded(
          child: Row(
            children: [
              _selectedDoctor != null
                  ? SizedBox(width: 380, child: _buildListPanel())
                  : Expanded(child: _buildListPanel()),
              if (_selectedDoctor != null) ...[
                Container(width: 1, color: AppColorsAdmin.border),
                Expanded(child: _buildDetailPanel(_selectedDoctor!)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListPanel() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColorsAdmin.bgCard,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Text('Pending requests', style: TextStyle(
                fontFamily: 'Cairo', fontWeight: FontWeight.w700, fontSize: 14,
                color: AppColorsAdmin.textPrimary,
              )),
              const SizedBox(width: 8),
              if (!_isLoading)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColorsAdmin.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${_pending.length}', style: const TextStyle(
                    fontFamily: 'Cairo', fontWeight: FontWeight.w700, fontSize: 12,
                    color: AppColorsAdmin.warning,
                  )),
                ),
              const Spacer(),
              IconButton(
                onPressed: _isLoading ? null : _loadPending,
                icon: const Icon(Icons.refresh_rounded, size: 18, color: AppColorsAdmin.textSecondary),
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),
        Expanded(child: _buildListBody()),
      ],
    );
  }

  Widget _buildListBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColorsAdmin.primary));
    }
    if (_loadError != null) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 48, color: AppColorsAdmin.danger),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(_loadError!, textAlign: TextAlign.center, style: const TextStyle(
              color: AppColorsAdmin.textSecondary, fontFamily: 'Cairo',
            )),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _loadPending,
            child: const Text('Retry', style: TextStyle(color: AppColorsAdmin.primary, fontFamily: 'Cairo')),
          ),
        ],
      ));
    }
    return _DoctorList(
      doctors: _pending,
      onTap: (d) => setState(() => _selectedDoctor = d),
      selected: _selectedDoctor,
    );
  }

  Widget _buildDetailPanel(DoctorRegistration doc) {
    final isBusy = _busyIds.contains(doc.id);
    return Container(
      color: AppColorsAdmin.bgDeep,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('Doctor Details', style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700,
                fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary,
              )),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _selectedDoctor = null),
                child: Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    color: AppColorsAdmin.bgCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColorsAdmin.border),
                  ),
                  child: const Icon(Icons.close, size: 15, color: AppColorsAdmin.textSecondary),
                ),
              ),
            ]),
            const SizedBox(height: 20),

            // Profile card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColorsAdmin.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColorsAdmin.border),
              ),
              child: Column(children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColorsAdmin.primary, AppColorsAdmin.secondary],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(child: Text(doc.avatarInitials, style: const TextStyle(
                    fontSize: 20, color: Colors.white, fontFamily: 'Cairo', fontWeight: FontWeight.w700,
                  ))),
                ),
                const SizedBox(height: 10),
                Text(doc.name, style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700,
                  fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary,
                )),
                const SizedBox(height: 6),
                _StatusBadge(status: doc.status),
                const SizedBox(height: 16),
                Divider(color: AppColorsAdmin.border),
                const SizedBox(height: 10),
                if (doc.hospital.isNotEmpty)
                  _InfoRow(icon: Icons.local_hospital_rounded, label: 'Hospital',    value: doc.hospital),
                if (doc.licenseNumber.isNotEmpty)
                  _InfoRow(icon: Icons.badge_rounded,          label: 'License No.', value: doc.licenseNumber),
                if (doc.email.isNotEmpty)
                  _InfoRow(icon: Icons.email_rounded,          label: 'Email',       value: doc.email),
                if (doc.phone.isNotEmpty)
                  _InfoRow(icon: Icons.phone_rounded,          label: 'Phone',       value: doc.phone),
                if (doc.registeredAt != null)
                  _InfoRow(icon: Icons.access_time_rounded,    label: 'Registered',  value: _formatDate(doc.registeredAt!)),
              ]),
            ),

            // Action buttons
            if (doc.status == DoctorStatus.pending) ...[
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : () => _showRejectDialog(doc),
                    icon: const Icon(Icons.cancel_outlined, color: AppColorsAdmin.danger, size: 18),
                    label: const Text('Reject', style: TextStyle(
                      color: AppColorsAdmin.danger, fontFamily: 'Cairo', fontWeight: FontWeight.w600,
                    )),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColorsAdmin.danger),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isBusy ? null : () => _approve(doc),
                    icon: isBusy
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                    label: const Text('Approve', style: TextStyle(
                      color: Colors.white, fontFamily: 'Cairo', fontWeight: FontWeight.w600,
                    )),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColorsAdmin.success,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  void _showRejectDialog(DoctorRegistration doc) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColorsAdmin.bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Reject Request', style: TextStyle(fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Are you sure you want to reject ${doc.name}\'s request?', style: const TextStyle(fontFamily: 'Cairo', color: AppColorsAdmin.textSecondary)),
              const SizedBox(height: 12),
              TextField(
                maxLines: 3,
                style: const TextStyle(fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Reason for rejection (optional)',
                  hintStyle: const TextStyle(fontFamily: 'Cairo', color: AppColorsAdmin.textMuted),
                  filled: true,
                  fillColor: AppColorsAdmin.bgDeep,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColorsAdmin.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColorsAdmin.border),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(fontFamily: 'Cairo', color: AppColorsAdmin.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () { Navigator.pop(ctx); _reject(doc); },
              style: ElevatedButton.styleFrom(backgroundColor: AppColorsAdmin.danger, elevation: 0),
              child: const Text('Confirm Rejection', style: TextStyle(color: Colors.white, fontFamily: 'Cairo')),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24)   return '${diff.inHours} hours ago';
    return '${diff.inDays} days ago';
  }
}

// ─── Doctor list widget ─────────────────────────────────────

class _DoctorList extends StatelessWidget {
  final List<DoctorRegistration> doctors;
  final Function(DoctorRegistration) onTap;
  final DoctorRegistration? selected;
  const _DoctorList({required this.doctors, required this.onTap, this.selected});

  @override
  Widget build(BuildContext context) {
    if (doctors.isEmpty) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_rounded, size: 60, color: AppColorsAdmin.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          const Text('No requests found', style: TextStyle(color: AppColorsAdmin.textMuted, fontFamily: 'Cairo')),
        ],
      ));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: doctors.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final doc = doctors[i];
        final isSelected = selected?.id == doc.id;
        return Material(
          color: isSelected ? AppColorsAdmin.navActive : AppColorsAdmin.bgCard,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onTap(doc),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColorsAdmin.primary.withOpacity(0.5) : AppColorsAdmin.border,
                ),
              ),
              child: Row(children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isSelected
                          ? [AppColorsAdmin.primary, AppColorsAdmin.secondary]
                          : [AppColorsAdmin.primary.withOpacity(0.3), AppColorsAdmin.secondary.withOpacity(0.3)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text(doc.avatarInitials, style: TextStyle(
                    fontSize: 13,
                    color: isSelected ? Colors.white : AppColorsAdmin.primary,
                    fontFamily: 'Cairo', fontWeight: FontWeight.w700,
                  ))),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(doc.name, style: TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13,
                  fontFamily: 'Cairo',
                  color: isSelected ? AppColorsAdmin.textPrimary : AppColorsAdmin.textSecondary,
                ))),
                if (doc.status == DoctorStatus.pending)
                  Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: AppColorsAdmin.warning, shape: BoxShape.circle),
                  ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

// ─── Shared sub-widgets ─────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final DoctorStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      DoctorStatus.pending  => ('Pending',  AppColorsAdmin.warning),
      DoctorStatus.approved => ('Approved', AppColorsAdmin.success),
      DoctorStatus.rejected => ('Rejected', AppColorsAdmin.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label, style: TextStyle(
        color: color, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'Cairo',
      )),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(icon, size: 15, color: AppColorsAdmin.primary),
        const SizedBox(width: 10),
        Text('$label: ', style: const TextStyle(
          color: AppColorsAdmin.textMuted, fontSize: 12, fontFamily: 'Cairo',
        )),
        Expanded(child: Text(value, style: const TextStyle(
          fontWeight: FontWeight.w500, fontSize: 12,
          fontFamily: 'Cairo', color: AppColorsAdmin.textSecondary,
        ))),
      ]),
    );
  }
}
