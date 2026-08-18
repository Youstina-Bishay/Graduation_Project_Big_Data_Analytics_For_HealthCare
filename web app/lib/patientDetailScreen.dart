import 'package:flutter/material.dart';
import 'api_service.dart';
import 'predict_screen.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:typed_data';
import 'dart:html' as html;
import 'package:flutter/services.dart';

// ══════════════════════════════════════════════════════════════
//  NIGHT MODE COLORS
// ══════════════════════════════════════════════════════════════
class _N {
  static const bg        = Color(0xFF060B18);
  static const surface   = Color(0xFF0A1120);
  static const card      = Color(0xFF111B30);
  static const cardDeep  = Color(0xFF0D1628);
  static const border    = Color(0xFF151F35);
  static const border2   = Color(0xFF1E2E4A);
  static const border3   = Color(0xFF1A2740);
  static const accent    = Color(0xFF0EA5E9);
  static const accentGlow= Color(0xFF38BDF8);
  static const textPrim  = Color(0xFFF1F5F9);
  static const textSec   = Color(0xFF94A3B8);
  static const textMuted = Color(0xFF475569);
  static const textDim   = Color(0xFF2D3F5A);
  static const red       = Color(0xFFF87171);
  static const redBg     = Color(0x20EF4444);
  static const amber     = Color(0xFFFCD34D);
  static const amberBg   = Color(0x20F59E0B);
  static const green     = Color(0xFF34D399);
  static const greenBg   = Color(0x2010B981);
  static const gold      = Color(0xFFD97706);
  static const goldBg    = Color(0x11854D0E);
  static const purple    = Color(0xFFA78BFA);
  static const purpleBg  = Color(0x207C3AED);
}

// ══════════════════════════════════════════════════════════════
//  PATIENT DETAIL SCREEN
// ══════════════════════════════════════════════════════════════
class PatientDetailScreen extends StatefulWidget {
  static const String routeName = '/patient-detail';
  const PatientDetailScreen({super.key});

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  String? _token;
  int?    _patientId;
  bool    _loading  = true;
  String? _error;
  bool    _initialized = false;

  Map<String, dynamic>? _patient;
  List<dynamic> _clinical      = [];
  List<dynamic> _ctScans       = [];
  List<dynamic> _predictions   = [];
  List<dynamic> _prescriptions = [];

  int _navIdx = 0;
  final _navItems = [
    ('Predictions',     Icons.analytics_rounded),
    ('Medical Records', Icons.medical_information_rounded),
    ('CT Scans',        Icons.image_rounded),
    ('Prescriptions',   Icons.receipt_long_rounded),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _token     = args?['token']      as String?;
    _patientId = args?['patient_id'] as int?;
    _load();
  }

  Future<void> _load() async {
    if (_patientId == null) {
      setState(() { _loading = false; _error = 'No patient selected'; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final d = await ApiService.getPatientDetail(_patientId!, _token ?? '');
      if (!mounted) return;
      setState(() {
        _patient       = d['patient']           as Map<String, dynamic>?;
        _clinical      = (d['clinical_records'] as List?) ?? [];
        _ctScans       = (d['ct_scans']         as List?) ?? [];
        _predictions   = (d['predictions']      as List?) ?? [];
        _prescriptions = (d['prescriptions']    as List?) ?? [];
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Failed to load details: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── helper: استخراج اسم الدكتور من أي object ──────────────
  String _doctorName(Map<String, dynamic> obj) {
    final name = obj['doctor_name']?.toString()
        ?? obj['created_by']?.toString()
        ?? obj['doctor']?.toString()
        ?? '';
    if (name.isEmpty) return 'Unknown Doctor';
    // لو الاسم مش بيبدأ بـ Dr. نضيفها
    return name.toLowerCase().startsWith('dr') ? name : 'Dr. $name';
  }

  // ── DELETE PATIENT ────────────────────────────────────────────
  Future<void> _deletePatient() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _N.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _N.border2),
        ),
        title: const Text('Delete Patient',
            style: TextStyle(fontFamily: 'Cairo', color: _N.textPrim, fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to delete "${_patient?['full_name']}"?\nAll data will be permanently removed.',
          style: const TextStyle(fontFamily: 'Cairo', color: _N.textSec, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _N.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete', style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ApiService.deletePatient(_patientId!, _token ?? '');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Patient deleted successfully', style: TextStyle(fontFamily: 'Cairo')),
          backgroundColor: _N.green,
        ));
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  // ── EXPORT AS IMAGE ───────────────────────────────────────────
  Future<void> _exportAsImage(Map<String, dynamic> rx, String patientName,
      String txt, String date) async {
    try {
      final patientAge   = _patient?['age']?.toString() ?? '—';
      final patientSex   = _patient?['sex']?.toString() ?? '—';
      final rxId         = rx['id']?.toString() ?? '';
      final dateShort    = date.length > 10 ? date.substring(0, 10) : date;
      final patientIdStr = _patient?['id']?.toString() ?? '';
      // ✅ اسم الدكتور
      final doctorName   = _doctorName(rx);

      final measureCanvas = html.CanvasElement(width: 840, height: 100);
      final mCtx = measureCanvas.context2D;
      mCtx.font = '16px Arial';
      final textHeight = _measureTextHeight(mCtx, txt, 664, 28);

      // ✅ زيادة ارتفاع الـ info bar لاستيعاب Doctor field
      final int cardHeight = 315 + textHeight + 60 + 80;
      final int totalHeight = cardHeight + 80;

      final canvas = html.CanvasElement(width: 840, height: totalHeight);
      final ctx    = canvas.context2D;

      // خلفية
      ctx.fillStyle = '#f8fafc';
      ctx.fillRect(0, 0, 840, totalHeight);

      // الكارد الأبيض
      ctx.fillStyle = '#ffffff';
      _roundRect(ctx, 40, 40, 760, cardHeight, 16);
      ctx.fill();

      // هيدر أزرق
      ctx.fillStyle = '#1e3a5f';
      _roundRectTop(ctx, 40, 40, 760, 100, 16);
      ctx.fill();

      // اسم التطبيق
      ctx.fillStyle = '#ffffff';
      ctx.font = 'bold 28px Arial';
      ctx.fillText('NeuraScan', 68, 98);
      ctx.fillStyle = '#93c5fd';
      ctx.font = '16px Arial';
      ctx.fillText('Stroke Risk Prediction System', 68, 122);

      // PRESCRIPTION label
      ctx.fillStyle = '#fcd34d';
      ctx.font = 'bold 16px Arial';
      ctx.textAlign = 'right';
      ctx.fillText('PRESCRIPTION', 772, 98);
      ctx.fillStyle = '#e2e8f0';
      ctx.font = '14px Arial';
      ctx.fillText('#$rxId', 772, 120);
      ctx.textAlign = 'left';

      // ✅ info bar موسّع (110px بدل 80px)
      ctx.fillStyle = '#f1f5f9';
      ctx.fillRect(40, 140, 760, 110);

      // — Patient —
      ctx.fillStyle = '#94a3b8';
      ctx.font = '12px Arial';
      ctx.fillText('PATIENT', 68, 168);
      ctx.fillStyle = '#1e293b';
      ctx.font = 'bold 16px Arial';
      ctx.fillText(patientName, 68, 192);

      // — Age / Sex —
      ctx.fillStyle = '#94a3b8';
      ctx.font = '12px Arial';
      ctx.fillText('AGE / SEX', 290, 168);
      ctx.fillStyle = '#1e293b';
      ctx.font = 'bold 16px Arial';
      ctx.fillText('$patientAge yrs / $patientSex', 290, 192);

      // — Date —
      ctx.fillStyle = '#94a3b8';
      ctx.font = '12px Arial';
      ctx.fillText('DATE', 520, 168);
      ctx.fillStyle = '#1e293b';
      ctx.font = 'bold 16px Arial';
      ctx.fillText(dateShort, 520, 192);

      // ✅ — Doctor — (صف ثاني في info bar)
      ctx.fillStyle = '#94a3b8';
      ctx.font = '12px Arial';
      ctx.fillText('PRESCRIBED BY', 68, 222);
      ctx.fillStyle = '#0ea5e9';
      ctx.font = 'bold 15px Arial';
      ctx.fillText(doctorName, 68, 242);

      // خط فاصل
      ctx.strokeStyle = '#e2e8f0';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(40, 250);
      ctx.lineTo(800, 250);
      ctx.stroke();

      // عنوان
      ctx.fillStyle = '#1e3a5f';
      ctx.font = 'bold 18px Arial';
      ctx.fillText('Prescription Details', 68, 290);

      ctx.strokeStyle = '#bfdbfe';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(68, 300);
      ctx.lineTo(772, 300);
      ctx.stroke();

      // صندوق النص
      final boxHeight = textHeight + 60;
      ctx.fillStyle = '#f8fafc';
      ctx.strokeStyle = '#e2e8f0';
      ctx.lineWidth = 1;
      _roundRect(ctx, 68, 315, 704, boxHeight);
      ctx.fill();
      ctx.stroke();

      // نص الروشتة
      ctx.fillStyle = '#334155';
      ctx.font = '16px Arial';
      _wrapText(ctx, txt, 88, 345, 664, 28);

      // فوتر
      final footerY = 315 + boxHeight + 40;
      ctx.strokeStyle = '#e2e8f0';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(40, footerY.toDouble());
      ctx.lineTo(800, footerY.toDouble());
      ctx.stroke();

      ctx.fillStyle = '#94a3b8';
      ctx.font = '13px Arial';
      ctx.fillText('Generated by NeuraScan', 68, footerY + 26);

      // ✅ اسم الدكتور في الفوتر
      ctx.fillStyle = '#0ea5e9';
      ctx.font = 'bold 13px Arial';
      ctx.fillText(doctorName, 68, footerY + 46);

      ctx.fillStyle = '#94a3b8';
      ctx.font = '13px Arial';
      ctx.textAlign = 'right';
      ctx.fillText('Patient ID #$patientIdStr', 772, footerY + 36);
      ctx.textAlign = 'left';

      // تنزيل
      final dataUrl = canvas.toDataUrl('image/png');
      final anchor  = html.AnchorElement(href: dataUrl)
        ..setAttribute('download', 'prescription_${rxId}_$patientName.png')
        ..click();
    } catch (e) {
      _showSnack('فشل: $e', isError: true);
    }
  }

  int _measureTextHeight(html.CanvasRenderingContext2D ctx, String text, num maxWidth, num lineHeight) {
    int lines = 0;
    for (final line in text.split('\n')) {
      final words = line.split(' ');
      var currentLine = '';
      for (final word in words) {
        final testLine = currentLine.isEmpty ? word : '$currentLine $word';
        if (ctx.measureText(testLine).width! > maxWidth && currentLine.isNotEmpty) {
          lines++;
          currentLine = word;
        } else {
          currentLine = testLine;
        }
      }
      lines++;
    }
    return (lines * lineHeight + 40).toInt();
  }

  void _roundRect(html.CanvasRenderingContext2D ctx, num x, num y, num w, num h, [num r = 12]) {
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + r);
    ctx.lineTo(x + w, y + h - r);
    ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    ctx.lineTo(x + r, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - r);
    ctx.lineTo(x, y + r);
    ctx.quadraticCurveTo(x, y, x + r, y);
    ctx.closePath();
  }

  void _roundRectTop(html.CanvasRenderingContext2D ctx, num x, num y, num w, num h, num r) {
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + r);
    ctx.lineTo(x + w, y + h);
    ctx.lineTo(x, y + h);
    ctx.lineTo(x, y + r);
    ctx.quadraticCurveTo(x, y, x + r, y);
    ctx.closePath();
  }

  void _wrapText(html.CanvasRenderingContext2D ctx, String text, num x, num y, num maxWidth, num lineHeight) {
    final lines = text.split('\n');
    var currentY = y;
    for (final line in lines) {
      final words = line.split(' ');
      var currentLine = '';
      for (final word in words) {
        final testLine = currentLine.isEmpty ? word : '$currentLine $word';
        final metrics = ctx.measureText(testLine);
        if (metrics.width! > maxWidth && currentLine.isNotEmpty) {
          ctx.fillText(currentLine, x, currentY);
          currentLine = word;
          currentY += lineHeight;
        } else {
          currentLine = testLine;
        }
      }
      if (currentLine.isNotEmpty) {
        ctx.fillText(currentLine, x, currentY);
        currentY += lineHeight;
      }
    }
  }

  // ── EDIT PATIENT ─────────────────────────────────────────────
  Future<void> _editPatient() async {
    final p = _patient;
    if (p == null) return;

    final nameCtrl = TextEditingController(text: p['full_name']?.toString() ?? '');
    final ageCtrl  = TextEditingController(text: p['age']?.toString() ?? '');
    String sex = p['sex']?.toString() ?? 'Male';
    bool saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          backgroundColor: _N.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _N.border2),
          ),
          child: SizedBox(
            width: 420,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: _N.accent.withOpacity(.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_rounded, color: _N.accentGlow, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Text('Edit Patient Info',
                        style: TextStyle(fontFamily: 'Cairo', fontSize: 16,
                            fontWeight: FontWeight.w800, color: _N.textPrim)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _N.textMuted, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  _dialogField('Full Name', nameCtrl),
                  const SizedBox(height: 12),
                  _dialogField('Age', ageCtrl, keyboardType: TextInputType.number),
                  const SizedBox(height: 14),
                  const Text('Gender',
                      style: TextStyle(fontFamily: 'Cairo', color: _N.textSec, fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Male', 'Female'].map((s) {
                      final selected = sex == s;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: GestureDetector(
                          onTap: () => setSt(() => sex = s),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected ? _N.accent.withOpacity(.12) : _N.cardDeep,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: selected ? _N.accent : _N.border3),
                            ),
                            child: Text(s,
                                style: TextStyle(
                                    fontFamily: 'Cairo', fontSize: 13,
                                    color: selected ? _N.accentGlow : _N.textMuted,
                                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(err!, style: const TextStyle(fontFamily: 'Cairo', color: _N.red, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: _N.border2),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saving ? null : () async {
                          final name = nameCtrl.text.trim();
                          final age  = int.tryParse(ageCtrl.text.trim());
                          if (name.isEmpty) { setSt(() => err = 'Name is required'); return; }
                          if (age == null || age < 1) { setSt(() => err = 'Invalid age'); return; }
                          setSt(() { saving = true; err = null; });
                          try {
                            await ApiService.updatePatient(
                              id: _patientId!,
                              updates: {'full_name': name, 'age': age, 'sex': sex},
                              token: _token ?? '',
                            );
                            if (mounted) { Navigator.pop(ctx); _load(); }
                          } on ApiException catch (e) {
                            setSt(() { saving = false; err = e.message; });
                          } catch (e) {
                            setSt(() { saving = false; err = 'Error: $e'; });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _N.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: saving
                            ? const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Save',
                            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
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

  // ── DOWNLOAD PRESCRIPTION ────────────────────────────────────
  Future<void> _downloadPrescription(Map<String, dynamic> rx) async {
    final txt  = rx['prescription']?.toString() ?? '';
    final id   = rx['id']?.toString() ?? '';
    final date = rx['created_at']?.toString() ?? '';
    final patientName = _patient?['full_name']?.toString() ?? 'Patient';

    await showModalBottomSheet(
      context: context,
      backgroundColor: _N.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: _N.border2,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: _N.amberBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.download_rounded, color: _N.amber, size: 18),
              ),
              const SizedBox(width: 12),
              Text('Export Prescription #$id',
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 15,
                      fontWeight: FontWeight.w800, color: _N.textPrim)),
            ]),
            const SizedBox(height: 20),
            _exportOption(
              icon: Icons.picture_as_pdf_rounded,
              color: _N.red,
              title: 'Export as PDF',
              subtitle: 'Printable document with full details',
              onTap: () {
                Navigator.pop(context);
                _exportAsPdf(rx, patientName, txt, date);
              },
            ),
            const SizedBox(height: 10),
            _exportOption(
              icon: Icons.image_rounded,
              color: _N.accent,
              title: 'Export as Image',
              subtitle: 'PNG image ready to share',
              onTap: () {
                Navigator.pop(context);
                _exportAsImage(rx, patientName, txt, date);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _exportOption({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _N.cardDeep,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _N.border3),
        ),
        child: Row(children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontFamily: 'Cairo',
                  fontSize: 13, fontWeight: FontWeight.w700, color: _N.textPrim)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontFamily: 'Cairo',
                  fontSize: 11, color: _N.textMuted)),
            ],
          )),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _N.textMuted),
        ]),
      ),
    );
  }

  // ── EXPORT AS PDF ─────────────────────────────────────────────
  Future<void> _exportAsPdf(Map<String, dynamic> rx, String patientName,
      String txt, String date) async {
    try {
      final patientAge = _patient?['age']?.toString() ?? '—';
      final patientSex = _patient?['sex']?.toString() ?? '—';
      // ✅ اسم الدكتور
      final doctorName = _doctorName(rx);

      final fontData   = await rootBundle.load('assets/Amiri-Regular.ttf');
      final arabicFont = pw.Font.ttf(fontData);

      final lines      = txt.split('\n');
      const linesPerPage = 40;
      final pages      = <String>[];
      for (var i = 0; i < lines.length; i += linesPerPage) {
        pages.add(lines.sublist(i,
            i + linesPerPage > lines.length ? lines.length : i + linesPerPage).join('\n'));
      }
      if (pages.isEmpty) pages.add(txt);

      final pdf = pw.Document();

      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // هيدر
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue900,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text('NeuraScan', style: pw.TextStyle(
                        fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                    pw.SizedBox(height: 4),
                    pw.Text('Stroke Risk Prediction System',
                        style: const pw.TextStyle(fontSize: 11, color: PdfColors.blue200)),
                  ]),
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                    pw.Text('PRESCRIPTION', style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.amber)),
                    pw.SizedBox(height: 4),
                    pw.Text('#${rx['id']}',
                        style: const pw.TextStyle(fontSize: 11, color: PdfColors.white)),
                  ]),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // ✅ info bar مع 4 columns تشمل الدكتور
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(children: [
                // Patient
                pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text('Patient', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                  pw.SizedBox(height: 3),
                  pw.Text(patientName, style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold, font: arabicFont)),
                ])),
                // Age / Sex
                pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text('Age / Sex', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                  pw.SizedBox(height: 3),
                  pw.Text('$patientAge yrs / $patientSex',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                ])),
                // Date
                pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text('Date', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                  pw.SizedBox(height: 3),
                  pw.Text(date.length > 10 ? date.substring(0, 10) : date,
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                ])),
                // ✅ Doctor
                pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text('Prescribed By', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                  pw.SizedBox(height: 3),
                  pw.Text(doctorName, style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue700)),
                ])),
              ]),
            ),
            pw.SizedBox(height: 20),

            pw.Text('Prescription Details', style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            pw.SizedBox(height: 6),
            pw.Divider(color: PdfColors.blue200),
            pw.SizedBox(height: 12),

            // نص الصفحة الأولى
            pw.Expanded(
              child: pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey50,
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  pages[0],
                  style: pw.TextStyle(fontSize: 13, lineSpacing: 6, font: arabicFont),
                  textAlign: pw.TextAlign.right,
                ),
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey300),
            pw.SizedBox(height: 6),

            // ✅ فوتر مع اسم الدكتور
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('Generated by NeuraScan',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
                pw.SizedBox(height: 3),
                pw.Text(doctorName, style: pw.TextStyle(
                    fontSize: 10, fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue700)),
              ]),
              pw.Text('Patient ID #${_patient?['id']}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
            ]),
          ],
        ),
      ));

      // صفحات إضافية
      for (var i = 1; i < pages.length; i++) {
        pdf.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (pw.Context ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('Prescription (continued)', style: pw.TextStyle(
                    fontSize: 12, color: PdfColors.grey600, fontWeight: pw.FontWeight.bold)),
                pw.Text(doctorName, style: pw.TextStyle(
                    fontSize: 10, color: PdfColors.blue700, fontWeight: pw.FontWeight.bold)),
              ]),
              pw.SizedBox(height: 10),
              pw.Expanded(
                child: pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey50,
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Text(
                    pages[i],
                    style: pw.TextStyle(fontSize: 13, lineSpacing: 6, font: arabicFont),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ),
            ],
          ),
        ));
      }

      final bytes = await pdf.save();
      _downloadBytesOnWeb(bytes, 'prescription_${rx['id']}_$patientName.pdf', 'application/pdf');
    } catch (e) {
      _showSnack('Failed: $e', isError: true);
    }
  }

  void _downloadBytesOnWeb(Uint8List bytes, String filename, String mimeType) {
    final blob = html.Blob([bytes], mimeType);
    final url  = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', filename)
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  Widget _dialogField(String label, TextEditingController ctrl, {TextInputType? keyboardType}) {
    return Container(
      decoration: BoxDecoration(
        color: _N.cardDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _N.border3),
      ),
      child: TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, color: _N.textPrim),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontFamily: 'Cairo', color: _N.textMuted, fontSize: 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: InputBorder.none,
        ),
      ),
    );
  }

  // ── ADD PRESCRIPTION ─────────────────────────────────────────
  Future<void> _addPrescription() async {
    final ctrl   = TextEditingController();
    bool  saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          backgroundColor: _N.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _N.border2),
          ),
          child: SizedBox(
            width: 480,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: _N.amberBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.receipt_long_rounded, color: _N.amber, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Text('Add Prescription',
                        style: TextStyle(fontFamily: 'Cairo', fontSize: 16,
                            fontWeight: FontWeight.w800, color: _N.textPrim)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _N.textMuted, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: _N.cardDeep,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _N.border3),
                    ),
                    child: TextField(
                      controller: ctrl,
                      maxLines: 6,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 14,
                          color: _N.textPrim, height: 1.6),
                      decoration: const InputDecoration(
                        hintText: 'Write prescription here...',
                        hintStyle: TextStyle(fontFamily: 'Cairo', color: _N.textMuted),
                        contentPadding: EdgeInsets.all(14),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(err!, style: const TextStyle(fontFamily: 'Cairo', color: _N.red, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: _N.border2),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saving ? null : () async {
                          final txt = ctrl.text.trim();
                          if (txt.isEmpty) { setSt(() => err = 'Prescription is empty'); return; }
                          setSt(() { saving = true; err = null; });
                          try {
                            await ApiService.createPrescription(
                              patientId: _patientId!,
                              prescriptionText: txt,
                              token: _token ?? '',
                            );
                            if (mounted) { Navigator.pop(ctx); _load(); }
                          } on ApiException catch (e) {
                            setSt(() { saving = false; err = e.message; });
                          } catch (e) {
                            setSt(() { saving = false; err = 'Error: $e'; });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _N.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: saving
                            ? const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Save',
                            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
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

  // ── EDIT PRESCRIPTION ────────────────────────────────────────
  Future<void> _editPrescription(Map<String, dynamic> rx) async {
    final ctrl  = TextEditingController(text: rx['prescription']?.toString() ?? '');
    bool saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          backgroundColor: _N.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _N.border2),
          ),
          child: SizedBox(
            width: 480,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: _N.accent.withOpacity(.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_rounded, color: _N.accentGlow, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Text('Edit Prescription #${rx['id']}',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 16,
                            fontWeight: FontWeight.w800, color: _N.textPrim)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _N.textMuted, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: _N.cardDeep,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _N.border3),
                    ),
                    child: TextField(
                      controller: ctrl,
                      maxLines: 6,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 14,
                          color: _N.textPrim, height: 1.6),
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.all(14),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(err!, style: const TextStyle(fontFamily: 'Cairo', color: _N.red, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: _N.border2),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saving ? null : () async {
                          final txt = ctrl.text.trim();
                          if (txt.isEmpty) { setSt(() => err = 'Prescription is empty'); return; }
                          setSt(() { saving = true; err = null; });
                          try {
                            await ApiService.updatePrescription(
                              id: rx['id'] as int,
                              prescriptionText: txt,
                              token: _token ?? '',
                            );
                            if (mounted) { Navigator.pop(ctx); _load(); }
                          } on ApiException catch (e) {
                            setSt(() { saving = false; err = e.message; });
                          } catch (e) {
                            setSt(() { saving = false; err = 'Error: $e'; });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _N.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: saving
                            ? const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Save Changes',
                            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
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

  // ── DELETE PRESCRIPTION ──────────────────────────────────────
  Future<void> _deletePrescription(Map<String, dynamic> rx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _N.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _N.border2),
        ),
        title: const Text('Delete Prescription',
            style: TextStyle(fontFamily: 'Cairo', color: _N.textPrim, fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to permanently delete this prescription?',
            style: TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _N.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete', style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ApiService.deletePrescription(rx['id'] as int, _token ?? '');
      _showSnack('Prescription deleted');
      _load();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  // ── CONFIRM DIAGNOSIS ────────────────────────────────────────
  Future<void> _confirmDiagnosis(Map<String, dynamic> prediction) async {
    String selectedLabel = prediction['risk_level']?.toString() ?? 'Low';
    bool saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          backgroundColor: _N.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _N.border2),
          ),
          child: SizedBox(
            width: 440,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: _N.purpleBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.verified_rounded, color: _N.purple, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Text('Confirm Diagnosis',
                        style: TextStyle(fontFamily: 'Cairo', fontSize: 16,
                            fontWeight: FontWeight.w800, color: _N.textPrim)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _N.textMuted, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _N.purpleBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _N.purple.withOpacity(.2)),
                    ),
                    child: const Text(
                      'Confirming the diagnosis helps the model improve automatically.\nSelect the correct risk level from your medical perspective.',
                      style: TextStyle(fontFamily: 'Cairo', color: _N.purple, fontSize: 12, height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Correct Risk Level:',
                      style: TextStyle(fontFamily: 'Cairo', color: _N.textSec, fontSize: 13)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _riskChoice('Low',    'Low',    _N.green, _N.greenBg, selectedLabel, (v) => setSt(() => selectedLabel = v)),
                      const SizedBox(width: 8),
                      _riskChoice('Medium', 'Medium', _N.amber, _N.amberBg, selectedLabel, (v) => setSt(() => selectedLabel = v)),
                      const SizedBox(width: 8),
                      _riskChoice('High',   'High',   _N.red,   _N.redBg,   selectedLabel, (v) => setSt(() => selectedLabel = v)),
                    ],
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(err!, style: const TextStyle(fontFamily: 'Cairo', color: _N.red, fontSize: 12)),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving ? null : () async {
                        setSt(() { saving = true; err = null; });
                        try {
                          final result = await ApiService.confirmDiagnosis(
                            predictionId: prediction['id'] as int,
                            confirmedLabel: selectedLabel,
                            token: _token ?? '',
                          );
                          if (mounted) {
                            Navigator.pop(ctx);
                            final retrainMsg = result['retrain_status']?['status'] == 'retrained'
                                ? '\n🔄 Model retrained automatically!'
                                : '';
                            _showSnack('Diagnosis confirmed successfully$retrainMsg');
                          }
                        } on ApiException catch (e) {
                          setSt(() { saving = false; err = e.message; });
                        } catch (e) {
                          setSt(() { saving = false; err = 'Error: $e'; });
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _N.purple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: saving
                          ? const SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Confirm Diagnosis',
                          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _riskChoice(String value, String label, Color color, Color bg,
      String selected, void Function(String) onSelect) {
    final active = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onSelect(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? bg : _N.cardDeep,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? color.withOpacity(.5) : _N.border3, width: active ? 1.5 : 1),
          ),
          child: Column(
            children: [
              Icon(Icons.circle, size: 10, color: color),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      fontFamily: 'Cairo', fontSize: 12,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                      color: active ? color : _N.textMuted)),
            ],
          ),
        ),
      ),
    );
  }

  void _runNewPrediction() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: _N.bg,
          appBar: _nightAppBar('New Prediction — ${_patient?['full_name'] ?? ''}'),
          body: PredictScreen(token: _token ?? '', initialPatientId: _patientId),
        ),
      ),
    ).then((_) => _load());
  }

  AppBar _nightAppBar(String title) => AppBar(
    backgroundColor: _N.surface,
    elevation: 0,
    surfaceTintColor: Colors.transparent,
    leading: IconButton(
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.arrow_forward_ios_rounded, color: _N.textSec, size: 16),
    ),
    title: Text(title,
        style: const TextStyle(fontFamily: 'Cairo', fontSize: 15,
            fontWeight: FontWeight.w700, color: _N.textPrim)),
    centerTitle: true,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: _N.border),
    ),
  );

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: isError ? _N.red : _N.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ── BUILD ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 700;
    return Scaffold(
      backgroundColor: _N.bg,
      appBar: AppBar(
        backgroundColor: _N.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_forward_ios_rounded, color: _N.textSec, size: 16),
        ),
        title: Text(
          _patient?['full_name']?.toString() ?? 'Patient Details',
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 15,
              fontWeight: FontWeight.w700, color: _N.textPrim),
        ),
        centerTitle: true,
        actions: [
          if (_patient != null) ...[
            IconButton(
              onPressed: _editPatient,
              icon: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: _N.card,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _N.border2),
                ),
                child: const Icon(Icons.edit_rounded, color: _N.accentGlow, size: 15),
              ),
              tooltip: 'Edit Patient',
            ),
            IconButton(
              onPressed: _deletePatient,
              icon: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: _N.redBg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _N.red.withOpacity(.3)),
                ),
                child: const Icon(Icons.delete_rounded, color: _N.red, size: 15),
              ),
              tooltip: 'Delete Patient',
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: _load,
              icon: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: _N.card,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _N.border2),
                ),
                child: const Icon(Icons.refresh_rounded, color: _N.textSec, size: 16),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _N.border),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _N.accent, strokeWidth: 2.5))
          : _error != null
          ? _buildError()
          : isWide
          ? _buildDesktopLayout()
          : _buildMobileLayout(),
      floatingActionButton: _patient == null
          ? null
          : FloatingActionButton.extended(
        onPressed: _runNewPrediction,
        backgroundColor: _N.accent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        icon: const Icon(Icons.bolt_rounded, color: Colors.white, size: 20),
        label: const Text('New Prediction',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }

  Widget _buildMobileLayout() {
    final p = _patient;
    if (p == null) return _buildError();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildPatientCard(p),
          const SizedBox(height: 14),
          _buildSection(0),
          const SizedBox(height: 14),
          _buildSection(1),
          const SizedBox(height: 14),
          _buildSection(2),
          const SizedBox(height: 14),
          _buildSection(3),
          const SizedBox(height: 90),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    final p = _patient;
    if (p == null) return _buildError();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 280,
          decoration: const BoxDecoration(
            color: _N.surface,
            border: Border(right: BorderSide(color: _N.border)),
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildPatientCard(p),
                      const SizedBox(height: 14),
                      _buildNavMenu(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: _N.accent,
            backgroundColor: _N.card,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildSection(0),
                const SizedBox(height: 14),
                _buildSection(1),
                const SizedBox(height: 14),
                _buildSection(2),
                const SizedBox(height: 14),
                _buildSection(3),
                const SizedBox(height: 90),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> p) {
    final name = p['full_name']?.toString() ?? '—';
    final age  = p['age']?.toString() ?? '—';
    final sex  = p['sex']?.toString() ?? '—';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _N.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _N.border2),
      ),
      child: Column(
        children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0EA5E9), Color(0xFF0369A1)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0] : '?',
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 26,
                    fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 16,
                  fontWeight: FontWeight.w800, color: _N.textPrim)),
          const SizedBox(height: 4),
          Text('ID #${p['id']}',
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: _N.textMuted)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _badge('$age yrs', _N.accent.withOpacity(.15), _N.accentGlow),
              const SizedBox(width: 6),
              _badge(sex, _N.green.withOpacity(.15), _N.green),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: _N.border2),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.5,
            children: [
              _statBox('${_predictions.length}',   'Predictions'),
              _statBox('${_clinical.length}',       'Records'),
              _statBox('${_ctScans.length}',        'CT Scans'),
              _statBox('${_prescriptions.length}',  'Prescriptions'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withOpacity(.3))),
    child: Text(text,
        style: TextStyle(fontFamily: 'Cairo', fontSize: 11,
            fontWeight: FontWeight.w600, color: fg)),
  );

  Widget _statBox(String val, String lbl) => Container(
    decoration: BoxDecoration(
      color: _N.cardDeep,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: _N.border3),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(val,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 20,
                fontWeight: FontWeight.w800, color: _N.textPrim)),
        const SizedBox(height: 2),
        Text(lbl,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 10, color: _N.textMuted)),
      ],
    ),
  );

  Widget _buildNavMenu() {
    final counts = [_predictions.length, _clinical.length, _ctScans.length, _prescriptions.length];
    return Column(
      children: List.generate(_navItems.length, (i) {
        final active = _navIdx == i;
        return GestureDetector(
          onTap: () => setState(() => _navIdx = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: active ? _N.accent.withOpacity(.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: active ? _N.accent.withOpacity(.3) : Colors.transparent),
            ),
            child: Row(children: [
              Icon(_navItems[i].$2, size: 16, color: active ? _N.accentGlow : _N.textMuted),
              const SizedBox(width: 10),
              Text(_navItems[i].$1,
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: active ? _N.accentGlow : _N.textMuted)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: active ? _N.accent.withOpacity(.15) : _N.cardDeep,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: active ? _N.accent.withOpacity(.3) : _N.border3),
                ),
                child: Text('${counts[i]}',
                    style: TextStyle(fontFamily: 'Cairo', fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: active ? _N.accentGlow : _N.textMuted)),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Widget _buildSection(int idx) {
    final titles  = ['Predictions', 'Medical Records', 'CT Scans', 'Prescriptions'];
    final icons   = [
      Icons.analytics_rounded,
      Icons.medical_information_rounded,
      Icons.image_rounded,
      Icons.receipt_long_rounded,
    ];
    final iconBgs = [_N.accent, _N.green, _N.accentGlow, _N.gold];
    final counts  = [_predictions.length, _clinical.length, _ctScans.length, _prescriptions.length];

    final Widget body;
    switch (idx) {
      case 0: body = _buildPredictions();    break;
      case 1: body = _buildClinical();       break;
      case 2: body = _buildCtScans();        break;
      default: body = _buildPrescriptions(); break;
    }

    return Container(
      decoration: BoxDecoration(
        color: _N.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _N.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: iconBgs[idx].withOpacity(.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icons[idx], size: 16, color: iconBgs[idx]),
              ),
              const SizedBox(width: 10),
              Text(titles[idx],
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 13,
                      fontWeight: FontWeight.w700, color: _N.textSec)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _N.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _N.border2),
                ),
                child: Text('${counts[idx]}',
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 11,
                        fontWeight: FontWeight.w600, color: _N.textMuted)),
              ),
            ]),
          ),
          Container(height: 1, color: _N.border),
          Padding(padding: const EdgeInsets.all(16), child: body),
        ],
      ),
    );
  }

  // ── PREDICTIONS ───────────────────────────────────────────────
  Widget _buildPredictions() {
    if (_predictions.isEmpty) return _emptyChunk('No predictions yet');
    return Column(
      children: _predictions.map((e) => _predictionRow(e as Map<String, dynamic>)).toList(),
    );
  }

  Color _riskColor(String? r) {
    switch (r) {
      case 'High':   return _N.red;
      case 'Medium': return _N.amber;
      case 'Low':    return _N.green;
      default:       return _N.textMuted;
    }
  }

  Color _riskBg(String? r) {
    switch (r) {
      case 'High':   return _N.redBg;
      case 'Medium': return _N.amberBg;
      case 'Low':    return _N.greenBg;
      default:       return _N.card;
    }
  }

  String _riskLabel(String? r) {
    switch (r) {
      case 'High':   return 'High Risk';
      case 'Medium': return 'Medium Risk';
      case 'Low':    return 'Low Risk';
      default:       return r ?? '—';
    }
  }

  Widget _predictionRow(Map<String, dynamic> j) {
    final risk   = j['risk_level']?.toString();
    final score  = (j['final_score'] as num?)?.toDouble() ?? 0.0;
    final date   = j['created_at']?.toString() ?? '';
    final color  = _riskColor(risk);
    final bg     = _riskBg(risk);
    // ✅ اسم الدكتور في الـ prediction
    final doctor = _doctorName(j);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _N.cardDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _N.border3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
              child: Center(
                child: Text(
                  (score * 100).toStringAsFixed(0),
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 18,
                      fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_riskLabel(risk),
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 14,
                          fontWeight: FontWeight.w700, color: color)),
                  const SizedBox(height: 3),
                  Text('Score: ${score.toStringAsFixed(2)}  •  $date',
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _N.textMuted)),
                  const SizedBox(height: 3),
                  // ✅ اسم الدكتور
                 /// Row(children: [
                 ///   const Icon(Icons.person_rounded, size: 11, color: _N.accentGlow),
                 ///   const SizedBox(width: 4),
                 ///   Text(doctor,
                 ///       style: const TextStyle(fontFamily: 'Cairo', fontSize: 11,
                 ///           color: _N.accentGlow, fontWeight: FontWeight.w600)),
                 /// ]),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _confirmDiagnosis(j),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _N.purpleBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _N.purple.withOpacity(.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.verified_rounded, size: 12, color: _N.purple),
                    SizedBox(width: 4),
                    Text('Confirm', style: TextStyle(fontFamily: 'Cairo', fontSize: 11,
                        color: _N.purple, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score,
              minHeight: 5,
              backgroundColor: _N.border3,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          if (j['recommendation'] != null && j['recommendation'].toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(j['recommendation'].toString(),
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 11,
                    color: _N.textMuted, height: 1.4)),
          ],
        ],
      ),
    );
  }

  // ── CLINICAL RECORDS ──────────────────────────────────────────
  Widget _buildClinical() {
    if (_clinical.isEmpty) return _emptyChunk('No medical records found');
    return Column(
      children: _clinical.map((e) => _clinicalRow(e as Map<String, dynamic>)).toList(),
    );
  }

  Widget _clinicalRow(Map<String, dynamic> j) {
    final fields = [
      _ClinicalField(Icons.monitor_weight_outlined,   'BMI',            '${j['bmi'] ?? '—'}',          _N.accent),
      _ClinicalField(Icons.smoking_rooms_rounded,      'Smoking',        '${j['smoking'] ?? '—'}',       _N.red),
      _ClinicalField(Icons.favorite_rounded,           'Heart Disease',  '${j['heartdisease'] ?? '—'}',  _N.red),
      _ClinicalField(Icons.bloodtype_rounded,          'Diabetic',       '${j['diabetic'] ?? '—'}',      _N.amber),
      _ClinicalField(Icons.water_drop_rounded,         'Kidney Disease', '${j['kidneydisease'] ?? '—'}', _N.amber),
      _ClinicalField(Icons.bedtime_rounded,            'Sleep Hours',    '${j['sleeptime'] ?? '—'} hrs', _N.purple),
      _ClinicalField(Icons.health_and_safety_rounded,  'General Health', '${j['genhealth'] ?? '—'}',     _N.green),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _N.cardDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _N.border3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(children: [
              const Icon(Icons.assignment_rounded, size: 15, color: _N.green),
              const SizedBox(width: 8),
              const Text('Clinical Record',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 12,
                      fontWeight: FontWeight.w700, color: _N.green)),
              const Spacer(),
              if (j['created_at'] != null)
                Text('${j['created_at']}',
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 10, color: _N.textMuted)),
            ]),
          ),
          Container(height: 1, color: _N.border3),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: fields.map((f) => _clinicalFieldCard(f)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _clinicalFieldCard(_ClinicalField f) {
    return Container(
      width: 130,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: f.color.withOpacity(.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: f.color.withOpacity(.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: f.color.withOpacity(.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(f.icon, size: 14, color: f.color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.label,
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 9,
                        color: _N.textMuted, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(f.value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: 'Cairo', fontSize: 12,
                        fontWeight: FontWeight.w700, color: f.color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── CT SCANS ──────────────────────────────────────────────────
  Widget _buildCtScans() {
    if (_ctScans.isEmpty) return _emptyChunk('No CT scans found');
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _ctScans.map((e) => _ctThumb(e as Map<String, dynamic>)).toList(),
    );
  }

  void _openImageFullscreen(String imageUrl, String label) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(.92),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 5.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(imageUrl, fit: BoxFit.fitWidth,
                    width: MediaQuery.of(context).size.width * 0.5,
                    loadingBuilder: (_, child, p) => p == null ? child
                        : Container(height: 300, color: _N.cardDeep,
                        child: Center(child: CircularProgressIndicator(
                            value: p.expectedTotalBytes != null
                                ? p.cumulativeBytesLoaded / p.expectedTotalBytes! : null,
                            color: _N.accent, strokeWidth: 2))),
                    errorBuilder: (_, __, ___) => Container(height: 200, color: _N.cardDeep,
                        child: const Center(child: Icon(Icons.broken_image_outlined,
                            size: 48, color: _N.textDim)))),
              ),
            ),
            Positioned(top: 12, left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(.7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _N.border2)),
                  child: Text(label, style: const TextStyle(fontFamily: 'Cairo',
                      fontSize: 12, fontWeight: FontWeight.w600, color: _N.textPrim)),
                )),
            Positioned(top: 8, right: 8,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: Colors.black.withOpacity(.7),
                        shape: BoxShape.circle, border: Border.all(color: _N.border2)),
                    child: const Icon(Icons.close_rounded, color: _N.textSec, size: 18),
                  ),
                )),
            Positioned(bottom: 12, left: 0, right: 0,
                child: Center(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(.6),
                      borderRadius: BorderRadius.circular(20)),
                  child: const Text('Pinch to zoom', style: TextStyle(
                      fontFamily: 'Cairo', fontSize: 11, color: _N.textMuted)),
                ))),
          ],
        ),
      ),
    );
  }

  Widget _ctThumb(Map<String, dynamic> j) {
    final url     = j['image_path']?.toString() ?? j['image']?.toString() ?? j['image_url']?.toString();
    final gradUrl = j['gradcam_path']?.toString() ?? j['gradcam_url']?.toString();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: url != null && url.startsWith('http')
              ? () => _openImageFullscreen(url, 'Original CT Scan')
              : null,
          child: Container(
            width: 90, height: 90,
            decoration: BoxDecoration(color: _N.cardDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _N.border3)),
            clipBehavior: Clip.antiAlias,
            child: url != null && url.startsWith('http')
                ? Stack(children: [
              Image.network(url, fit: BoxFit.cover, width: 90, height: 90,
                  errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.broken_image_outlined, color: _N.textDim))),
              Positioned(bottom: 4, right: 4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(.6),
                        borderRadius: BorderRadius.circular(4)),
                    child: const Icon(Icons.zoom_in_rounded, size: 12, color: Colors.white),
                  )),
            ])
                : const Center(child: Icon(Icons.image_outlined, color: _N.textDim)),
          ),
        ),
        if (gradUrl != null && gradUrl.startsWith('http')) ...[
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => _openImageFullscreen(gradUrl, 'Grad-CAM Heatmap'),
            child: Container(
              width: 90, height: 90,
              decoration: BoxDecoration(color: _N.cardDeep,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _N.red.withOpacity(.3))),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                Image.network(gradUrl, fit: BoxFit.cover, width: 90, height: 90,
                    errorBuilder: (_, __, ___) => const SizedBox()),
                Positioned(bottom: 4, left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(color: _N.red.withOpacity(.8),
                          borderRadius: BorderRadius.circular(4)),
                      child: const Text('GradCAM', style: TextStyle(
                          fontSize: 8, color: Colors.white, fontFamily: 'Cairo')),
                    )),
                Positioned(bottom: 4, right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(.6),
                          borderRadius: BorderRadius.circular(4)),
                      child: const Icon(Icons.zoom_in_rounded, size: 12, color: Colors.white),
                    )),
              ]),
            ),
          ),
        ],
      ],
    );
  }

  // ── PRESCRIPTIONS ─────────────────────────────────────────────
  Widget _buildPrescriptions() {
    return Column(
      children: [
        if (_prescriptions.isEmpty)
          _emptyChunk('No prescriptions found')
        else
          ..._prescriptions.map((e) => _prescriptionRow(e as Map<String, dynamic>)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _addPrescription,
            icon: const Icon(Icons.add_rounded, size: 18, color: _N.accentGlow),
            label: const Text('Add Prescription',
                style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600, color: _N.accentGlow)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: _N.accent.withOpacity(.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _prescriptionRow(Map<String, dynamic> j) {
    final txt    = j['prescription']?.toString() ?? '';
    final date   = j['created_at']?.toString() ?? '';
    final id     = j['id'];
    // ✅ اسم الدكتور في الروشتة
    final doctor = _doctorName(j);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _N.goldBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _N.gold.withOpacity(.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.receipt_long_rounded, size: 14, color: _N.gold),
            const SizedBox(width: 8),
            Text('Prescription #$id',
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 12,
                    fontWeight: FontWeight.w700, color: _N.gold)),
            const Spacer(),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _editPrescription(j),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _N.accent.withOpacity(.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _N.accent.withOpacity(.2)),
                ),
                child: const Icon(Icons.edit_rounded, size: 12, color: _N.accentGlow),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => _deletePrescription(j),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _N.redBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _N.red.withOpacity(.2)),
                ),
                child: const Icon(Icons.delete_rounded, size: 12, color: _N.red),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => _downloadPrescription(j),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _N.amberBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _N.amber.withOpacity(.2)),
                ),
                child: const Icon(Icons.download_rounded, size: 12, color: _N.amber),
              ),
            ),
          ]),
          const SizedBox(height: 5),

          Text(date, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _N.textMuted)),

          const SizedBox(height: 8),
          // ✅ Doctor badge تحت رقم الروشتة
          Row(children: [
            const Icon(Icons.medical_services_rounded, size: 12, color: _N.accentGlow),
            const SizedBox(width: 5),
            Text(doctor,
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 11,
                    color: _N.accentGlow, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Text(txt,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 13,
                  color: _N.textSec, height: 1.6)),
        ],
      ),
    );
  }

  Widget _emptyChunk(String msg) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.inbox_rounded, size: 36, color: _N.textDim),
        const SizedBox(height: 8),
        Text(msg, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: _N.textMuted)),
      ]),
    ),
  );

  Widget _buildError() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline_rounded, size: 48, color: _N.red),
      const SizedBox(height: 12),
      Text(_error ?? 'An error occurred',
          style: const TextStyle(fontFamily: 'Cairo', color: _N.textSec)),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: _load,
        style: ElevatedButton.styleFrom(backgroundColor: _N.accent),
        child: const Text('Retry',
            style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
      ),
    ]),
  );
}

// ── HELPER MODEL ──────────────────────────────────────────────
class _ClinicalField {
  final IconData icon;
  final String   label;
  final String   value;
  final Color    color;
  const _ClinicalField(this.icon, this.label, this.value, this.color);
}