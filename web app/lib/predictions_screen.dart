import 'package:flutter/material.dart';
import 'widgets.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'models.dart';

class PredictionsScreen extends StatefulWidget {
  final String token;
  const PredictionsScreen({super.key, required this.token});

  @override
  State<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends State<PredictionsScreen> {
  List<Prediction> _all = [];
  List<Prediction> _filtered = [];
  bool _loading = true;
  String _filter = 'All';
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
      final preds = await ApiService.getPredictions(widget.token, _filter);
      if (mounted) setState(() => _all = preds);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _all = [];
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'تعذّر التحميل: $e';
          _all = [];
        });
      }
    }
    _applyFilter(_filter);
    if (mounted) setState(() => _loading = false);
  }

  void _applyFilter(String f) {
    setState(() {
      _filter = f;
      _filtered =
      f == 'All' ? _all : _all.where((p) => p.riskLevel == f).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              _filterTab('All'),
              const SizedBox(width: 6),
              _filterTab('High'),
              const SizedBox(width: 6),
              _filterTab('Medium'),
              const SizedBox(width: 6),
              _filterTab('Low'),
              const Spacer(),
              Text('${_filtered.length} results',
                  style: const TextStyle(
                      color: AppColors.text2, fontSize: 13)),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded,
                    size: 18, color: AppColors.text2),
                tooltip: 'Refresh',
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border:
                Border.all(color: AppColors.danger.withOpacity(0.3)),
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
          Expanded(
            child: _loading
                ? const Center(
                child: CircularProgressIndicator(
                    color: AppColors.accent))
                : AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildHeader(),
                  const Divider(height: 1),
                  Expanded(
                    child: _filtered.isEmpty
                        ? const EmptyState(
                        message: 'No predictions found',
                        icon: Icons.bar_chart_rounded)
                        : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) =>
                      const Divider(height: 1),
                      itemBuilder: (_, i) =>
                          _buildRow(_filtered[i]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterTab(String label) {
    final active = _filter == label;
    return GestureDetector(
      onTap: () {
        _applyFilter(label);
        // إعادة جلب من الـ API بفلتر صحيح
        _load();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : AppColors.surface2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: active ? AppColors.border2 : Colors.transparent),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                color: active ? AppColors.text : AppColors.text2,
                fontWeight: active
                    ? FontWeight.w600
                    : FontWeight.w400)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.surface2,
      child: Row(
        children: [
          _hcell('ID', flex: 1),
          _hcell('Patient', flex: 3),
          _hcell('Age', flex: 1),
          _hcell('Clinical', flex: 1),
          _hcell('Image', flex: 1),
          _hcell('Final', flex: 1),
          _hcell('Risk', flex: 1),
          _hcell('Date', flex: 2),
        ],
      ),
    );
  }

  Widget _hcell(String t, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(t.toUpperCase(),
            style: const TextStyle(
                fontSize: 10,
                color: AppColors.text2,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8)),
      ),
    );
  }

  Widget _buildRow(Prediction p) {
    return InkWell(
      onTap: () => _showDetail(p),
      hoverColor: AppColors.surface2,
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 14),
              child: Text('#${p.id}',
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.text2,
                      fontFamily: 'monospace')),
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  PatientAvatar(p.patient.initials, size: 30),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(p.patient.fullName,
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.text,
                            fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
          _dcell('${p.patient.age}'),
          _dcell(p.clinicalScore?.toStringAsFixed(2) ?? '—',
              mono: true),
          _dcell(p.imageScore?.toStringAsFixed(2) ?? '—', mono: true),
          _dcell(p.finalScore.toStringAsFixed(2),
              mono: true, bold: true),
          Expanded(
            flex: 1,
            child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                child: RiskBadge(p.riskLevel)),
          ),
          _dcell(p.createdAt, muted: true, small: true, flex: 2),
        ],
      ),
    );
  }

  Widget _dcell(String t,
      {bool mono = false,
        bool bold = false,
        bool muted = false,
        bool small = false,
        int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Text(t,
            style: TextStyle(
              fontSize: small ? 11 : 13,
              color: muted ? AppColors.text2 : AppColors.text,
              fontWeight:
              bold ? FontWeight.w700 : FontWeight.w400,
              fontFamily: mono ? 'monospace' : null,
            )),
      ),
    );
  }

  void _showDetail(Prediction p) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border)),
        child: SizedBox(
          width: 520,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PatientAvatar(p.patient.initials, size: 44),
                    const SizedBox(width: 14),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.patient.fullName,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text)),
                          Text('Prediction #${p.id}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.text2)),
                        ]),
                    const Spacer(),
                    RiskBadge(p.riskLevel),
                    const SizedBox(width: 10),
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close,
                            color: AppColors.text2)),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceEvenly,
                    children: [
                      _scoreDetail('Clinical',
                          p.clinicalScore?.toStringAsFixed(2) ?? '—'),
                      Container(
                          width: 1,
                          height: 40,
                          color: AppColors.border),
                      _scoreDetail('Image',
                          p.imageScore?.toStringAsFixed(2) ?? 'N/A'),
                      Container(
                          width: 1,
                          height: 40,
                          color: AppColors.border),
                      _scoreDetail(
                          'Final', p.finalScore.toStringAsFixed(2),
                          color: AppColors.riskColor(p.riskLevel)),
                    ],
                  ),
                ),
                if (p.contributingFactors.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Factors',
                      style: TextStyle(
                          color: AppColors.text2,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: p.contributingFactors
                        .map((f) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.warn.withOpacity(0.1),
                          borderRadius:
                          BorderRadius.circular(6),
                          border: Border.all(
                              color: AppColors.warn
                                  .withOpacity(0.3))),
                      child: Text(f,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.warn)),
                    ))
                        .toList(),
                  ),
                ],
                if (p.recommendation.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Recommendation',
                      style: TextStyle(
                          color: AppColors.text2,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(p.recommendation,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.text2,
                          height: 1.5)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreDetail(String label, String value, {Color? color}) {
    return Column(children: [
      Text(label,
          style:
          const TextStyle(fontSize: 11, color: AppColors.text2)),
      const SizedBox(height: 4),
      Text(value,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color ?? AppColors.text,
              fontFamily: 'monospace')),
    ]);
  }
}
