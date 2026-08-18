import 'package:flutter/material.dart';
import 'package:project_final_strok/patientDetailScreen.dart';
import 'api_service.dart';
import 'add_patient.dart';
import 'auth_screen.dart';
import 'models.dart';

class HomeScreen extends StatefulWidget {
  static const String routeName = '/home';
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Patient> _patients = [];
  List<Patient> _filtered = [];
  bool _loading = true;
  String _search = '';
  String? _token;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
    ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final newToken = args?['token'] as String?;
    if (_token != newToken) {
      _token = newToken;
      _fetchPatients();
    }
  }

  Future<void> _fetchPatients() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getPatients(_token ?? '');
      if (mounted) {
        setState(() {
          _patients = data;
          _filtered = data;
        });
      }
    } on ApiException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack('تعذّر تحميل البيانات');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(
              fontFamily: 'Cairo', color: Color(0xFF7F1D1D))),
      backgroundColor: const Color(0xFFFEF2F2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _applySearch(String q) {
    setState(() {
      _search = q;
      _filtered = q.isEmpty
          ? _patients
          : _patients
          .where((p) =>
          p.fullName.toLowerCase().contains(q.toLowerCase()))
          .toList();
    });
  }

  // ✅ تسجيل خروج صحيح: نمسح الـ token في السيرفر والمحلي
  Future<void> _doLogout() async {
    await ApiService.logout(_token ?? '');
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
        context, AuthScreen.routeName, (_) => false);
  }

  // ✅ فتح تفاصيل المريض
  void _openPatientDetail(Patient p) {
    Navigator.pushNamed(
      context,
      PatientDetailScreen.routeName,
      arguments: {'token': _token, 'patient_id': p.id},
    ).then((_) => _fetchPatients());
  }

  @override
  Widget build(BuildContext context) {
    final total = _patients.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        title: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF0EA5E9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.psychology_alt_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          const Text('NeuraScan',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              )),
        ]),
        actions: [
          IconButton(
            onPressed: _doLogout,
            icon: const Icon(Icons.logout_rounded,
                color: Color(0xFF94A3B8), size: 22),
            tooltip: 'تسجيل خروج',
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.pushNamed(
              context, AddPatient.routeName,
              arguments: {'token': _token});
          _fetchPatients();
        },
        backgroundColor: const Color(0xFF0EA5E9),
        icon: const Icon(Icons.person_add_alt_1_rounded,
            color: Colors.white, size: 20),
        label: const Text('إضافة مريض',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontSize: 14,
            )),
        elevation: 2,
      ),
      body: RefreshIndicator(
        color: const Color(0xFF0EA5E9),
        onRefresh: _fetchPatients,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(children: [
                _statCard(
                    'إجمالي المرضى',
                    total.toString(),
                    Icons.people_alt_outlined,
                    const Color(0xFF0EA5E9),
                    const Color(0xFFE0F2FE)),
                const SizedBox(width: 12),
                _statCard(
                    'ذكور',
                    _patients.where((p) => p.sex == 'Male').length.toString(),
                    Icons.male_rounded,
                    const Color(0xFF6366F1),
                    const Color(0xFFEEF2FF)),
                const SizedBox(width: 12),
                _statCard(
                    'إناث',
                    _patients.where((p) => p.sex == 'Female').length.toString(),
                    Icons.female_rounded,
                    const Color(0xFFEC4899),
                    const Color(0xFFFDF2F8)),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: TextField(
                onChanged: _applySearch,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    color: Color(0xFF0F172A)),
                decoration: InputDecoration(
                  hintText: 'البحث عن مريض...',
                  hintStyle: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: Color(0xFFCBD5E1)),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: Color(0xFF94A3B8), size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 13),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide:
                      const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide:
                      const BorderSide(color: Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(
                          color: Color(0xFF0EA5E9), width: 1.5)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text(
                _search.isEmpty
                    ? 'قائمة المرضى (${_filtered.length})'
                    : 'نتائج البحث (${_filtered.length})',
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A)),
              ),
            ),
          ),
          _loading
              ? const SliverFillRemaining(
              child: Center(
                  child: CircularProgressIndicator(
                      color: Color(0xFF0EA5E9), strokeWidth: 2.5)))
              : _filtered.isEmpty
              ? SliverFillRemaining(
              child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.person_search_outlined,
                          size: 56, color: Colors.grey.shade300),
                      const SizedBox(height: 14),
                      const Text('لا يوجد مرضى',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15,
                            color: Color(0xFF94A3B8),
                          )),
                    ],
                  )))
              : SliverPadding(
            padding:
            const EdgeInsets.fromLTRB(20, 0, 20, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((ctx, i) {
                final p = _filtered[i];
                return GestureDetector(
                  // ✅ التابّ يفتح تفاصيل المريض
                  onTap: () => _openPatientDetail(p),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color:
                          Colors.black.withOpacity(0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Row(children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius:
                          BorderRadius.circular(13),
                        ),
                        child: Center(
                          child: Text(
                            p.initials.isNotEmpty
                                ? p.initials[0]
                                : '?',
                            style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0EA5E9)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(p.fullName,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  )),
                              const SizedBox(height: 3),
                              Text(
                                'العمر: ${p.age} | ${p.sex == 'Male' ? 'ذكر' : 'أنثى'}',
                                style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12,
                                    color: Color(0xFF94A3B8)),
                              ),
                            ],
                          )),
                      const Icon(Icons.chevron_left_rounded,
                          color: Color(0xFFCBD5E1), size: 20),
                    ]),
                  ),
                );
              }, childCount: _filtered.length),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color,
      Color bg) =>
      Expanded(
        child: Container(
          padding:
          const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(value,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      );
}
