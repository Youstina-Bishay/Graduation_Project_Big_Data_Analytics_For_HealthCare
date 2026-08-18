import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'models.dart';
import 'result_Screen.dart';

class AddPatient extends StatefulWidget {
  static const routeName = '/add-patient';
  const AddPatient({super.key});
  @override
  State<AddPatient> createState() => _AddPatientState();
}

class _AddPatientState extends State<AddPatient> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String? _token;

  final _nameCtrl    = TextEditingController();
  final _ageCtrl     = TextEditingController();
  final _bmiCtrl     = TextEditingController();
  final _sleepCtrl   = TextEditingController(text: '7');
  final _physCtrl    = TextEditingController(text: '0');
  final _mentalCtrl  = TextEditingController(text: '0');

  // ─── dropdowns mapped directly to what backend expects ───
  String _sex          = 'Male';
  String _smoking      = 'No';
  String _heartDisease = 'No';
  String _diabetic     = 'No';
  String _kidneyDis    = 'No';
  String _diffWalking  = 'No';
  String _genHealth    = 'Good';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _token = args?['token'] as String?;
    // ✅ لو الـ token مش موجود، نحاول نجيبه من التخزين المحلي
    if (_token == null || _token!.isEmpty) {
      ApiService.getSavedToken().then((t) {
        if (mounted && t != null) setState(() => _token = t);
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _bmiCtrl.dispose();
    _sleepCtrl.dispose();
    _physCtrl.dispose();
    _mentalCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final input = PredictionInput(
        fullName:     _nameCtrl.text.trim(),
        age:          int.parse(_ageCtrl.text.trim()),
        sex:          _sex,
        bmi:          double.parse(_bmiCtrl.text.trim()),
        smoking:      _smoking,
        heartdisease: _heartDisease,
        diabetic:     _diabetic,
        kidneydisease: _kidneyDis,
        diffwalking:  _diffWalking,
        genhealth:    _genHealth,
        sleeptime:    double.tryParse(_sleepCtrl.text.trim()) ?? 7.0,
        physicalhealth: int.tryParse(_physCtrl.text.trim()) ?? 0,
        mentalhealth:   int.tryParse(_mentalCtrl.text.trim()) ?? 0,
      );

      final result = await ApiService.makePrediction(input, _token ?? '');

      if (mounted) {
        // بنبعت الـ PredictionResult كاملة + بيانات المريض اللي المستخدم أدخلها
        final patientData = result.toPatientMap({
          'name':             _nameCtrl.text.trim(),
          'age':              input.age,
          'sex':              _sex,
          'bmi':              input.bmi,
          'smoking':          _smoking,
          'heartdisease':     _heartDisease,
          'diabetic':         _diabetic,
          'kidneydisease':    _kidneyDis,
          'diffwalking':      _diffWalking,
          'genhealth':        _genHealth,
          'sleeptime':        input.sleeptime,
          'physicalhealth':   input.physicalhealth,
          'mentalhealth':     input.mentalhealth,
        });

        Navigator.pushReplacementNamed(
          context,
          ResultScreen.routeName,
          arguments: {'patient': patientData, 'token': _token},
        );
      }
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('تعذّر الاتصال بالخادم: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFF7F1D1D))),
      backgroundColor: const Color(0xFFFEF2F2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF0F172A), size: 18),
        ),
        title: const Text('إضافة مريض جديد',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 16,
                fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
        centerTitle: true,
        bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: const Color(0xFFE2E8F0))),
      ),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          _section('المعلومات الأساسية', Icons.person_outline_rounded),
          const SizedBox(height: 14),
          _card([
            _textField('الاسم الكامل', _nameCtrl, 'أدخل اسم المريض',
                Icons.badge_outlined,
                validator: (v) => v!.isEmpty ? 'مطلوب' : null),
            _divider(),
            Row(children: [
              Expanded(child: _textField('العمر', _ageCtrl, 'مثال: 55',
                  Icons.calendar_today_outlined,
                  type: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if (v!.isEmpty) return 'مطلوب';
                    final n = int.tryParse(v);
                    if (n == null || n < 1 || n > 120) return 'عمر غير صحيح';
                    return null;
                  })),
              const SizedBox(width: 12),
              Expanded(child: _dropdown('الجنس', _sex, ['Male', 'Female'],
                  ['ذكر', 'أنثى'], (v) => setState(() => _sex = v!))),
            ]),
            _divider(),
            _textField('مؤشر كتلة الجسم (BMI)', _bmiCtrl, 'مثال: 24.5',
                Icons.monitor_weight_outlined,
                type: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v!.isEmpty) return 'مطلوب';
                  final n = double.tryParse(v);
                  if (n == null || n < 10 || n > 60) return 'BMI غير صحيح (10–60)';
                  return null;
                }),
          ]),

          const SizedBox(height: 20),

          _section('المعلومات الطبية', Icons.medical_information_outlined),
          const SizedBox(height: 14),
          _card([
            Row(children: [
              Expanded(child: _dropdown('التدخين', _smoking, ['No', 'Yes'],
                  ['لا', 'نعم'], (v) => setState(() => _smoking = v!))),
              const SizedBox(width: 12),
              Expanded(child: _dropdown('أمراض القلب', _heartDisease, ['No', 'Yes'],
                  ['لا', 'نعم'], (v) => setState(() => _heartDisease = v!))),
            ]),
            _divider(),
            Row(children: [
              Expanded(child: _dropdown('السكري', _diabetic, ['No', 'Yes'],
                  ['لا', 'نعم'], (v) => setState(() => _diabetic = v!))),
              const SizedBox(width: 12),
              Expanded(child: _dropdown('أمراض الكلى', _kidneyDis, ['No', 'Yes'],
                  ['لا', 'نعم'], (v) => setState(() => _kidneyDis = v!))),
            ]),
            _divider(),
            _dropdown('صعوبة المشي', _diffWalking, ['No', 'Yes'],
                ['لا', 'نعم'], (v) => setState(() => _diffWalking = v!)),
            _divider(),
            _dropdown('الصحة العامة', _genHealth,
                ['Excellent', 'Very good', 'Good', 'Fair', 'Poor'],
                ['ممتاز', 'جيد جداً', 'جيد', 'مقبول', 'سيئ'],
                    (v) => setState(() => _genHealth = v!)),
          ]),

          const SizedBox(height: 20),

          _section('معلومات النمط الحياتي', Icons.nights_stay_outlined),
          const SizedBox(height: 14),
          _card([
            _textField('ساعات النوم يومياً', _sleepCtrl, 'مثال: 7',
                Icons.bedtime_outlined,
                type: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v!.isEmpty) return 'مطلوب';
                  final n = double.tryParse(v);
                  if (n == null || n < 1 || n > 24) return 'قيمة غير صحيحة (1–24)';
                  return null;
                }),
            _divider(),
            _textField('أيام الصحة الجسدية السيئة (شهرياً)', _physCtrl,
                'مثال: 5 (0–30)', Icons.directions_run_outlined,
                type: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v!.isEmpty) return 'مطلوب';
                  final n = int.tryParse(v);
                  if (n == null || n < 0 || n > 30) return '(0–30)';
                  return null;
                }),
            _divider(),
            _textField('أيام الصحة النفسية السيئة (شهرياً)', _mentalCtrl,
                'مثال: 3 (0–30)', Icons.psychology_outlined,
                type: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v!.isEmpty) return 'مطلوب';
                  final n = int.tryParse(v);
                  if (n == null || n < 0 || n > 30) return '(0–30)';
                  return null;
                }),
          ]),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0EA5E9),
                disabledBackgroundColor: const Color(0xFFBAE6FD),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: _loading
                  ? const SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Icon(Icons.analytics_outlined, color: Colors.white, size: 20),
              label: Text(
                _loading ? 'جارٍ التحليل...' : 'تحليل وتوقع النتيجة',
                style: const TextStyle(
                    fontFamily: 'Cairo', fontSize: 15,
                    fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 30),
        ]),
      ),
    );
  }

  Widget _section(String title, IconData icon) => Row(children: [
    Icon(icon, size: 18, color: const Color(0xFF0EA5E9)),
    const SizedBox(width: 8),
    Text(title, style: const TextStyle(
        fontFamily: 'Cairo', fontSize: 14,
        fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
  ]);

  Widget _card(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE2E8F0)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
          blurRadius: 10, offset: const Offset(0, 3))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Divider(height: 1, color: Colors.grey.shade100),
  );

  Widget _textField(
      String label,
      TextEditingController ctrl,
      String hint,
      IconData icon, {
        TextInputType type = TextInputType.text,
        List<TextInputFormatter>? inputFormatters,
        String? Function(String?)? validator,
      }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(
            fontFamily: 'Cairo', fontSize: 12,
            fontWeight: FontWeight.w600, color: Color(0xFF374151))),
        const SizedBox(height: 7),
        TextFormField(
          controller: ctrl,
          keyboardType: type,
          inputFormatters: inputFormatters,
          validator: validator,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, color: Color(0xFF0F172A)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Color(0xFFCBD5E1)),
            prefixIcon: Icon(icon, color: const Color(0xFF94A3B8), size: 18),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 1.5)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFEF4444))),
            focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5)),
            errorStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 10, color: Color(0xFFEF4444)),
          ),
        ),
      ]);

  Widget _dropdown(
      String label,
      String value,
      List<String> values,
      List<String> labels,
      void Function(String?) onChanged) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(
            fontFamily: 'Cairo', fontSize: 12,
            fontWeight: FontWeight.w600, color: Color(0xFF374151))),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
          value: value,
          onChanged: onChanged,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 1.5)),
          ),
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Color(0xFF0F172A)),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items: List.generate(values.length, (i) => DropdownMenuItem(
            value: values[i],
            child: Text(labels[i],
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 13)),
          )),
        ),
      ]);
}
