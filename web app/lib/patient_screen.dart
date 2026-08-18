import 'package:flutter/material.dart';
import 'package:project_final_strok/patientDetailScreen.dart';
import 'widgets.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'models.dart';
import 'predict_screen.dart';

class PatientsScreen extends StatefulWidget {
  final String token;
  const PatientsScreen({super.key, required this.token});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  List<Patient> _patients = [];
  List<Patient> _filtered = [];
  bool    _loading = true;
  String? _error;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final pts = await ApiService.getPatients(widget.token);
      if (mounted) {
        setState(() {
          _patients = pts;
          _filtered = pts;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _patients = []; _filtered = []; });
    } catch (e) {
      if (mounted) setState(() { _error = 'تعذّر التحميل: $e'; _patients = []; _filtered = []; });
    }
    if (mounted) setState(() => _loading = false);
  }

  void _search(String q) {
    setState(() {
      _filtered = q.isEmpty
          ? _patients
          : _patients.where((p) => p.fullName.toLowerCase().contains(q.toLowerCase())).toList();
    });
  }

  void _openDetail(Patient p) {
    Navigator.pushNamed(
      context,
      PatientDetailScreen.routeName,
      arguments: {'token': widget.token, 'patient_id': p.id},
    ).then((_) => _load());
  }

  void _runPrediction(Patient p) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            title: Text('Run Prediction — ${p.fullName}'),
            backgroundColor: AppColors.surface,
          ),
          body: PredictScreen(token: widget.token, initialPatientId: p.id),
        ),
      ),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Toolbar — responsive
              isWide
                  ? Row(children: [
                Text('${_filtered.length} patients',
                    style: const TextStyle(color: AppColors.text2, fontSize: 13)),
                const Spacer(),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _search,
                    style: const TextStyle(fontSize: 13, color: AppColors.text),
                    decoration: const InputDecoration(
                      hintText: 'Search patients...',
                      prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.text3),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _showAddDialog,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Patient'),
                ),
              ])
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: _search,
                    style: const TextStyle(fontSize: 13, color: AppColors.text),
                    decoration: const InputDecoration(
                      hintText: 'Search patients...',
                      prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.text3),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Text('${_filtered.length} patients',
                        style: const TextStyle(color: AppColors.text2, fontSize: 13)),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _showAddDialog,
                      icon: const Icon(Icons.add_rounded, size: 14),
                      label: const Text('Add Patient', style: TextStyle(fontSize: 12)),
                    ),
                  ]),
                ],
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 16),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_error!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 13))),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                    : _filtered.isEmpty
                    ? const Center(
                  child: EmptyState(
                      message: 'No patients found',
                      icon: Icons.person_off_rounded),
                )
                    : AppCard(
                  padding: EdgeInsets.zero,
                  child: isWide
                      ? _buildTable()
                      : _buildCardList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── WIDE: Table ───────────────────────────────────────────────
  Widget _buildTable() {
    return Column(
      children: [
        _buildHeader(),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            itemCount: _filtered.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) => _buildRow(_filtered[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.surface2,
      child: Row(
        children: ['Patient', 'Age', 'Sex', 'ID', 'Registered', 'Actions']
            .asMap()
            .entries
            .map((e) => Expanded(
          flex: e.key == 0 ? 3 : e.key == 4 ? 2 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(e.value.toUpperCase(),
                style: const TextStyle(fontSize: 10, color: AppColors.text2,
                    fontWeight: FontWeight.w700, letterSpacing: 0.8)),
          ),
        ))
            .toList(),
      ),
    );
  }

  Widget _buildRow(Patient p) {
    return InkWell(
      onTap: () => _openDetail(p),
      hoverColor: AppColors.surface2,
      child: Row(children: [
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              PatientAvatar(p.initials),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w500,
                            fontSize: 13, color: AppColors.text),
                        overflow: TextOverflow.ellipsis),
                    Text('ID #${p.id}',
                        style: const TextStyle(fontSize: 11, color: AppColors.text2)),
                  ],
                ),
              ),
            ]),
          ),
        ),
        Expanded(child: _cell('${p.age}')),
        Expanded(child: _cell(p.sex)),
        Expanded(child: _cell('#${p.id}', muted: true)),
        Expanded(flex: 2, child: _cell(p.createdAt, small: true, muted: true)),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: OutlinedButton(
              onPressed: () => _runPrediction(p),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.accent),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: const Text('Predict'),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _cell(String t, {bool small = false, bool muted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Text(t,
          style: TextStyle(
              fontSize: small ? 11 : 13,
              color: muted ? AppColors.text2 : AppColors.text)),
    );
  }

  // ── NARROW: Card List ─────────────────────────────────────────
  Widget _buildCardList() {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = _filtered[i];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: InkWell(
            onTap: () => _openDetail(p),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                PatientAvatar(p.initials, size: 40),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.fullName,
                        style: const TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w600, color: AppColors.text)),
                    const SizedBox(height: 3),
                    Text('${p.age} y  •  ${p.sex}  •  #${p.id}',
                        style: const TextStyle(fontSize: 11, color: AppColors.text2)),
                  ],
                )),
                OutlinedButton(
                  onPressed: () => _runPrediction(p),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    foregroundColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.accent),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  child: const Text('Predict'),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final ageCtrl  = TextEditingController();
    String sex    = 'Male';
    bool   saving = false;
    String? err;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border)),
          child: SizedBox(
            width: 400,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Add New Patient',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    style: const TextStyle(color: AppColors.text),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ageCtrl,
                    decoration: const InputDecoration(labelText: 'Age'),
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.text),
                  ),
                  const SizedBox(height: 12),
                  const Text('Sex',
                      style: TextStyle(color: AppColors.text2, fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Male', 'Female'].map((s) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ToggleButton(
                          label: s, selected: sex == s,
                          onTap: () => setSt(() => sex = s)),
                    )).toList(),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 14),
                    Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saving ? null : () async {
                          final name = nameCtrl.text.trim();
                          final age  = int.tryParse(ageCtrl.text.trim()) ?? 0;
                          if (name.isEmpty || age <= 0) {
                            setSt(() => err = 'الاسم والعمر مطلوبان');
                            return;
                          }
                          setSt(() { saving = true; err = null; });
                          try {
                            await ApiService.createPatient(
                              fullName: name, age: age, sex: sex, token: widget.token,
                            );
                            if (mounted) { Navigator.pop(ctx); _load(); }
                          } on ApiException catch (e) {
                            setSt(() { saving = false; err = e.message; });
                          } catch (e) {
                            setSt(() { saving = false; err = 'حدث خطأ: $e'; });
                          }
                        },
                        child: saving
                            ? const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Create Patient'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: saving ? null : () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text2,
                          side: const BorderSide(color: AppColors.border2)),
                      child: const Text('Cancel'),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
