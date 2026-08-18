import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../api_service.dart';
import 'admin_shell.dart';
import 'api_service.dart' hide ApiException;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  String? _loadError;

  int _totalPatients = 0;
  int _totalPredictions = 0;
  int _riskHigh = 0;
  int _riskMedium = 0;
  int _riskLow = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final body = await ApiServiceAdmin.instance.fetchDashboardOverview();
      final stats = body['statistics'] as Map<String, dynamic>? ?? {};
      final risk = stats['risk_distribution'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _totalPatients = _asInt(stats['total_patients']);
        _totalPredictions = _asInt(stats['total_predictions']);
        _riskHigh = _asInt(risk['high']);
        _riskMedium = _asInt(risk['medium']);
        _riskLow = _asInt(risk['low']);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e is ApiException ? e.message : 'Failed to load dashboard';
        _isLoading = false;
      });
    }
  }

  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  int get _totalRisk => _riskHigh + _riskMedium + _riskLow;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBar(title: 'Dashboard'),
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
            onPressed: _load,
            child: const Text('Retry', style: TextStyle(color: AppColorsAdmin.primary, fontFamily: 'Cairo')),
          ),
        ],
      ));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Spacer(),
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16, color: AppColorsAdmin.primary),
              label: const Text('Refresh', style: TextStyle(fontFamily: 'Cairo', color: AppColorsAdmin.primary)),
            ),
          ]),
          _buildKpiRow(),
          const SizedBox(height: 16),
          _RiskDistributionCard(
            high: _riskHigh,
            medium: _riskMedium,
            low: _riskLow,
            total: _totalRisk,
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow() {
    final kpis = [
      _KpiData(
        'Total Patients',
        '$_totalPatients',
        Icons.people_rounded,
        AppColorsAdmin.success,
        'Registered on platform',
      ),
      _KpiData(
        'Total Predictions',
        '$_totalPredictions',
        Icons.auto_awesome_rounded,
        AppColorsAdmin.primary,
        'Stroke risk predictions made',
      ),
      _KpiData(
        'High Risk Cases',
        '$_riskHigh',
        Icons.warning_amber_rounded,
        AppColorsAdmin.danger,
        'Flagged as high risk',
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 300,
        mainAxisExtent: 128,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: kpis.length,
      itemBuilder: (ctx, i) => _KpiCard(data: kpis[i]),
    );
  }
}

class _KpiData {
  final String label, value, subtitle;
  final IconData icon;
  final Color color;

  const _KpiData(this.label, this.value, this.icon, this.color, this.subtitle);
}

class _KpiCard extends StatelessWidget {
  final _KpiData data;

  const _KpiCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColorsAdmin.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColorsAdmin.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            width: 40,
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: data.color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColorsAdmin.textSecondary,
                        fontFamily: 'Cairo',
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.value,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColorsAdmin.textPrimary,
                        fontFamily: 'Cairo',
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: data.color,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: data.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(data.icon, color: data.color, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Risk distribution card (donut chart from real data) ───────

class _RiskDistributionCard extends StatelessWidget {
  final int high, medium, low, total;
  const _RiskDistributionCard({
    required this.high,
    required this.medium,
    required this.low,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final slices = total == 0
        ? <_PieSlice>[]
        : [
            _PieSlice('High Risk', high / total, AppColorsAdmin.danger),
            _PieSlice('Medium Risk', medium / total, AppColorsAdmin.warning),
            _PieSlice('Low Risk', low / total, AppColorsAdmin.success),
          ].where((s) => s.value > 0).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColorsAdmin.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColorsAdmin.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Patient Risk Distribution',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              fontFamily: 'Cairo',
              color: AppColorsAdmin.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('No prediction data yet', style: TextStyle(
                  color: AppColorsAdmin.textMuted, fontFamily: 'Cairo',
                )),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CustomPaint(
                    painter: _PieChartPainter(slices, total),
                    size: Size.infinite,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RiskRow('High Risk', high, total, AppColorsAdmin.danger),
                      const SizedBox(height: 12),
                      _RiskRow('Medium Risk', medium, total, AppColorsAdmin.warning),
                      const SizedBox(height: 12),
                      _RiskRow('Low Risk', low, total, AppColorsAdmin.success),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RiskRow extends StatelessWidget {
  final String label;
  final int count, total;
  final Color color;
  const _RiskRow(this.label, this.count, this.total, this.color);

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : (count / total * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 13, fontFamily: 'Cairo', color: AppColorsAdmin.textSecondary)),
          const Spacer(),
          Text('$count ($pct%)', style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'Cairo', color: color,
          )),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : count / total,
            backgroundColor: color.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _PieSlice {
  final String label;
  final double value;
  final Color color;

  const _PieSlice(this.label, this.value, this.color);
}

class _PieChartPainter extends CustomPainter {
  final List<_PieSlice> slices;
  final int total;

  const _PieChartPainter(this.slices, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    double startAngle = -math.pi / 2;

    for (final slice in slices) {
      final sweepAngle = slice.value * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        Paint()
          ..color = slice.color
          ..style = PaintingStyle.fill,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        Paint()
          ..color = AppColorsAdmin.bgCard
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      startAngle += sweepAngle;
    }

    // center hole
    canvas.drawCircle(center, radius * 0.52, Paint()..color = AppColorsAdmin.bgCard);

    final span = TextSpan(
      text: '$total\npredictions',
      style: const TextStyle(
        color: AppColorsAdmin.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        fontFamily: 'Cairo',
      ),
    );
    final tp = TextPainter(
      text: span,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) =>
      oldDelegate.slices != slices || oldDelegate.total != total;
}
