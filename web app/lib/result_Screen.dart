import 'package:flutter/material.dart';
import 'home_screen.dart';

class ResultScreen extends StatelessWidget {
  static const String routeName = '/result';
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args =
    ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final patient = args?['patient'] as Map<String, dynamic>? ?? {};
    final token = args?['token'] as String?;

    // ✅ Backend الجديد يرجع: final_score, risk_level, clinical_score, image_score
    final finalScore = (patient['final_score'] as num?)?.toDouble();
    final clinicalScore = (patient['clinical_score'] as num?)?.toDouble();
    final imageScore = (patient['image_score'] as num?)?.toDouble();
    final riskLevel = patient['risk_level'] as String?;
    final recommendation = patient['recommendation'] as String? ?? '';
    final fusionNote = patient['fusion_note'] as String? ?? '';

    // Fallback للصيغ القديمة
    final prediction = patient['stroke_prediction'] ??
        patient['prediction'] ??
        patient['result'];
    final probability = (patient['probability'] ??
        patient['stroke_probability'] ??
        patient['confidence'] ??
        0.0);

    // ✅ حساب الـ probability الصحيح
    double probDouble;
    if (finalScore != null) {
      probDouble = finalScore;
    } else if (clinicalScore != null) {
      probDouble = clinicalScore;
    } else {
      probDouble = double.tryParse(probability.toString()) ?? 0.0;
    }

    // ✅ تحديد مستوى الخطر
    bool isHighRisk;
    String riskLabel;
    Color riskColor;
    Color riskBg;
    IconData riskIcon;

    if (riskLevel != null) {
      switch (riskLevel) {
        case 'High':
          isHighRisk = true;
          riskLabel = 'خطر عالٍ للجلطة';
          riskColor = const Color(0xFFEF4444);
          riskBg = const Color(0xFFFEF2F2);
          riskIcon = Icons.warning_amber_rounded;
          break;
        case 'Medium':
          isHighRisk = false;
          riskLabel = 'خطر متوسط';
          riskColor = const Color(0xFFF59E0B);
          riskBg = const Color(0xFFFFFBEB);
          riskIcon = Icons.info_outline_rounded;
          break;
        default:
          isHighRisk = false;
          riskLabel = 'خطر منخفض';
          riskColor = const Color(0xFF10B981);
          riskBg = const Color(0xFFECFDF5);
          riskIcon = Icons.check_circle_outline_rounded;
      }
    } else {
      isHighRisk = prediction == 1 ||
          prediction == '1' ||
          prediction == true ||
          probDouble >= 0.5;
      if (probDouble >= 0.7 || isHighRisk) {
        riskLabel = 'خطر عالٍ للجلطة';
        riskColor = const Color(0xFFEF4444);
        riskBg = const Color(0xFFFEF2F2);
        riskIcon = Icons.warning_amber_rounded;
      } else if (probDouble >= 0.4) {
        riskLabel = 'خطر متوسط';
        riskColor = const Color(0xFFF59E0B);
        riskBg = const Color(0xFFFFFBEB);
        riskIcon = Icons.info_outline_rounded;
      } else {
        riskLabel = 'خطر منخفض';
        riskColor = const Color(0xFF10B981);
        riskBg = const Color(0xFFECFDF5);
        riskIcon = Icons.check_circle_outline_rounded;
      }
    }

    final percent = (probDouble * 100).toStringAsFixed(1);

    // ✅ العوامل المساهمة من الـ API
    final rawFactors = patient['contributing_factors'];
    List<String> factors = [];
    if (rawFactors is List) {
      factors = rawFactors.map((e) => e.toString()).toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.pushReplacementNamed(
              context, HomeScreen.routeName,
              arguments: {'token': token}),
          icon: const Icon(Icons.arrow_forward_ios_rounded,
              color: Color(0xFF0F172A), size: 18),
        ),
        title: const Text('نتيجة التحليل',
            style: TextStyle(
              fontFamily: 'Cairo', fontSize: 16,
              fontWeight: FontWeight.w700, color: Color(0xFF0F172A),
            )),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Risk Result Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: riskBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: riskColor.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 70, height: 70,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: riskColor.withOpacity(0.2),
                          blurRadius: 16, offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Icon(riskIcon, color: riskColor, size: 36),
                  ),
                  const SizedBox(height: 14),
                  Text(riskLabel,
                      style: TextStyle(
                        fontFamily: 'Cairo', fontSize: 20,
                        fontWeight: FontWeight.w800, color: riskColor,
                      )),
                  const SizedBox(height: 6),
                  Text(
                    'نسبة الخطر: $percent%',
                    style: TextStyle(
                      fontFamily: 'Cairo', fontSize: 14,
                      color: riskColor.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: probDouble.clamp(0.0, 1.0),
                      backgroundColor: Colors.white,
                      valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                      minHeight: 10,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ✅ عرض الـ Scores
            if (clinicalScore != null || finalScore != null || imageScore != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (clinicalScore != null)
                      _scoreBox('السريري',
                          '${(clinicalScore * 100).toStringAsFixed(1)}%',
                          const Color(0xFF6366F1)),
                    if (imageScore != null)
                      _scoreBox('الصورة',
                          '${(imageScore * 100).toStringAsFixed(1)}%',
                          const Color(0xFF8B5CF6)),
                    if (finalScore != null)
                      _scoreBox('الإجمالي',
                          '${(finalScore * 100).toStringAsFixed(1)}%',
                          riskColor),
                  ],
                ),
              ),

            // ✅ Patient Info Card — نعرض الحقول الجديدة من الباك إند
            _infoCard('بيانات المريض', Icons.person_outline_rounded, [
              _infoRow('الاسم', patient['name']?.toString() ?? '—'),
              _infoRow('العمر', '${patient['age'] ?? '—'} سنة'),
              _infoRow('الجنس',
                  _sexLabel(patient['sex'] ?? patient['gender'])),
            ]),

            const SizedBox(height: 14),

            // ✅ المؤشرات الطبية بأسماء الحقول الجديدة
            _infoCard('المؤشرات الطبية', Icons.monitor_heart_outlined, [
              _infoRow('مؤشر كتلة الجسم (BMI)',
                  '${patient['bmi'] ?? '—'}'),
              _infoRow('التدخين',
                  _yesNoLabel(patient['smoking'])),
              _infoRow('أمراض القلب',
                  _yesNoLabel(patient['heartdisease'])),
              _infoRow('السكري',
                  _yesNoLabel(patient['diabetic'])),
              _infoRow('أمراض الكلى',
                  _yesNoLabel(patient['kidneydisease'])),
              _infoRow('صعوبة المشي',
                  _yesNoLabel(patient['diffwalking'])),
              _infoRow('الصحة العامة',
                  _genHealthLabel(patient['genhealth'])),
            ]),

            const SizedBox(height: 14),

            // ✅ بيانات نمط الحياة
            _infoCard('نمط الحياة', Icons.nights_stay_outlined, [
              _infoRow('ساعات النوم',
                  '${patient['sleeptime'] ?? '—'} ساعة'),
              _infoRow('أيام الصحة الجسدية السيئة',
                  '${patient['physicalhealth'] ?? '—'} يوم'),
              _infoRow('أيام الصحة النفسية السيئة',
                  '${patient['mentalhealth'] ?? '—'} يوم'),
            ]),

            const SizedBox(height: 14),

            // ✅ عرض العوامل المساهمة إن وُجدت
            if (factors.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: const [
                      Icon(Icons.warning_amber_rounded,
                          size: 18, color: Color(0xFFF59E0B)),
                      SizedBox(width: 8),
                      Text('العوامل المساهمة',
                          style: TextStyle(
                            fontFamily: 'Cairo', fontSize: 14,
                            fontWeight: FontWeight.w700, color: Color(0xFF0F172A),
                          )),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: factors.map((f) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
                        ),
                        child: Text(f, style: const TextStyle(
                          fontFamily: 'Cairo', fontSize: 12,
                          color: Color(0xFFD97706),
                        )),
                      )).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // ✅ ملاحظة الدمج (إن وُجدت)
            if (fusionNote.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.science_outlined,
                        size: 18, color: Color(0xFF1D4ED8)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(fusionNote,
                          style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: Color(0xFF1E40AF),
                              height: 1.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Recommendations
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: const [
                    Icon(Icons.lightbulb_outline_rounded,
                        size: 18, color: Color(0xFF0EA5E9)),
                    SizedBox(width: 8),
                    Text('التوصيات',
                        style: TextStyle(
                          fontFamily: 'Cairo', fontSize: 14,
                          fontWeight: FontWeight.w700, color: Color(0xFF0F172A),
                        )),
                  ]),
                  const SizedBox(height: 14),
                  if (recommendation.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 6, height: 6,
                            margin: const EdgeInsets.only(top: 7, left: 10),
                            decoration: BoxDecoration(
                              color: riskColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Text(recommendation,
                                style: const TextStyle(
                                  fontFamily: 'Cairo', fontSize: 13,
                                  color: Color(0xFF374151),
                                  height: 1.5,
                                )),
                          ),
                        ],
                      ),
                    ),
                  ..._getRecommendations(isHighRisk, probDouble, patient)
                      .map((rec) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 6, height: 6,
                          margin: const EdgeInsets.only(top: 7, left: 10),
                          decoration: BoxDecoration(
                            color: riskColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(rec,
                              style: const TextStyle(
                                fontFamily: 'Cairo', fontSize: 13,
                                color: Color(0xFF374151),
                                height: 1.5,
                              )),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pushReplacementNamed(
                      context, HomeScreen.routeName,
                      arguments: {'token': token}),
                  icon: const Icon(Icons.home_outlined,
                      size: 18, color: Color(0xFF0EA5E9)),
                  label: const Text('الرئيسية',
                      style: TextStyle(
                        fontFamily: 'Cairo', fontSize: 14,
                        fontWeight: FontWeight.w600, color: Color(0xFF0EA5E9),
                      )),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF0EA5E9)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushReplacementNamed(
                      context, '/add-patient',
                      arguments: {'token': token},
                    );
                  },
                  icon: const Icon(Icons.person_add_outlined,
                      size: 18, color: Colors.white),
                  label: const Text('مريض جديد',
                      style: TextStyle(
                        fontFamily: 'Cairo', fontSize: 14,
                        fontWeight: FontWeight.w600, color: Colors.white,
                      )),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _scoreBox(String label, String value, Color color) => Column(
    children: [
      Text(label, style: const TextStyle(
        fontFamily: 'Cairo', fontSize: 11, color: Color(0xFF94A3B8),
      )),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(
        fontFamily: 'Cairo', fontSize: 20,
        fontWeight: FontWeight.w800, color: color,
      )),
    ],
  );

  Widget _infoCard(String title, IconData icon, List<Widget> rows) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8, offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 17, color: const Color(0xFF0EA5E9)),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                    fontFamily: 'Cairo', fontSize: 14,
                    fontWeight: FontWeight.w700, color: Color(0xFF0F172A),
                  )),
            ]),
            const SizedBox(height: 14),
            ...rows,
          ],
        ),
      );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
              fontFamily: 'Cairo', fontSize: 13,
              color: Color(0xFF94A3B8), fontWeight: FontWeight.w400,
            )),
        Text(value,
            style: const TextStyle(
              fontFamily: 'Cairo', fontSize: 13,
              color: Color(0xFF0F172A), fontWeight: FontWeight.w600,
            )),
      ],
    ),
  );

  String _sexLabel(dynamic v) {
    if (v == 'Male' || v == 'male') return 'ذكر';
    if (v == 'Female' || v == 'female') return 'أنثى';
    return v?.toString() ?? '—';
  }

  String _yesNoLabel(dynamic v) {
    if (v == 'Yes' || v == 'yes' || v == 1 || v == true) return 'نعم';
    if (v == 'No' || v == 'no' || v == 0 || v == false) return 'لا';
    return '—';
  }

  String _genHealthLabel(dynamic v) {
    switch (v) {
      case 'Excellent': return 'ممتاز';
      case 'Very good': return 'جيد جداً';
      case 'Good': return 'جيد';
      case 'Fair': return 'مقبول';
      case 'Poor': return 'سيئ';
      default: return v?.toString() ?? '—';
    }
  }

  List<String> _getRecommendations(
      bool isHighRisk, double prob, Map patient) {
    if (isHighRisk || prob >= 0.7) {
      return [
        'استشارة طبيب أعصاب فوراً وإجراء الفحوصات اللازمة.',
        'مراقبة ضغط الدم ومستوى السكر بشكل يومي.',
        'الابتعاد تاماً عن التدخين والكحول.',
        'اتباع نظام غذائي صحي وخفض الدهون والأملاح.',
        'ممارسة الرياضة الخفيفة تحت إشراف طبي.',
      ];
    } else if (prob >= 0.4) {
      return [
        'زيارة الطبيب بشكل دوري كل 3 أشهر.',
        'الحفاظ على وزن صحي ومراقبة مؤشر كتلة الجسم.',
        'الإقلاع عن التدخين إن وُجد.',
        'ممارسة الرياضة المعتدلة 30 دقيقة يومياً.',
      ];
    } else {
      return [
        'الاستمرار في نمط الحياة الصحي الحالي.',
        'إجراء فحوصات دورية سنوية.',
        'الحفاظ على النشاط البدني والتغذية السليمة.',
      ];
    }
  }
}
