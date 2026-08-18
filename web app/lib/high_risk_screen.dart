import 'package:flutter/material.dart';
import 'package:project_final_strok/patientDetailScreen.dart';
import 'widgets.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'models.dart';

class HighRiskScreen extends StatefulWidget {
  final String token;
  const HighRiskScreen({super.key, required this.token});

  @override
  State<HighRiskScreen> createState() => _HighRiskScreenState();
}

class _HighRiskScreenState extends State<HighRiskScreen> {
  List<Prediction> _predictions = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final preds = await ApiService.getHighRiskPredictions(widget.token);
      if (mounted) setState(() => _predictions = preds);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _predictions = [];
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'تعذّر التحميل: $e';
          _predictions = [];
        });
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _reviewPatient(Prediction p) {
    Navigator.pushNamed(
      context,
      PatientDetailScreen.routeName,
      arguments: {
        'token': widget.token,
        'patient_id': p.patient.id,
      },
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.danger,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.danger.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                        color: AppColors.danger, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_predictions.length} patients require immediate attention — final score above 0.75',
                      style: const TextStyle(
                          color: Color(0xFFF87171),
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.danger.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.danger, size: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_error!,
                          style: const TextStyle(
                              color: AppColors.danger, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_loading)
              const Center(
                  child: CircularProgressIndicator(color: AppColors.danger))
            else if (_predictions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: EmptyState(
                    message: 'لا يوجد مرضى عاليون الخطورة حالياً',
                    icon: Icons.check_circle_outline_rounded),
              )
            else
              ...(_predictions.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildCard(p),
              ))),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(Prediction p) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                PatientAvatar(p.patient.initials, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.patient.fullName,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text)),
                      const SizedBox(height: 2),
                      Text(
                          '${p.patient.age} years • ${p.patient.sex}',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.text2)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(p.finalScore.toStringAsFixed(2),
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFF87171),
                            letterSpacing: -2)),
                    const RiskBadge('High'),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Factors',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.text2,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: p.contributingFactors
                            .map((f) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: AppColors.warn
                                  .withOpacity(0.1),
                              borderRadius:
                              BorderRadius.circular(6)),
                          child: Text(f,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.warn)),
                        ))
                            .toList(),
                      ),
                      if (p.recommendation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(p.recommendation,
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.text2,
                                height: 1.4)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Column(
                  children: [
                    Row(
                      children: [
                        _scoreChip('Clinical',
                            p.clinicalScore?.toStringAsFixed(2) ?? '—'),
                        const SizedBox(width: 8),
                        _scoreChip('Image',
                            p.imageScore?.toStringAsFixed(2) ?? 'N/A'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      // ✅ Review Patient — يفتح صفحة تفاصيل المريض
                      onPressed: () => _reviewPatient(p),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        AppColors.danger.withOpacity(0.15),
                        foregroundColor: AppColors.danger,
                        elevation: 0,
                      ),
                      child: const Text('Review Patient'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreChip(String label, String value) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.text2)),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  fontFamily: 'monospace')),
        ],
      ),
    );
  }
}
