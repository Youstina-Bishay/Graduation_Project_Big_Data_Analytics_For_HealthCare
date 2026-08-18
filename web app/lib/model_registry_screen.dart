import 'package:flutter/material.dart';
import 'api_service.dart';
import 'models.dart';

// ══════════════════════════════════════════════════════════════
//  MODEL REGISTRY SCREEN  — Self-Evolving AI System
// ══════════════════════════════════════════════════════════════
class ModelRegistryScreen extends StatefulWidget {
  static const String routeName = '/model-registry';
  final String token;
  const ModelRegistryScreen({super.key, required this.token});

  @override
  State<ModelRegistryScreen> createState() => _ModelRegistryScreenState();
}

class _ModelRegistryScreenState extends State<ModelRegistryScreen> {
  // ── Colors ──
  static const _bg       = Color(0xFF060B18);
  static const _surface  = Color(0xFF0A1120);
  static const _card     = Color(0xFF111B30);
  static const _cardDeep = Color(0xFF0D1628);
  static const _border   = Color(0xFF151F35);
  static const _border2  = Color(0xFF1E2E4A);
  static const _border3  = Color(0xFF1A2740);
  static const _accent   = Color(0xFF0EA5E9);
  static const _accentG  = Color(0xFF38BDF8);
  static const _text     = Color(0xFFF1F5F9);
  static const _textSec  = Color(0xFF94A3B8);
  static const _textMut  = Color(0xFF475569);
  static const _green    = Color(0xFF34D399);
  static const _greenBg  = Color(0x2010B981);
  static const _red      = Color(0xFFF87171);
  static const _redBg    = Color(0x20EF4444);
  static const _amber    = Color(0xFFFCD34D);
  static const _amberBg  = Color(0x20F59E0B);
  static const _purple   = Color(0xFFA78BFA);
  static const _purpleBg = Color(0x207C3AED);

  bool    _loading = true;
  String? _error;
  Map<String, dynamic>? _data;
  List<ModelVersionInfo> _versions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getModelRegistry(widget.token);
      final rawVersions = (data['versions'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _data = data;
          _versions = rawVersions
              .map((e) => ModelVersionInfo.fromJson(e as Map<String, dynamic>))
              .toList();
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _rollback(String versionName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _border2),
        ),
        title: Text('Rollback to $versionName',
            style: const TextStyle(fontFamily: 'Cairo', color: _text, fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to rollback to version $versionName?\nThe active model will be changed immediately.',
          style: const TextStyle(fontFamily: 'Cairo', color: _textSec, height: 1.6),
          textDirection: TextDirection.ltr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Cairo', color: _textSec)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _amber,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Execute Rollback',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.black87)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ApiService.rollbackModel(versionName: versionName, token: widget.token);
      _showSnack('Rollback to $versionName completed successfully');
      _load();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('An error occurred: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: isError ? _red : _green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_forward_ios_rounded, color: _textSec, size: 16),
        ),
        title: const Text('AI Model Registry',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 15,
                fontWeight: FontWeight.w700, color: _text)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, color: _textSec),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accent, strokeWidth: 2.5))
          : _error != null
          ? _buildError()
          : RefreshIndicator(
        onRefresh: _load,
        color: _accent,
        backgroundColor: _card,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildStatusBanner(),
              const SizedBox(height: 20),
              _buildProgressCard(),
              const SizedBox(height: 20),
              _buildVersionsList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    final activeVersion = _data?['active_version']?.toString() ?? '—';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_purple.withOpacity(.15), _accent.withOpacity(.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _purple.withOpacity(.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: _purpleBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.smart_toy_rounded, color: _purple, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Current Active Model',
                    style: TextStyle(fontFamily: 'Cairo', fontSize: 12, color: _textSec)),
                const SizedBox(height: 4),
                Text(activeVersion,
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 22,
                        fontWeight: FontWeight.w800, color: _purple)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _greenBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _green.withOpacity(.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 8, color: _green),
                SizedBox(width: 6),
                Text('Active', style: TextStyle(fontFamily: 'Cairo', fontSize: 12,
                    color: _green, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard() {
    final pending    = (_data?['pending_cases'] as num?)?.toInt() ?? 0;
    final threshold  = (_data?['retrain_threshold'] as num?)?.toInt() ?? 50;
    final remaining  = (_data?['cases_until_retrain'] as num?)?.toInt() ?? threshold;
    final progress   = pending / threshold;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: _amberBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: _amber, size: 16),
            ),
            const SizedBox(width: 12),
            const Text('Auto-Retraining Progress',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 14,
                    fontWeight: FontWeight.w700, color: _text)),
          ]),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$pending',
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 28,
                          fontWeight: FontWeight.w800, color: _amber)),
                  const Text('Confirmed Cases',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _textMut)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('$remaining',
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 28,
                          fontWeight: FontWeight.w800, color: _textSec)),
                  const Text('Remaining to Train',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _textMut)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$threshold',
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 28,
                          fontWeight: FontWeight.w800, color: _textSec)),
                  const Text('Target',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _textMut)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: _border3,
              valueColor: AlwaysStoppedAnimation<Color>(
                  pending >= threshold ? _green : _amber),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pending >= threshold
                ? '✅ Target reached — auto-retraining will begin'
                : '$remaining cases remaining until auto-retraining',
            style: TextStyle(
                fontFamily: 'Cairo', fontSize: 12,
                color: pending >= threshold ? _green : _textMut),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _cardDeep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border3),
            ),
            child: const Text(
              'Every confirmed diagnosis is saved to the database.\nOnce the required number is reached, the model retrains itself automatically without any intervention.',
              textDirection: TextDirection.ltr,
              style: TextStyle(fontFamily: 'Cairo', fontSize: 12,
                  color: _textSec, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVersionsList() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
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
                  color: _accent.withOpacity(.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.history_rounded, size: 16, color: _accentG),
              ),
              const SizedBox(width: 10),
              const Text('Version History',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13,
                      fontWeight: FontWeight.w700, color: _textSec)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _border2),
                ),
                child: Text('${_versions.length}',
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 11,
                        fontWeight: FontWeight.w600, color: _textMut)),
              ),
            ]),
          ),
          Container(height: 1, color: _border),
          if (_versions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text('No versions registered yet',
                    style: TextStyle(fontFamily: 'Cairo', color: _textMut)),
              ),
            )
          else
            ...(_versions.asMap().entries.map((entry) =>
                _versionCard(entry.value, entry.key))),
        ],
      ),
    );
  }

  Widget _versionCard(ModelVersionInfo v, int index) {
    final isActive = v.isActive;
    final statusColor = isActive ? _green : v.status == 'failed' ? _red : _textMut;
    final statusBg    = isActive ? _greenBg : v.status == 'failed' ? _redBg : _cardDeep;
    final statusLabel = isActive ? 'Active' : v.status == 'failed' ? 'Failed' : 'Saved';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive ? _purpleBg : _cardDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isActive ? _purple.withOpacity(.3) : _border3),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: isActive ? _purpleBg : _card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isActive ? _purple.withOpacity(.4) : _border2),
                ),
                child: Center(
                  child: Text(v.versionName,
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isActive ? _purple : _textSec)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(v.versionName,
                            style: TextStyle(fontFamily: 'Cairo', fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isActive ? _purple : _text)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: statusColor.withOpacity(.3)),
                          ),
                          child: Text(statusLabel,
                              style: TextStyle(fontFamily: 'Cairo', fontSize: 10,
                                  color: statusColor, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${v.casesCount} training cases  •  ${v.trainedAt}',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _textMut)),
                  ],
                ),
              ),
              // Accuracy badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${v.accuracy.toStringAsFixed(1)}%',
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 20,
                          fontWeight: FontWeight.w800, color: _accentG)),
                  const Text('Accuracy',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 10, color: _textMut)),
                ],
              ),
            ],
          ),
          if (v.notes != null && v.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _border2),
              ),
              child: Text(v.notes!,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 11,
                      color: _textSec, height: 1.4)),
            ),
          ],
          if (!isActive) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _rollback(v.versionName),
                icon: const Icon(Icons.history_rounded, size: 14, color: _amber),
                label: Text('Rollback to ${v.versionName}',
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: _amber)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  side: BorderSide(color: _amber.withOpacity(.4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildError() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline_rounded, size: 48, color: _red),
      const SizedBox(height: 12),
      Text(_error ?? 'An error occurred',
          style: const TextStyle(fontFamily: 'Cairo', color: _textSec)),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: _load,
        style: ElevatedButton.styleFrom(backgroundColor: _accent),
        child: const Text('Retry',
            style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
      ),
    ]),
  );
}