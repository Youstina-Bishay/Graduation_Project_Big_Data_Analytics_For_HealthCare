import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'app_theme.dart';
import 'models.dart';
import 'api_service.dart';
import 'widgets.dart';

class DashboardScreen extends StatefulWidget {
  final String token;
  const DashboardScreen({super.key, required this.token});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardStats?  _stats;
  List<Prediction> _recent = [];
  bool             _loading = true;
  bool             _serverOnline = false;
  String?          _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    _serverOnline = await ApiService.healthCheck();
    if (_serverOnline) {
      try {
        final stats = await ApiService.getDashboard(widget.token);
        final preds = await ApiService.getPredictions(widget.token);
        if (mounted) {
          setState(() {
            _stats  = stats;
            _recent = preds.take(5).toList();
          });
        }
      } on ApiException catch (e) {
        if (mounted) setState(() => _error = e.message);
      } catch (e) {
        if (mounted) setState(() => _error = 'حدث خطأ: $e');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_serverOnline)
              _alertBanner(
                icon: Icons.wifi_off_rounded,
                message: 'Server offline — showing demo data',
                color: AppColors.warn,
              ),
            if (_error != null)
              _alertBanner(
                icon: Icons.error_outline_rounded,
                message: _error!,
                color: AppColors.danger,
              ),
            _buildStatsGrid(),
            const SizedBox(height: 16),
            LayoutBuilder(builder: (_, box) {
              if (box.maxWidth > 700) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildRiskChart()),
                    const SizedBox(width: 16),
                    Expanded(child: _buildFactorsCard()),
                  ],
                );
              }
              return Column(
                children: [
                  _buildRiskChart(),
                  const SizedBox(height: 16),
                  _buildFactorsCard(),
                ],
              );
            }),
            const SizedBox(height: 16),
            _buildRecentTable(),
          ],
        ),
      ),
    );
  }

  Widget _alertBanner({required IconData icon, required String message, required Color color}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: TextStyle(color: color, fontSize: 13))),
      ]),
    );
  }

  Widget _buildStatsGrid() {
    final s = _stats;
    return LayoutBuilder(builder: (_, box) {
      final cols = box.maxWidth > 800 ? 4 : box.maxWidth > 500 ? 2 : 2;
      final aspect = box.maxWidth > 800 ? 2.2 : box.maxWidth > 500 ? 2.4 : 2.0;
      return GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: aspect,
        children: [
          StatCard(
            label: 'Total Patients',
            value: _loading ? '—' : '${s?.totalPatients ?? 0}',
            sub: 'All registered',
            accentColor: AppColors.accent,
            icon: Icons.people_alt_rounded,
          ),
          StatCard(
            label: 'Predictions',
            value: _loading ? '—' : '${s?.totalPredictions ?? 0}',
            sub: 'Total runs',
            accentColor: AppColors.accent2,
            icon: Icons.analytics_rounded,
          ),
          StatCard(
            label: 'High Risk',
            value: _loading ? '—' : '${s?.highRisk ?? 0}',
            sub: 'Need attention',
            accentColor: AppColors.danger,
            icon: Icons.warning_rounded,
          ),
          StatCard(
            label: 'Avg Final Score',
            value: _loading ? '—' : (s?.avgFinal ?? 0.0).toStringAsFixed(2),
            sub: 'Model v1.0',
            accentColor: AppColors.ok,
            icon: Icons.score_rounded,
          ),
        ],
      );
    });
  }

  Widget _buildRiskChart() {
    final high  = _stats?.highRisk   ?? 0;
    final med   = _stats?.mediumRisk ?? 0;
    final low   = _stats?.lowRisk    ?? 0;
    final total = high + med + low;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Risk Distribution',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
          const Text('All predictions',
              style: TextStyle(fontSize: 12, color: AppColors.text2)),
          const SizedBox(height: 20),
          if (total == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: Text('No predictions yet',
                  style: TextStyle(color: AppColors.text2, fontSize: 13))),
            )
          else
            Row(children: [
              SizedBox(
                width: 120,
                height: 120,
                child: PieChart(PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 34,
                  sections: [
                    PieChartSectionData(value: high.toDouble(),
                        color: const Color(0xFFF87171), radius: 24, showTitle: false),
                    PieChartSectionData(value: med.toDouble(),
                        color: const Color(0xFFFBBF24), radius: 24, showTitle: false),
                    PieChartSectionData(value: low.toDouble(),
                        color: const Color(0xFF34D399), radius: 24, showTitle: false),
                  ],
                )),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _legendItem('High Risk',   high, const Color(0xFFF87171)),
                    const SizedBox(height: 10),
                    _legendItem('Medium Risk', med,  const Color(0xFFFBBF24)),
                    const SizedBox(height: 10),
                    _legendItem('Low Risk',    low,  const Color(0xFF34D399)),
                    const SizedBox(height: 10),
                    Text('Total: $total',
                        style: const TextStyle(fontSize: 11, color: AppColors.text2)),
                  ],
                ),
              ),
            ]),
        ],
      ),
    );
  }

  Widget _legendItem(String label, int count, Color color) {
    return Row(children: [
      Container(width: 8, height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.text2)),
      const SizedBox(width: 12),
      Text('$count',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text)),
    ]);
  }

  Widget _buildFactorsCard() {
    final Map<String, int> factorCount = {};
    for (final p in _recent) {
      for (final f in p.contributingFactors) {
        factorCount[f] = (factorCount[f] ?? 0) + 1;
      }
    }
    final sorted = factorCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();

    final colors = [
      AppColors.accent, AppColors.accent2, AppColors.danger, AppColors.warn, AppColors.ok,
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Contributing Factors',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
          const Text('Most common in recent predictions',
              style: TextStyle(fontSize: 12, color: AppColors.text2)),
          const SizedBox(height: 20),
          if (top.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: Text('No data yet',
                  style: TextStyle(color: AppColors.text2, fontSize: 13))),
            )
          else
            ...top.asMap().entries.map((e) {
              final idx   = e.key;
              final entry = e.value;
              final pct   = entry.value / top.first.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  SizedBox(
                    width: 80,
                    child: Text(entry.key,
                        style: const TextStyle(fontSize: 11, color: AppColors.text2),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pct,
                        backgroundColor: AppColors.surface2,
                        valueColor: AlwaysStoppedAnimation(colors[idx % colors.length]),
                        minHeight: 7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 32,
                    child: Text('${entry.value}×',
                        style: const TextStyle(fontSize: 11, color: AppColors.text2,
                            fontFamily: 'monospace')),
                  ),
                ]),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildRecentTable() {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Recent Predictions',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                Text('Latest results',
                    style: TextStyle(fontSize: 12, color: AppColors.text2)),
              ]),
              TextButton(onPressed: _load, child: const Text('Refresh')),
            ]),
          ),
          const Divider(height: 1),
          if (_recent.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: EmptyState(message: 'No predictions yet', icon: Icons.bar_chart_rounded),
            )
          else
            LayoutBuilder(builder: (_, box) {
              // On narrow screens, use a simpler ListView instead of Table
              if (box.maxWidth < 600) {
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _recent.length,
                  itemBuilder: (_, i) => _mobileRow(_recent[i]),
                );
              }
              return Table(
                columnWidths: const {
                  0: FlexColumnWidth(3),
                  1: FixedColumnWidth(50),
                  2: FixedColumnWidth(80),
                  3: FixedColumnWidth(80),
                  4: FixedColumnWidth(80),
                  5: FixedColumnWidth(90),
                  6: FixedColumnWidth(100),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: AppColors.surface2),
                    children: ['Patient','Age','Clinical','Image','Final','Risk','Date']
                        .map((h) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Text(h.toUpperCase(),
                          style: const TextStyle(fontSize: 10, color: AppColors.text2,
                              fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                    ))
                        .toList(),
                  ),
                  ..._recent.map((p) => TableRow(children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        PatientAvatar(p.patient.initials, size: 30),
                        const SizedBox(width: 10),
                        Flexible(child: Text(p.patient.fullName,
                            style: const TextStyle(fontSize: 13, color: AppColors.text,
                                fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis)),
                      ]),
                    ),
                    _cell('${p.patient.age}'),
                    _cell(p.clinicalScore?.toStringAsFixed(2) ?? '—', mono: true),
                    _cell(p.imageScore?.toStringAsFixed(2) ?? '—', mono: true),
                    _cell(p.finalScore.toStringAsFixed(2), mono: true, bold: true),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      child: RiskBadge(p.riskLevel),
                    ),
                    _cell(p.createdAt, muted: true, small: true),
                  ])),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _mobileRow(Prediction p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(children: [
        PatientAvatar(p.patient.initials, size: 32),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.patient.fullName,
                style: const TextStyle(fontSize: 13, color: AppColors.text,
                    fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis),
            Text('Score: ${p.finalScore.toStringAsFixed(2)}  •  ${p.patient.age}y',
                style: const TextStyle(fontSize: 11, color: AppColors.text2)),
          ],
        )),
        RiskBadge(p.riskLevel),
      ]),
    );
  }

  Widget _cell(String text, {bool mono = false, bool bold = false, bool muted = false, bool small = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Text(text,
          style: TextStyle(
            fontSize: small ? 11 : 13,
            color: muted ? AppColors.text2 : AppColors.text,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            fontFamily: mono ? 'monospace' : null,
          )),
    );
  }
}
