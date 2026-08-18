import 'package:flutter/material.dart';
import 'api_service.dart';
import 'models.dart';

// ══════════════════════════════════════════════════════════════
//  MY PRESCRIPTIONS SCREEN — Doctor's Own Prescriptions
// ══════════════════════════════════════════════════════════════
class MyPrescriptionsScreen extends StatefulWidget {
  static const String routeName = '/my-prescriptions';
  final String token;
  const MyPrescriptionsScreen({super.key, required this.token});

  @override
  State<MyPrescriptionsScreen> createState() => _MyPrescriptionsScreenState();
}

class _MyPrescriptionsScreenState extends State<MyPrescriptionsScreen> {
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
  static const _red      = Color(0xFFF87171);
  static const _redBg    = Color(0x20EF4444);
  static const _gold     = Color(0xFFD97706);
  static const _goldBg   = Color(0x11854D0E);

  bool              _loading      = true;
  String?           _error;
  List<Prescription> _prescriptions = [];
  String            _searchQuery   = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await ApiService.getMyPrescriptions(widget.token);
      if (mounted) setState(() => _prescriptions = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _editPrescription(Prescription rx) async {
    final ctrl  = TextEditingController(text: rx.prescriptionText);
    bool saving = false;
    String? err;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _border2),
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
                        color: _accent.withOpacity(.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_rounded, color: _accentG, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Text('Edit Prescription #${rx.id}',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 16,
                            fontWeight: FontWeight.w800, color: _text)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _textMut, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: _cardDeep,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border3),
                    ),
                    child: TextField(
                      controller: ctrl,
                      maxLines: 6,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 14,
                          color: _text, height: 1.6),
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.all(14),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(err!, style: const TextStyle(fontFamily: 'Cairo', color: _red, fontSize: 12)),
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
                            side: const BorderSide(color: _border2),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(fontFamily: 'Cairo', color: _textSec)),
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
                              id: rx.id,
                              prescriptionText: txt,
                              token: widget.token,
                            );
                            if (mounted) { Navigator.pop(ctx); _load(); }
                          } on ApiException catch (e) {
                            setSt(() { saving = false; err = e.message; });
                          } catch (e) {
                            setSt(() { saving = false; err = 'An error occurred: $e'; });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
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

  Future<void> _deletePrescription(Prescription rx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _border2),
        ),
        title: const Text('Delete Prescription',
            style: TextStyle(fontFamily: 'Cairo', color: _text, fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to permanently delete this prescription?',
            style: TextStyle(fontFamily: 'Cairo', color: _textSec)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Cairo', color: _textSec)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete', style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ApiService.deletePrescription(rx.id, widget.token);
      _showSnack('Prescription deleted successfully');
      _load();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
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

  List<Prescription> get _filtered {
    if (_searchQuery.isEmpty) return _prescriptions;
    final q = _searchQuery.toLowerCase();
    return _prescriptions.where((rx) =>
    rx.prescriptionText.toLowerCase().contains(q) ||
        rx.patientName.toLowerCase().contains(q)
    ).toList();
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
        title: const Text('My Prescriptions',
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
          : Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border2),
              ),
              child: TextField(
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, color: _text),
                decoration: const InputDecoration(
                  hintText: 'Search prescriptions...',
                  hintStyle: TextStyle(fontFamily: 'Cairo', color: _textMut, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: _textMut, size: 20),
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
          ),
          // Stats row
          if (_prescriptions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(children: [
                _statChip('${_prescriptions.length}', 'Total Prescriptions', _gold),
                const SizedBox(width: 8),
                _statChip('${_filtered.length}', 'Search Results', _accentG),
              ]),
            ),
          const SizedBox(height: 8),
          // List
          Expanded(
            child: _filtered.isEmpty
                ? _buildEmpty()
                : RefreshIndicator(
              onRefresh: _load,
              color: _accent,
              backgroundColor: _card,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: _filtered.length,
                itemBuilder: (_, i) => _rxCard(_filtered[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String val, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(.2)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(val,
            style: TextStyle(fontFamily: 'Cairo', fontSize: 14,
                fontWeight: FontWeight.w800, color: color)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _textSec)),
      ],
    ),
  );

  Widget _rxCard(Prescription rx) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _goldBg,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
              ),
              border: Border(bottom: BorderSide(color: _gold.withOpacity(.15))),
            ),
            child: Row(children: [
              const Icon(Icons.receipt_long_rounded, size: 16, color: _gold),
              const SizedBox(width: 8),
              Text('Prescription #${rx.id}',
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12,
                      fontWeight: FontWeight.w700, color: _gold)),
              const SizedBox(width: 12),
              // Patient badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _accent.withOpacity(.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _accent.withOpacity(.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_rounded, size: 11, color: _accentG),
                    const SizedBox(width: 4),
                    Text(rx.patientName.isNotEmpty ? rx.patientName : 'Patient #${rx.patientId}',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _accentG)),
                  ],
                ),
              ),
              const Spacer(),
              Text(rx.createdAt.length > 10 ? rx.createdAt.substring(0, 10) : rx.createdAt,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 10, color: _textMut)),
            ]),
          ),
          // Body
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(rx.prescriptionText,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 13,
                          color: _textSec, height: 1.6)),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    // Edit
                    GestureDetector(
                      onTap: () => _editPrescription(rx),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _accent.withOpacity(.2)),
                        ),
                        child: const Icon(Icons.edit_rounded, size: 14, color: _accentG),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Delete
                    GestureDetector(
                      onTap: () => _deletePrescription(rx),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _redBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _red.withOpacity(.2)),
                        ),
                        child: const Icon(Icons.delete_rounded, size: 14, color: _red),
                      ),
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

  Widget _buildEmpty() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.receipt_long_rounded, size: 48, color: _textMut),
      const SizedBox(height: 12),
      Text(
        _searchQuery.isNotEmpty ? 'No results found' : 'No prescriptions yet',
        style: const TextStyle(fontFamily: 'Cairo', color: _textSec, fontSize: 15,
            fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 6),
      const Text('Add prescriptions from patient details',
          style: TextStyle(fontFamily: 'Cairo', color: _textMut, fontSize: 12)),
    ]),
  );

  Widget _buildError() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline_rounded, size: 48, color: _red),
      const SizedBox(height: 12),
      Text(_error ?? 'An error occurred', style: const TextStyle(fontFamily: 'Cairo', color: _textSec)),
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