import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:project_final_strok/patientDetailScreen.dart';
import 'widgets.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'models.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  INTERNAL COLORS  (used only by CtScanBeforeAfterWidget)
// ══════════════════════════════════════════════════════════════════════════════
abstract class _C {
  static const bg     = Color(0xFF0A0E1A);
  static const bg2    = Color(0xFF111827);
  static const bg3    = Color(0xFF1A2235);
  static const border = Color(0x14FFFFFF);
  static const text   = Color(0xFFF0F4FF);
  static const text2  = Color(0xFF8899BB);
  static const text3  = Color(0xFF445566);
  static const accent = Color(0xFF00E5FF);
  static const danger = Color(0xFFFF4757);
  static const warn   = Color(0xFFFFA502);
  static const ok     = Color(0xFF2ED573);
}

// ══════════════════════════════════════════════════════════════════════════════
//  SPARK  (particle burst)
// ══════════════════════════════════════════════════════════════════════════════
class _Spark {
  double x, y, vx, vy, life, maxLife, size;
  Color color;
  _Spark({
    required this.x,  required this.y,
    required this.vx, required this.vy,
    required this.life, required this.maxLife,
    required this.size, required this.color,
  });
}

// ══════════════════════════════════════════════════════════════════════════════
//  VIEW MODE
// ══════════════════════════════════════════════════════════════════════════════
enum _ViewMode { morph, slider, triple }

// ══════════════════════════════════════════════════════════════════════════════
//  PREDICT SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class PredictScreen extends StatefulWidget {
  final String token;
  final int?   initialPatientId;

  const PredictScreen({
    super.key,
    required this.token,
    this.initialPatientId,
  });

  @override
  State<PredictScreen> createState() => _PredictScreenState();
}

class _PredictScreenState extends State<PredictScreen> {
  int              _step    = 0;
  bool             _loading = false;
  PredictionResult? _result;
  final _input = PredictionInput();

  final _nameCtrl = TextEditingController();
  final _ageCtrl  = TextEditingController(text: '50');
  final _pidCtrl  = TextEditingController();

  Uint8List? _ctScanBytes;
  File?      _ctScanFile;
  String?    _ctScanName;

  // ── lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    if (widget.initialPatientId != null) {
      _input.patientId = widget.initialPatientId;
      _pidCtrl.text    = widget.initialPatientId.toString();
      _prefillFromPatient(widget.initialPatientId!);
    }
  }

  Future<void> _prefillFromPatient(int id) async {
    if (_input.patientId != null) {
      try {
        await ApiService.getPatient(_input.patientId!, widget.token);
      } on ApiException {
        final newPatient = await ApiService.createPatient(
          fullName: _input.fullName ?? 'Unknown',
          age:      _input.age,
          sex:      _input.sex,
          token:    widget.token,
        );
        _input.patientId = newPatient.id;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _pidCtrl.dispose();
    super.dispose();
  }

  // ── file picker ────────────────────────────────────────────────────────────
  Future<void> _pickCtScan() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg', 'dcm', 'dicom'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final picked = result.files.single;
      setState(() {
        _ctScanName  = picked.name;
        _ctScanBytes = picked.bytes;
        _ctScanFile  = (!kIsWeb && picked.path != null) ? File(picked.path!) : null;
      });
    } catch (e) {
      _showError('تعذّر اختيار الملف: $e');
    }
  }

  void _clearCtScan() => setState(() {
    _ctScanBytes = null;
    _ctScanFile  = null;
    _ctScanName  = null;
  });

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: AppColors.danger,
      behavior:        SnackBarBehavior.floating,
    ));
  }

  bool get _hasCtScan => _ctScanBytes != null;

  // ── root build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_result != null) return _buildResult();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        _buildStepper(),
        const SizedBox(height: 20),
        if (_step == 0) _buildStep1(),
        if (_step == 1) _buildStep2(),
        if (_step == 2) _buildStep3(),
      ]),
    );
  }

  // ── stepper ────────────────────────────────────────────────────────────────
  Widget _buildStepper() {
    final steps = ['Patient Info', 'Clinical Data', 'CT Scan'];
    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          return Expanded(
            child: Container(
              height: 1,
              color: i ~/ 2 < _step ? AppColors.ok : AppColors.border,
            ),
          );
        }
        final idx    = i ~/ 2;
        final done   = idx < _step;
        final active = idx == _step;
        return Row(children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done   ? AppColors.ok
                  : active ? AppColors.accent
                  : AppColors.surface2,
              border: Border.all(
                color: done   ? AppColors.ok
                    : active ? AppColors.accent
                    : AppColors.border2,
              ),
            ),
            child: Center(
              child: done
                  ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                  : Text('${idx + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.text2,
                  )),
            ),
          ),
          const SizedBox(width: 6),
          Text(steps[idx],
              style: TextStyle(
                fontSize:   12,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color:      active ? AppColors.text : AppColors.text2,
              )),
        ]);
      }),
    );
  }

  // ── step 1: patient info ───────────────────────────────────────────────────
  Widget _buildStep1() {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Patient Information'),
        const SizedBox(height: 4),
       // TextField(
       //   controller:   _pidCtrl,
       //   keyboardType: TextInputType.number,
       //   style:        const TextStyle(color: AppColors.text),
       //   decoration:   const InputDecoration(
       //     labelText:  'Patient ID (leave empty to create new)',
       //     prefixIcon: Icon(Icons.tag, size: 18, color: AppColors.text2),
       //   ),
       //   onChanged: (v) => _input.patientId = int.tryParse(v),
       // ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: _nameCtrl,
              style:      const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(
                labelText:  'Full Name',
                prefixIcon: Icon(Icons.person_outline, size: 18, color: AppColors.text2),
              ),
              onChanged: (v) => _input.fullName = v,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller:   _ageCtrl,
              keyboardType: TextInputType.number,
              style:        const TextStyle(color: AppColors.text),
              decoration:   const InputDecoration(
                labelText:  'Age',
                prefixIcon: Icon(Icons.cake_outlined, size: 18, color: AppColors.text2),
              ),
              onChanged: (v) => _input.age = int.tryParse(v) ?? 50,
            ),
          ),
        ]),
        const SizedBox(height: 16),
        const Text('Sex',
            style: TextStyle(color: AppColors.text2, fontSize: 12, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: ['Male', 'Female'].map((s) => Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ToggleButton(
              label:    s,
              selected: _input.sex == s,
              onTap:    () => setState(() => _input.sex = s),
            ),
          )).toList(),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _step = 1),
            icon:  const Text('Next'),
            label: const Icon(Icons.arrow_forward_rounded, size: 16),
          ),
        ),
      ]),
    );
  }

  // ── step 2: clinical data ──────────────────────────────────────────────────
  Widget _buildStep2() {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Clinical Features'),
        const SizedBox(height: 4),
        _sliderField('BMI', _input.bmi, 10, 60, (v) => _input.bmi = v, decimals: 1),
        _sliderField('Sleep Time (hours)', _input.sleeptime, 1, 24, (v) => _input.sleeptime = v),
        _sliderField('Physical Health (bad days/month)', _input.physicalhealth.toDouble(), 0, 30,
                (v) => _input.physicalhealth = v.round(), suffix: 'd'),
        _sliderField('Mental Health (bad days/month)', _input.mentalhealth.toDouble(), 0, 30,
                (v) => _input.mentalhealth = v.round(), suffix: 'd'),
        const SizedBox(height: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('General Health',
              style: TextStyle(color: AppColors.text2, fontSize: 12)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value:         _input.genhealth,
            dropdownColor: AppColors.surface2,
            style:         const TextStyle(color: AppColors.text, fontSize: 13),
            decoration:    const InputDecoration(),
            items: ['Excellent', 'Very good', 'Good', 'Fair', 'Poor']
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) => setState(() => _input.genhealth = v!),
          ),
        ]),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16, runSpacing: 14,
          children: [
            _yesNoField('Smoking',           _input.smoking,      (v) => _input.smoking      = v),
            _yesNoField('Heart Disease',     _input.heartdisease, (v) => _input.heartdisease = v),
            _yesNoField('Diabetic',          _input.diabetic,     (v) => _input.diabetic     = v),
            _yesNoField('Kidney Disease',    _input.kidneydisease,(v) => _input.kidneydisease= v),
            _yesNoField('Difficulty Walking',_input.diffwalking,  (v) => _input.diffwalking  = v),
          ],
        ),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          OutlinedButton(
            onPressed: () => setState(() => _step = 0),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text2,
              side: const BorderSide(color: AppColors.border2),
            ),
            child: const Text('Back'),
          ),
          ElevatedButton.icon(
            onPressed: () => setState(() => _step = 2),
            icon:  const Text('Next'),
            label: const Icon(Icons.arrow_forward_rounded, size: 16),
          ),
        ]),
      ]),
    );
  }

  Widget _sliderField(
      String label, double value, double min, double max, Function(double) onChanged,
      {int decimals = 0, String suffix = ''}
      ) {
    final display = decimals > 0
        ? value.toStringAsFixed(decimals)
        : '${value.toInt()}$suffix';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(label, style: const TextStyle(color: AppColors.text2, fontSize: 12)),
          const Spacer(),
          Text(display,
              style: const TextStyle(
                color: AppColors.accent, fontSize: 13,
                fontWeight: FontWeight.w600, fontFamily: 'monospace',
              )),
        ]),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor:   AppColors.accent,
            inactiveTrackColor: AppColors.surface2,
            thumbColor:         AppColors.accent,
            overlayColor:       AppColors.accent.withOpacity(0.12),
            trackHeight:        4,
          ),
          child: Slider(
            min: min, max: max,
            value: value.clamp(min, max),
            onChanged: (v) => setState(() => onChanged(v)),
          ),
        ),
      ]),
    );
  }

  Widget _yesNoField(String label, String value, Function(String) onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              color: AppColors.text2, fontSize: 12, fontWeight: FontWeight.w500)),
      const SizedBox(height: 6),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: ['Yes', 'No'].map((opt) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ToggleButton(
            label:    opt,
            selected: value == opt,
            onTap:    () => setState(() => onChanged(opt)),
          ),
        )).toList(),
      ),
    ]);
  }

  // ── step 3: CT scan ────────────────────────────────────────────────────────
  Widget _buildStep3() {
    final isImage = _ctScanName != null
        && !_ctScanName!.toLowerCase().endsWith('.dcm')
        && !_ctScanName!.toLowerCase().endsWith('.dicom');
    final sizeKb = _ctScanBytes != null
        ? (_ctScanBytes!.lengthInBytes / 1024).toStringAsFixed(1)
        : '0';

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('CT Scan Upload (Optional)'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickCtScan,
          child: Container(
            width:   double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              border: Border.all(
                color: _hasCtScan ? AppColors.ok : AppColors.border2,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
              color: AppColors.surface2,
            ),
            child: Column(children: [
              Icon(
                _hasCtScan
                    ? Icons.check_circle_outline_rounded
                    : Icons.cloud_upload_outlined,
                size:  48,
                color: _hasCtScan ? AppColors.ok : AppColors.text3,
              ),
              const SizedBox(height: 12),
              Text(
                _hasCtScan
                    ? _ctScanName ?? 'تم اختيار ملف'
                    : 'Drop CT scan here or click to browse',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.text),
              ),
              const SizedBox(height: 4),
              const Text('PNG, JPG, DICOM supported',
                  style: TextStyle(fontSize: 12, color: AppColors.text2)),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickCtScan,
                icon:  const Icon(Icons.folder_open_rounded, size: 16),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent),
                ),
                label: Text(_hasCtScan ? 'تغيير الملف' : 'Browse Files'),
              ),
              if (_hasCtScan) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _clearCtScan,
                  icon:  const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                  label: const Text('إزالة الملف',
                      style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ]),
          ),
        ),
        if (_hasCtScan) ...[
          const SizedBox(height: 12),
          Container(
            padding:    const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:        AppColors.ok.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border:       Border.all(color: AppColors.ok),
            ),
            child: Row(children: [
              const Icon(Icons.check_circle, color: AppColors.ok, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_ctScanName!,
                      style: const TextStyle(
                          color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 13)),
                  Text('$sizeKb KB — جاهز للرفع',
                      style: const TextStyle(color: AppColors.text2, fontSize: 11)),
                ],
              )),
            ]),
          ),
          if (isImage) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                _ctScanBytes!,
                height: 180, width: double.infinity, fit: BoxFit.cover,
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        Container(
          padding:    const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color:        AppColors.surface2,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(children: [
            Icon(Icons.info_outline_rounded, size: 16, color: AppColors.text2),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'If no CT scan is provided, the system uses clinical data only. '
                    'Adding a CT scan enables the fusion model for higher accuracy.',
                style: TextStyle(fontSize: 12, color: AppColors.text2),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          OutlinedButton(
            onPressed: () => setState(() => _step = 1),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text2,
              side: const BorderSide(color: AppColors.border2),
            ),
            child: const Text('Back'),
          ),
          ElevatedButton.icon(
            onPressed: _loading ? null : _runPrediction,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent2,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
            icon: _loading
                ? const SizedBox(
              width: 16, height: 16,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            )
                : const Icon(Icons.bolt_rounded, size: 18),
            label: Text(_loading ? 'Analyzing...' : 'Run Prediction'),
          ),
        ]),
      ]),
    );
  }

  // ── run prediction ─────────────────────────────────────────────────────────
  Future<void> _runPrediction() async {
    setState(() => _loading = true);
    try {
      if (_input.patientId == null) {
        final newPatient = await ApiService.createPatient(
          fullName: _input.fullName ?? 'Unknown',
          age:      _input.age,
          sex:      _input.sex,
          token:    widget.token,
        );
        _input.patientId = newPatient.id;
      }

      PredictionResult result;
      if (_ctScanBytes != null && _ctScanName != null) {
        result = await ApiService.makePredictionWithImage(
          input:       _input,
          ctScanBytes: _ctScanBytes!,
          ctScanName:  _ctScanName!,
          token:       widget.token,
        );
      } else {
        result = await ApiService.makePrediction(_input, widget.token);
      }

      setState(() { _result = result; _loading = false; });

    } on ApiException catch (e) {
      setState(() => _loading = false);
      _showError(e.message);
    } catch (e) {
      setState(() => _loading = false);
      _showError('تعذّر الاتصال بالخادم: $e');
    }
  }

  // ── result screen ──────────────────────────────────────────────────────────
  Widget _buildResult() {
    final r   = _result!;
    final img = r.imageAnalysis;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [

        // ── risk score card ────────────────────────────────────
        LayoutBuilder(builder: (ctx, constraints) {
          final scoreFontSize = (constraints.maxWidth * 0.10).clamp(36.0, 72.0);
          return Container(
            width:   double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color:        AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border:       Border.all(color: AppColors.border),
            ),
            child: Column(children: [
              const Text('FINAL RISK SCORE',
                  style: TextStyle(
                    fontSize: 10, color: AppColors.text2,
                    letterSpacing: 1.5, fontWeight: FontWeight.w700,
                  )),
              const SizedBox(height: 12),
              Text(r.finalScore.toStringAsFixed(2),
                  style: TextStyle(
                    fontSize:      scoreFontSize,
                    fontWeight:    FontWeight.w800,
                    letterSpacing: -2,
                    color:         AppColors.riskColor(r.riskLevel),
                  )),
              const SizedBox(height: 8),
              RiskBadge(r.riskLevel),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _scoreCol('Clinical Score', r.clinicalScore.toStringAsFixed(2)),
                Container(width: 1, height: 40, color: AppColors.border),
                _scoreCol('Image Score',
                    r.imageScore != null ? r.imageScore!.toStringAsFixed(2) : 'N/A'),
                Container(width: 1, height: 40, color: AppColors.border),
                _scoreCol('Patient ID', '#${r.patientId}'),
              ]),
            ]),
          );
        }),

        // ── CT scan analysis card ──────────────────────────────
        if (img != null) ...[
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding:    const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:        AppColors.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.biotech_rounded, size: 18, color: AppColors.accent),
                ),
                const SizedBox(width: 10),
                const Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CT Scan Analysis',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                    Text('AI-powered imaging analysis with Grad-CAM',
                        style: TextStyle(fontSize: 11, color: AppColors.text2)),
                  ],
                )),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color:        _strokeTypeColor(img.strokeType).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(99),
                    border:       Border.all(
                        color: _strokeTypeColor(img.strokeType).withOpacity(0.4)),
                  ),
                  child: Text(img.strokeType,
                      style: TextStyle(
                        fontSize:   11,
                        fontWeight: FontWeight.w700,
                        color:      _strokeTypeColor(img.strokeType),
                      )),
                ),
              ]),
              const SizedBox(height: 16),

              // ── Responsive: Row on wide screens, Column on narrow ──
              LayoutBuilder(builder: (ctx, c) {
                final isWide = c.maxWidth > 560;
                final gradcamImageHeight = isWide
                    ? (c.maxWidth * 0.40).clamp(180.0, 340.0)
                    : (c.maxWidth * 0.65).clamp(200.0, 200.0);

                Widget gradcamPanel = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Grad-CAM Heatmap',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.text2, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    if (img.gradcamUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          img.gradcamUrl!,
                          width: double.infinity,
                          height: gradcamImageHeight,
                          fit: BoxFit.contain,
                          loadingBuilder: (_, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              height: gradcamImageHeight,
                              decoration: BoxDecoration(
                                color:        AppColors.surface2,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.accent, strokeWidth: 2),
                              ),
                            );
                          },
                          errorBuilder: (_, __, ___) => Container(
                            height: gradcamImageHeight,
                            decoration: BoxDecoration(
                              color:        AppColors.surface2,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.broken_image_outlined,
                                    size: 32, color: AppColors.text3),
                                SizedBox(height: 8),
                                Text('Image unavailable',
                                    style: TextStyle(color: AppColors.text2, fontSize: 12)),
                              ],
                            )),
                          ),
                        ),
                      )
                    else
                      Container(
                        height: gradcamImageHeight,
                        decoration: BoxDecoration(
                          color:        AppColors.surface2,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.image_not_supported_outlined,
                                size: 32, color: AppColors.text3),
                            SizedBox(height: 8),
                            Text('No heatmap\n(Normal scan)',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.text2, fontSize: 12)),
                          ],
                        )),
                      ),
                  ],
                );

                Widget probPanel = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Class Probabilities',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.text2, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 12),
                    Container(
                      padding:    const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _strokeTypeColor(img.strokeType).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _strokeTypeColor(img.strokeType).withOpacity(0.2)),
                      ),
                      child: Column(children: [
                        Text('${img.confidence.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize:   28,
                              fontWeight: FontWeight.w800,
                              color:      _strokeTypeColor(img.strokeType),
                              fontFamily: 'monospace',
                            )),
                        const Text('Confidence',
                            style: TextStyle(fontSize: 10, color: AppColors.text2)),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    ...img.probabilities.entries.map((e) => _probBar(e.key, e.value)),
                  ],
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: gradcamPanel),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: probPanel),
                    ],
                  );
                } else {
                  return Column(children: [
                    gradcamPanel,
                    const SizedBox(height: 16),
                    probPanel,
                  ]);
                }
              }),

              if (r.fusionNote.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding:    const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:        AppColors.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: [
                    const Icon(Icons.merge_type_rounded, size: 14, color: AppColors.text2),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(r.fusionNote,
                          style: const TextStyle(fontSize: 11, color: AppColors.text2)),
                    ),
                  ]),
                ),
              ],
            ]),
          ),
        ],

        // ── before / after widget ──────────────────────────────
        if (img != null && _ctScanBytes != null && img.gradcamUrl != null) ...[
          const SizedBox(height: 16),
          CtScanBeforeAfterWidget(
            originalBytes: _ctScanBytes!,
            gradcamUrl:    img.gradcamUrl!,
            strokeType:    img.strokeType,
            confidence:    img.confidence,
            clinicalScore: r.clinicalScore,
            imageScore:    r.imageScore ?? 0.0,
            finalScore:    r.finalScore,
            probabilities: img.probabilities,
          ),
        ],

        // ── contributing factors + recommendation ──────────────
        const SizedBox(height: 16),
        LayoutBuilder(builder: (ctx, c) {
          final isWide = c.maxWidth > 560;
          final factorsCard = AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Contributing Factors',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
              const SizedBox(height: 14),
              if (r.contributingFactors.isEmpty)
                const Text('No significant risk factors identified.',
                    style: TextStyle(color: AppColors.text2, fontSize: 13)),
              ...r.contributingFactors.map((f) => Container(
                margin:  const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color:        AppColors.surface2,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(children: [
                  Container(
                    width: 6, height: 6,
                    decoration: const BoxDecoration(
                        color: AppColors.warn, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(f,
                      style: const TextStyle(fontSize: 13, color: AppColors.text))),
                ]),
              )),
            ]),
          );
          final recommendCard = AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Recommendation',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
              const SizedBox(height: 14),
              Text(r.recommendation,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.text2, height: 1.6)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    PatientDetailScreen.routeName,
                    arguments: {'token': widget.token, 'patient_id': r.patientId},
                  ),
                  child: const Text('View Patient'),
                )),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _result      = null;
                    _step        = 0;
                    _ctScanBytes = null;
                    _ctScanFile  = null;
                    _ctScanName  = null;
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text2,
                    side: const BorderSide(color: AppColors.border2),
                  ),
                  child: const Text('New Prediction'),
                ),
              ]),
            ]),
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: factorsCard),
                const SizedBox(width: 16),
                Expanded(child: recommendCard),
              ],
            );
          } else {
            return Column(children: [
              factorsCard,
              const SizedBox(height: 16),
              recommendCard,
            ]);
          }
        }),

      ]),
    );
  }

  // ── helpers ────────────────────────────────────────────────────────────────
  Widget _probBar(String label, double pct) {
    final color = label == 'Hemorrhagic' ? AppColors.danger
        : label == 'Ischemic'    ? AppColors.warn
        : AppColors.ok;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.text2)),
          Text('${pct.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600,
                color: color, fontFamily: 'monospace',
              )),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value:            (pct / 100).clamp(0.0, 1.0),
            minHeight:        6,
            backgroundColor:  AppColors.surface2,
            valueColor:       AlwaysStoppedAnimation(color),
          ),
        ),
      ]),
    );
  }

  Color _strokeTypeColor(String type) => switch (type) {
    'Hemorrhagic' => AppColors.danger,
    'Ischemic'    => AppColors.warn,
    'Normal'      => AppColors.ok,
    _             => AppColors.text2,
  };

  Widget _scoreCol(String label, String value) {
    return Column(children: [
      Text(label,
          style: const TextStyle(
              fontSize: 11, color: AppColors.text2, fontWeight: FontWeight.w500)),
      const SizedBox(height: 6),
      Text(value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
            fontFamily: 'monospace',
          )),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  CT SCAN BEFORE / AFTER WIDGET
// ══════════════════════════════════════════════════════════════════════════════
class CtScanBeforeAfterWidget extends StatefulWidget {
  final Uint8List           originalBytes;
  final String              gradcamUrl;
  final String              strokeType;
  final double              confidence;
  final double              clinicalScore;
  final double              imageScore;
  final double              finalScore;
  final Map<String, double> probabilities;

  const CtScanBeforeAfterWidget({
    super.key,
    required this.originalBytes,
    required this.gradcamUrl,
    required this.strokeType,
    required this.confidence,
    this.clinicalScore = 0.81,
    this.imageScore    = 0.87,
    this.finalScore    = 0.83,
    this.probabilities = const {
      'Hemorrhagic': 78.3,
      'Ischemic'   : 15.4,
      'Normal'     : 6.3,
    },
  });

  @override
  State<CtScanBeforeAfterWidget> createState() => _CtScanBeforeAfterWidgetState();
}

class _CtScanBeforeAfterWidgetState extends State<CtScanBeforeAfterWidget>
    with TickerProviderStateMixin {

  late AnimationController _morphCtrl;
  late Animation<double>   _morphAnim;
  late AnimationController _glowCtrl;
  late Animation<double>   _glowAnim;
  late AnimationController _particleCtrl;
  late AnimationController _entranceCtrl;
  late Animation<double>   _entranceAnim;
  late AnimationController _scanCtrl;
  late Animation<double>   _scanAnim;
  late AnimationController _borderRotCtrl;

  _ViewMode          _mode         = _ViewMode.morph;
  double             _sliderX      = 0.5;
  final List<_Spark> _sparks       = [];
  bool               _morphForward = true;

  Color get _accent => switch (widget.strokeType) {
    'Hemorrhagic' => _C.danger,
    'Ischemic'    => _C.warn,
    _             => _C.ok,
  };

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _entranceAnim = CurvedAnimation(
        parent: _entranceCtrl, curve: Curves.easeOutCubic);

    _morphCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200));
    _morphAnim = CurvedAnimation(
        parent: _morphCtrl, curve: Curves.easeInOut);
    _morphCtrl.addStatusListener(_onMorphStatus);

    _glowCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _glowAnim = Tween<double>(begin: 0.2, end: 1.0).animate(
        CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
    _glowCtrl.repeat(reverse: true);

    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2));
    _scanAnim = CurvedAnimation(parent: _scanCtrl, curve: Curves.linear);
    _scanCtrl.repeat();

    _borderRotCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4));
    _borderRotCtrl.repeat();

    _particleCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 60))
      ..repeat();
    _particleCtrl.addListener(_tickParticles);

    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      _entranceCtrl.forward().then((_) {
        if (mounted) _morphCtrl.forward();
      });
    });
  }

  void _onMorphStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) {
      setState(() => _morphForward = false);
      Future.delayed(const Duration(milliseconds: 20), () {
        if (mounted) _morphCtrl.reverse();
      });
    } else if (s == AnimationStatus.dismissed) {
      setState(() => _morphForward = true);
      Future.delayed(const Duration(milliseconds: 10), () {
        if (mounted) _morphCtrl.forward();
      });
    }
  }

  void _tickParticles() {
    if (_sparks.isEmpty || !mounted) return;
    const dt = 0.016;
    setState(() {
      for (final s in _sparks) {
        s.x    += s.vx * dt / 300;
        s.y    += s.vy * dt / 300;
        s.vy   += 120  * dt;
        s.life -= dt   / s.maxLife;
      }
      _sparks.removeWhere((s) => s.life <= 0);
    });
  }

  @override
  void dispose() {
    _morphCtrl.dispose();
    _glowCtrl.dispose();
    _particleCtrl.dispose();
    _entranceCtrl.dispose();
    _scanCtrl.dispose();
    _borderRotCtrl.dispose();
    super.dispose();
  }

  // ── root ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _entranceAnim,
      builder: (_, child) => Opacity(
        opacity: _entranceAnim.value,
        child:   Transform.translate(
          offset: Offset(0, (1 - _entranceAnim.value) * 24),
          child:  child,
        ),
      ),
      child: _buildCard(),
    );
  }

  Widget _buildCard() {
    return AnimatedBuilder(
      animation: Listenable.merge([_glowAnim, _borderRotCtrl]),
      builder: (_, child) {
        final glow = _glowAnim.value;
        final rot  = _borderRotCtrl.value * math.pi * 2;
        return Container(
          decoration: BoxDecoration(
            color:        _C.bg,
            borderRadius: BorderRadius.circular(20),
            border:       Border.all(
              color: _accent.withOpacity(0.12 + glow * 0.18),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color:       _accent.withOpacity(glow * 0.12),
                blurRadius:  32 + glow * 16,
                spreadRadius: -4,
              ),
            ],
          ),
          child: Stack(children: [
            Positioned.fill(child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: CustomPaint(
                  painter: _RotatingBorderPainter(
                    angle:   rot,
                    color:   _accent,
                    opacity: glow * 0.06,
                  ),
                ),
              ),
            )),
            child!,
          ]),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize:       MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            const SizedBox(height: 14),
            _buildModeTabs(),
            const SizedBox(height: 14),
            _buildViewArea(),
            const SizedBox(height: 14),
            _buildStatsRow(),
            const SizedBox(height: 8),
            _buildProgressBar(),
            const SizedBox(height: 14),
            _buildProbBars(),
            const SizedBox(height: 12),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ── header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(children: [
      AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, __) => Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color:        _accent.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
            border:       Border.all(color: _accent.withOpacity(0.30)),
            boxShadow: [
              BoxShadow(
                color:      _accent.withOpacity(_glowAnim.value * 0.25),
                blurRadius: 14,
              ),
            ],
          ),
          child: Icon(Icons.compare_rounded, size: 18, color: _accent),
        ),
      ),
      const SizedBox(width: 12),
      const Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CT Scan  ·  Before / After',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: _C.text)),
          Text('AI Grad-CAM analysis · Fusion model',
              style: TextStyle(fontSize: 11, color: _C.text2)),
        ],
      )),
      AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, __) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color:        _accent.withOpacity(0.10),
            borderRadius: BorderRadius.circular(99),
            border:       Border.all(color: _accent.withOpacity(0.40)),
            boxShadow: [
              BoxShadow(
                color:      _accent.withOpacity(_glowAnim.value * 0.30),
                blurRadius: 10,
              ),
            ],
          ),
          child: Text(widget.strokeType,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: _accent)),
        ),
      ),
    ]);
  }

  // ── mode tabs ──────────────────────────────────────────────────────────────
  Widget _buildModeTabs() {
    final tabs = [
      (Icons.auto_awesome_rounded,   'Auto Morph',  _ViewMode.morph),
      (Icons.compare_arrows_rounded, 'Slider',      _ViewMode.slider),
      (Icons.grid_view_rounded,      'Triple View', _ViewMode.triple),
    ];
    return Container(
      padding:    const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color:        _C.bg2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: tabs.map((t) {
        final sel = _mode == t.$3;
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _mode = t.$3),
          child: AnimatedContainer(
            duration:   const Duration(milliseconds: 220),
            curve:      Curves.easeOutCubic,
            padding:    const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color:        sel ? _C.bg3 : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border:       sel ? Border.all(color: _accent.withOpacity(0.25)) : null,
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(t.$1, size: 13, color: sel ? _accent : _C.text3),
              const SizedBox(width: 5),
              Text(t.$2,
                  style: TextStyle(
                    fontSize:   11,
                    color:      sel ? _accent : _C.text3,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                  )),
            ]),
          ),
        ));
      }).toList()),
    );
  }

  // ── view area ──────────────────────────────────────────────────────────────
  Widget _buildViewArea() => switch (_mode) {
    _ViewMode.morph  => _buildMorphView(),
    _ViewMode.slider => _buildSliderView(),
    _ViewMode.triple => _buildTripleView(),
  };

  // ── morph view ─────────────────────────────────────────────────────────────
  Widget _buildMorphView() {
    return LayoutBuilder(builder: (ctx, constraints) {
      // Clamp the image size: not too big on laptop, not too small on mobile
      final size = constraints.maxWidth.clamp(200.0, 480.0);
      return Center(
        child: SizedBox(
          width: size,
          height: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(fit: StackFit.expand, children: [
              // before
              AnimatedBuilder(
                animation: _morphAnim,
                builder: (_, __) => Opacity(
                  opacity: (1.0 - _morphAnim.value).clamp(0.0, 1.0),
                  child:   Image.memory(widget.originalBytes, fit: BoxFit.cover),
                ),
              ),
              // after
              AnimatedBuilder(
                animation: _morphAnim,
                builder: (_, __) => Opacity(
                  opacity: _morphAnim.value.clamp(0.0, 1.0),
                  child: Image.network(
                    widget.gradcamUrl, fit: BoxFit.cover,
                    loadingBuilder: (_, child, p) =>
                    p == null ? child : _loadingPlaceholder(p),
                    errorBuilder: (_, __, ___) => _errorPlaceholder(),
                  ),
                ),
              ),
              // vignette
              const DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000), Colors.transparent,
                    Colors.transparent, Color(0x88000000),
                  ],
                ),
              )),
              // scan line
              AnimatedBuilder(
                animation: _scanAnim,
                builder: (_, __) => CustomPaint(
                  painter: _ScanLinePainter(
                      progress: _scanAnim.value, color: _accent),
                ),
              ),
              // sparks
              if (_sparks.isNotEmpty)
                CustomPaint(painter: _SparkPainter(sparks: _sparks, color: _accent)),
              // glow border
              AnimatedBuilder(
                animation: _glowAnim,
                builder: (_, __) => IgnorePointer(child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _accent.withOpacity(_glowAnim.value * 0.65),
                      width: 2,
                    ),
                  ),
                )),
              ),
              // BEFORE label
              AnimatedBuilder(
                animation: _morphAnim,
                builder: (_, __) => Positioned(
                  top: 10, left: 10,
                  child: Opacity(
                    opacity: (1 - _morphAnim.value).clamp(0.0, 1.0),
                    child:   _labelBadge('BEFORE', 'Original CT Scan',
                        _C.text2, Colors.white.withOpacity(0.15)),
                  ),
                ),
              ),
              // AFTER label
              AnimatedBuilder(
                animation: _morphAnim,
                builder: (_, __) => Positioned(
                  top: 10, left: 10,
                  child: Opacity(
                    opacity: _morphAnim.value.clamp(0.0, 1.0),
                    child:   _labelBadge('AFTER', 'Grad-CAM Heatmap',
                        _accent, _accent.withOpacity(0.4)),
                  ),
                ),
              ),
              // confidence badge
              Positioned(
                bottom: 10, right: 10,
                child: _buildConfidenceBadge(),
              ),
              // "Grad-CAM Active" overlay
              AnimatedBuilder(
                animation: _morphAnim,
                builder: (_, __) {
                  final v = (_morphAnim.value * 2 - 1).clamp(0.0, 1.0);
                  if (v < 0.05) return const SizedBox.shrink();
                  return Positioned(
                    bottom: 10, left: 10,
                    child: Opacity(
                      opacity: v,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color:        Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(6),
                          border:       Border.all(color: _accent.withOpacity(0.4)),
                        ),
                        child: Text('Grad-CAM Active',
                            style: TextStyle(
                                fontSize: 10, color: _accent, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  );
                },
              ),
            ]),
          ),
        ),
      );
    });
  }

  // ── slider view ────────────────────────────────────────────────────────────
  Widget _buildSliderView() {
    return LayoutBuilder(builder: (ctx, constraints) {
      final size = constraints.maxWidth.clamp(200.0, 480.0);
      return Center(
        child: SizedBox(
          width: size,
          height: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: LayoutBuilder(builder: (_, c) {
              final w = c.maxWidth;
              return GestureDetector(
                onHorizontalDragUpdate: (d) => setState(() {
                  _sliderX = (_sliderX + d.delta.dx / w).clamp(0.02, 0.98);
                }),
                onTapDown: (d) => setState(() {
                  _sliderX = (d.localPosition.dx / w).clamp(0.02, 0.98);
                }),
                child: Stack(fit: StackFit.expand, children: [
                  // left: before
                  ClipRect(
                    clipper: _SideClipper(right: false, fraction: _sliderX),
                    child:   Image.memory(widget.originalBytes, fit: BoxFit.cover),
                  ),
                  // right: after
                  ClipRect(
                    clipper: _SideClipper(right: true, fraction: _sliderX),
                    child: Image.network(
                      widget.gradcamUrl, fit: BoxFit.cover,
                      loadingBuilder: (_, child, p) =>
                      p == null ? child : _loadingPlaceholder(p),
                      errorBuilder: (_, __, ___) => _errorPlaceholder(),
                    ),
                  ),
                  // divider line
                  Positioned(
                    left: _sliderX * w - 1,
                    top: 0, bottom: 0, width: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.white.withOpacity(0.8), blurRadius: 12)],
                      ),
                    ),
                  ),
                  // handle
                  Positioned(
                    left: _sliderX * w - 18,
                    top:  c.maxHeight / 2 - 18,
                    child: AnimatedBuilder(
                      animation: _glowAnim,
                      builder: (_, __) => Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color:      Colors.white.withOpacity(0.4 + _glowAnim.value * 0.3),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(Icons.compare_arrows_rounded,
                              size: 18, color: Colors.black),
                        ),
                      ),
                    ),
                  ),
                  // labels
                  Positioned(top: 12, left: 12,
                      child: _labelBadge('BEFORE', 'Original CT Scan',
                          _C.text2, Colors.white.withOpacity(0.15))),
                  Positioned(top: 12, right: 12,
                      child: _labelBadge('AFTER', 'Grad-CAM Heatmap',
                          _accent, _accent.withOpacity(0.35))),
                ]),
              );
            }),
          ),
        ),
      );
    });
  }

  // ── triple view ────────────────────────────────────────────────────────────
  Widget _buildTripleView() {
    return Row(children: [
      Expanded(child: _triplePanel(
        child:       Image.memory(widget.originalBytes, fit: BoxFit.cover),
        label:       'Original',  sublabel: 'CT scan',
        color:       _C.text2,   borderColor: Colors.white.withOpacity(0.15),
      )),
      const SizedBox(width: 6),
      Expanded(child: _triplePanel(
        child: Image.network(
          widget.gradcamUrl, fit: BoxFit.cover,
          loadingBuilder: (_, c, p) => p == null ? c : _loadingPlaceholder(p),
          errorBuilder:   (_, __, ___) => _errorPlaceholder(),
        ),
        label:       'Grad-CAM', sublabel: 'AI heatmap',
        color:       _accent,   borderColor: _accent.withOpacity(0.40),
      )),
      const SizedBox(width: 6),
      Expanded(child: _triplePanel(
        child: Stack(fit: StackFit.expand, children: [
          Image.memory(widget.originalBytes, fit: BoxFit.cover),
          Opacity(
            opacity: 0.60,
            child: Image.network(
              widget.gradcamUrl, fit: BoxFit.cover,
              loadingBuilder: (_, c, p) => p == null ? c : _loadingPlaceholder(p),
              errorBuilder:   (_, __, ___) => _errorPlaceholder(),
            ),
          ),
        ]),
        label:       'Fusion',   sublabel: 'Combined',
        color:       _C.warn,   borderColor: _C.warn.withOpacity(0.40),
      )),
    ]);
  }

  Widget _triplePanel({
    required Widget child,
    required String label,
    required String sublabel,
    required Color  color,
    required Color  borderColor,
  }) {
    // Responsive height for triple panel — clamp to sensible range
    return LayoutBuilder(builder: (ctx, c) {
      final h = (c.maxWidth * 1.1).clamp(350.0, 350.0);
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: h,
          child: Stack(fit: StackFit.passthrough, children: [
            child,
            const DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0x55000000), Colors.transparent, Color(0x66000000)],
                stops: [0, 0.4, 1],
              ),
            )),
            Positioned(
              top: 8, left: 8, right: 8,
              child: _labelBadge(label, sublabel, color, borderColor),
            ),
          ]),
        ),
      );
    });
  }

  // ── shared widgets ─────────────────────────────────────────────────────────
  Widget _labelBadge(String label, String sub, Color color, Color borderColor) {
    return Container(
      padding:    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color:        Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(8),
        border:       Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize:       MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(
                fontSize:    10, fontWeight: FontWeight.w800,
                color:       color, letterSpacing: 1.2,
              )),
          Text(sub, style: const TextStyle(fontSize: 9, color: _C.text2)),
        ],
      ),
    );
  }

  Widget _buildConfidenceBadge() {
    return AnimatedBuilder(
      animation: _glowAnim,
      builder: (_, __) => Container(
        padding:    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color:        Colors.black.withOpacity(0.70),
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: _accent.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
                color:      _accent.withOpacity(_glowAnim.value * 0.4),
                blurRadius: 10),
          ],
        ),
        child: Text('${widget.confidence.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize:   13, fontWeight: FontWeight.w800,
              color:      _accent, fontFamily: 'monospace',
            )),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(children: [
      _statCard('Clinical Score', widget.clinicalScore.toStringAsFixed(2), _C.accent),
      const SizedBox(width: 8),
      _statCard('Image Score',    widget.imageScore.toStringAsFixed(2),    _accent),
      const SizedBox(width: 8),
      _statCard('Final Risk',     widget.finalScore.toStringAsFixed(2),    _C.danger),
    ]);
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(child: Container(
      padding:    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color:        _C.bg2,
        borderRadius: BorderRadius.circular(10),
        border:       Border.all(color: _C.border),
      ),
      child: Column(children: [
        Text(label,
            style: const TextStyle(
                fontSize: 9, color: _C.text3, letterSpacing: 0.8),
            textAlign: TextAlign.center),
        const SizedBox(height: 4),
        // Responsive font size for stat value
        LayoutBuilder(builder: (ctx, c) {
          final fs = (c.maxWidth * 0.18).clamp(14.0, 22.0);
          return Text(value,
              style: TextStyle(
                fontSize: fs, fontWeight: FontWeight.w700,
                color: color, fontFamily: 'monospace',
              ));
        }),
      ]),
    ));
  }

  Widget _buildProgressBar() {
    return AnimatedBuilder(
      animation: _morphAnim,
      builder: (_, __) {
        final pct = _mode == _ViewMode.morph
            ? (_morphForward ? _morphAnim.value : 1 - _morphAnim.value)
            : 1.0;
        return Container(
          height:     3,
          decoration: BoxDecoration(
              color: _C.bg3, borderRadius: BorderRadius.circular(99)),
          child: FractionallySizedBox(
            alignment:   Alignment.centerLeft,
            widthFactor: pct,
            child: Container(
              decoration: BoxDecoration(
                  color: _accent, borderRadius: BorderRadius.circular(99)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProbBars() {
    return Column(
      children: widget.probabilities.entries.map((e) {
        final color = e.key == 'Hemorrhagic' ? _C.danger
            : e.key == 'Ischemic'    ? _C.warn
            : _C.ok;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            SizedBox(width: 90,
                child: Text(e.key,
                    style: TextStyle(fontSize: 11, color: color))),
            Expanded(child: Container(
              height:     6,
              decoration: BoxDecoration(
                  color: _C.bg2, borderRadius: BorderRadius.circular(99)),
              child: FractionallySizedBox(
                alignment:   Alignment.centerLeft,
                widthFactor: (e.value / 100).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(99)),
                ),
              ),
            )),
            const SizedBox(width: 8),
            SizedBox(
              width: 44,
              child: Text('${e.value.toStringAsFixed(1)}%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize:   11, fontWeight: FontWeight.w600,
                    color:      color, fontFamily: 'monospace',
                  )),
            ),
          ]),
        );
      }).toList(),
    );
  }

  Widget _buildFooter() {
    return Row(children: [
      AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, __) => Container(
          width: 7, height: 7,
          decoration: BoxDecoration(
            shape:     BoxShape.circle,
            color:     _accent,
            boxShadow: [
              BoxShadow(
                  color:      _accent.withOpacity(_glowAnim.value),
                  blurRadius: 8),
            ],
          ),
        ),
      ),
      const SizedBox(width: 6),
      AnimatedBuilder(
        animation: _morphAnim,
        builder: (_, __) {
          final pct  = (_morphForward ? _morphAnim.value : 1 - _morphAnim.value) * 100;
          final text = pct < 5   ? 'Original CT scan'
              : pct > 95  ? 'Grad-CAM active'
              : 'Morphing… ${pct.round()}%';
          return Text(text,
              style: const TextStyle(fontSize: 11, color: _C.text2));
        },
      ),
      const Spacer(),
      const Text('Grad-CAM · Fusion model',
          style: TextStyle(fontSize: 10, color: _C.text3)),
    ]);
  }

  Widget _loadingPlaceholder(ImageChunkEvent p) {
    final pct = p.expectedTotalBytes != null
        ? p.cumulativeBytesLoaded / p.expectedTotalBytes!
        : null;
    return Container(
      color: _C.bg2,
      child: Center(child: SizedBox(
        width: 28, height: 28,
        child: CircularProgressIndicator(
            value: pct, color: _accent, strokeWidth: 2),
      )),
    );
  }

  Widget _errorPlaceholder() => Container(
    color: _C.bg2,
    child: const Center(
        child: Icon(Icons.broken_image_outlined, size: 28, color: _C.text3)),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
//  SCAN LINE PAINTER
// ══════════════════════════════════════════════════════════════════════════════
class _ScanLinePainter extends CustomPainter {
  final double progress;
  final Color  color;
  const _ScanLinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final y = progress * size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, y - 20, size.width, 20),
      Paint()
        ..shader = LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Colors.transparent, color.withOpacity(0.18)],
        ).createShader(Rect.fromLTWH(0, y - 20, size.width, 20)),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, y - 1, size.width, 2),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent, color, Colors.white, color, Colors.transparent],
          stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
        ).createShader(Rect.fromLTWH(0, y - 1, size.width, 2)),
    );

    canvas.drawLine(
      Offset(0, y - 2.5), Offset(size.width, y - 2.5),
      Paint()..color = Colors.red.withOpacity(0.5)..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(0, y + 2.5), Offset(size.width, y + 2.5),
      Paint()..color = Colors.cyan.withOpacity(0.5)..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ScanLinePainter o) => o.progress != progress;
}

// ══════════════════════════════════════════════════════════════════════════════
//  SPARK PAINTER
// ══════════════════════════════════════════════════════════════════════════════
class _SparkPainter extends CustomPainter {
  final List<_Spark> sparks;
  final Color        color;
  const _SparkPainter({required this.sparks, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in sparks) {
      final op  = s.life.clamp(0.0, 1.0);
      final pos = Offset(s.x * size.width, s.y * size.height);
      canvas.drawCircle(
        pos, s.size * op * 2.2,
        Paint()
          ..color      = s.color.withOpacity(op * 0.80)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s.size * 0.8),
      );
      canvas.drawCircle(
        pos, s.size * op * 0.35,
        Paint()..color = Colors.white.withOpacity(op * 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter o) => true;
}

// ══════════════════════════════════════════════════════════════════════════════
//  SIDE CLIPPER  (slider mode)
// ══════════════════════════════════════════════════════════════════════════════
class _SideClipper extends CustomClipper<Rect> {
  final bool   right;
  final double fraction;
  const _SideClipper({required this.right, required this.fraction});

  @override
  Rect getClip(Size size) => right
      ? Rect.fromLTWH(size.width * fraction, 0,
      size.width * (1 - fraction), size.height)
      : Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_SideClipper o) => o.fraction != fraction;
}

// ══════════════════════════════════════════════════════════════════════════════
//  ROTATING BORDER PAINTER  (wow effect)
// ══════════════════════════════════════════════════════════════════════════════
class _RotatingBorderPainter extends CustomPainter {
  final double angle;
  final Color  color;
  final double opacity;
  const _RotatingBorderPainter({
    required this.angle,
    required this.color,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width  / 2;
    final cy = size.height / 2;
    final r  = math.sqrt(cx * cx + cy * cy) * 1.2;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = SweepGradient(
          center:     Alignment.center,
          startAngle: angle,
          endAngle:   angle + math.pi * 2,
          colors: [
            color.withOpacity(opacity * 4),
            color.withOpacity(0),
            color.withOpacity(opacity * 2),
            color.withOpacity(0),
            color.withOpacity(opacity * 4),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
  }

  @override
  bool shouldRepaint(_RotatingBorderPainter o) => o.angle != angle;
}