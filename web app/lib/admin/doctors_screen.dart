import 'package:flutter/material.dart';

import '../api_service.dart';
import 'admin_shell.dart';
import 'api_service.dart' hide ApiException;
import 'doctor.dart';

class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  String _search = '';
  DoctorRegistration? _selected;

  bool _isLoading = true;
  String? _loadError;
  List<DoctorRegistration> _doctors = [];

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  Future<void> _loadDoctors() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final raw = await ApiServiceAdmin.instance.fetchAllDoctors();
      final doctors = raw
          .whereType<Map<String, dynamic>>()
          .map(DoctorRegistration.fromJson)
          .toList();
      if (!mounted) return;
      setState(() {
        _doctors = doctors;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e is ApiException ? e.message : 'Failed to load doctors';
        _isLoading = false;
      });
    }
  }

  List<DoctorRegistration> get filtered => _doctors.where((d) {
        return _search.isEmpty || d.name.contains(_search);
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBar(title: 'Doctors'),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _buildList()),
              if (_selected != null) ...[
                Container(width: 1, color: AppColorsAdmin.border),
                SizedBox(width: 360, child: _buildDetail(_selected!)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList() {
    return Column(
      children: [
        // Search bar only (no specialty filter)
        Container(
          color: AppColorsAdmin.bgCard,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                style: const TextStyle(color: AppColorsAdmin.textPrimary, fontFamily: 'Cairo', fontSize: 13),
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  hintText: 'Search by name...',
                  hintStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: AppColorsAdmin.textMuted),
                  prefixIcon: const Icon(Icons.search, size: 18, color: AppColorsAdmin.textMuted),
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
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColorsAdmin.primary),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              onPressed: _isLoading ? null : _loadDoctors,
              icon: const Icon(Icons.refresh_rounded, size: 20, color: AppColorsAdmin.textSecondary),
              tooltip: 'Refresh',
            ),
          ]),
        ),
        // Count row
        if (!_isLoading && _loadError == null)
          Container(
            color: AppColorsAdmin.bgDeep,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(children: [
              Text('${filtered.length} doctors', style: const TextStyle(
                fontSize: 12, color: AppColorsAdmin.textMuted, fontFamily: 'Cairo',
              )),
            ]),
          ),
        // Grid
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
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
            onPressed: _loadDoctors,
            child: const Text('Retry', style: TextStyle(color: AppColorsAdmin.primary, fontFamily: 'Cairo')),
          ),
        ],
      ));
    }
    if (filtered.isEmpty) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 60, color: AppColorsAdmin.textMuted.withOpacity(0.4)),
          const SizedBox(height: 12),
          const Text('No results found', style: TextStyle(color: AppColorsAdmin.textMuted, fontFamily: 'Cairo')),
        ],
      ));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 260,
        mainAxisExtent: 160,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: filtered.length,
      itemBuilder: (ctx, i) => _DoctorCard(
        doc: filtered[i],
        onTap: () => setState(() => _selected = filtered[i]),
      ),
    );
  }

  Widget _buildDetail(DoctorRegistration doc) {
    return Container(
      color: AppColorsAdmin.bgDeep,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('Doctor Profile', style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700,
                fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary,
              )),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _selected = null),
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
            const SizedBox(height: 16),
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
                  fontSize: 15, fontWeight: FontWeight.w700,
                  fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary,
                )),
                const SizedBox(height: 14),
                Divider(color: AppColorsAdmin.border),
                const SizedBox(height: 6),
                if (doc.hospital.isNotEmpty)
                  _InfoRowSmall(Icons.local_hospital_rounded, doc.hospital),
                if (doc.licenseNumber.isNotEmpty)
                  _InfoRowSmall(Icons.badge_rounded, doc.licenseNumber),
                if (doc.email.isNotEmpty)
                  _InfoRowSmall(Icons.email_rounded, doc.email),
                if (doc.phone.isNotEmpty)
                  _InfoRowSmall(Icons.phone_rounded, doc.phone),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final DoctorRegistration doc;
  final VoidCallback onTap;
  const _DoctorCard({required this.doc, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColorsAdmin.bgCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        hoverColor: AppColorsAdmin.primary.withOpacity(0.05),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColorsAdmin.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColorsAdmin.primary, AppColorsAdmin.secondary],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(child: Text(doc.avatarInitials, style: const TextStyle(
                  fontSize: 16, color: Colors.white, fontFamily: 'Cairo', fontWeight: FontWeight.w700,
                ))),
              ),
              const SizedBox(height: 10),
              Text(doc.name,
                textAlign: TextAlign.center,
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13,
                  fontFamily: 'Cairo', color: AppColorsAdmin.textPrimary,
                )),
              if (doc.hospital.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(doc.hospital,
                  textAlign: TextAlign.center,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontFamily: 'Cairo', color: AppColorsAdmin.textMuted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRowSmall extends StatelessWidget {
  final IconData icon;
  final String value;
  const _InfoRowSmall(this.icon, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(icon, size: 14, color: AppColorsAdmin.textMuted),
        const SizedBox(width: 8),
        Expanded(child: Text(value, style: const TextStyle(
          fontSize: 12, fontFamily: 'Cairo', color: AppColorsAdmin.textSecondary,
        ))),
      ]),
    );
  }
}
