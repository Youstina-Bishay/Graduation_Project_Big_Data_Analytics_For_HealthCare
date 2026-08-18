// ═══════════════════════════════════════════════════════════════
//  models.dart  —  كل الـ models مطابقة تماماً لـ Django backend
// ═══════════════════════════════════════════════════════════════

// ─── Patient ────────────────────────────────────────────────────
class Patient {
  final int id;
  final String fullName;
  final int age;
  final String sex;
  final String createdAt;

  Patient({
    required this.id,
    required this.fullName,
    required this.age,
    required this.sex,
    required this.createdAt,
  });

  factory Patient.fromJson(Map<String, dynamic> j) => Patient(
    id: (j['id'] as num?)?.toInt() ?? 0,
    fullName: j['full_name'] as String? ??
        j['name'] as String? ??
        j['patient_name'] as String? ??
        '—',
    age: (j['age'] as num?)?.toInt() ??
        (j['patient_age'] as num?)?.toInt() ??
        0,
    sex: j['sex'] as String? ??
        j['gender'] as String? ??
        j['patient_sex'] as String? ??
        '—',
    createdAt: j['created_at'] as String? ?? '',
  );

  String get initials => fullName
      .trim()
      .split(' ')
      .take(2)
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase())
      .join();
}

// ─── ClinicalData ───────────────────────────────────────────────
class ClinicalData {
  final int id;
  final int patientId;
  final double bmi;
  final String smoking;
  final String heartdisease;
  final String diabetic;
  final String kidneydisease;
  final String diffwalking;
  final String genhealth;
  final double sleeptime;
  final int physicalhealth;
  final int mentalhealth;
  final String createdAt;

  ClinicalData({
    required this.id,
    required this.patientId,
    required this.bmi,
    required this.smoking,
    required this.heartdisease,
    required this.diabetic,
    required this.kidneydisease,
    required this.diffwalking,
    required this.genhealth,
    required this.sleeptime,
    required this.physicalhealth,
    required this.mentalhealth,
    required this.createdAt,
  });

  factory ClinicalData.fromJson(Map<String, dynamic> j) => ClinicalData(
    id: (j['id'] as num?)?.toInt() ?? 0,
    patientId: (j['patient'] as num?)?.toInt() ?? 0,
    bmi: (j['bmi'] as num?)?.toDouble() ?? 0.0,
    smoking: j['smoking'] as String? ?? 'No',
    heartdisease: j['heartdisease'] as String? ?? 'No',
    diabetic: j['diabetic'] as String? ?? 'No',
    kidneydisease: j['kidneydisease'] as String? ?? 'No',
    diffwalking: j['diffwalking'] as String? ?? 'No',
    genhealth: j['genhealth'] as String? ?? 'Good',
    sleeptime: (j['sleeptime'] as num?)?.toDouble() ?? 7.0,
    physicalhealth: (j['physicalhealth'] as num?)?.toInt() ?? 0,
    mentalhealth: (j['mentalhealth'] as num?)?.toInt() ?? 0,
    createdAt: j['created_at'] as String? ?? '',
  );
}

// ─── Prescription ───────────────────────────────────────────────
class Prescription {
  final int id;
  final int patientId;
  final String patientName;
  final int docId;
  final String docUsername;
  final String prescriptionText;
  final String createdAt;

  Prescription({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.docId,
    required this.docUsername,
    required this.prescriptionText,
    required this.createdAt,
  });

  factory Prescription.fromJson(Map<String, dynamic> j) {
    int patId = 0;
    String patName = '—';
    final patField = j['patient'];
    if (patField is Map<String, dynamic>) {
      patId = (patField['id'] as num?)?.toInt() ?? 0;
      patName = patField['full_name'] as String? ?? '—';
    } else if (patField is num) {
      patId = patField.toInt();
      patName = j['patient_name'] as String? ?? '—';
    }

    int docId = 0;
    String docUser = '—';
    final docField = j['doc'];
    if (docField is Map<String, dynamic>) {
      docId = (docField['id'] as num?)?.toInt() ?? 0;
      docUser = docField['username'] as String? ?? '—';
    } else if (docField is num) {
      docId = docField.toInt();
      docUser = j['doc_username'] as String? ?? '—';
    }

    return Prescription(
      id: (j['id'] as num?)?.toInt() ?? 0,
      patientId: patId,
      patientName: patName,
      docId: docId,
      docUsername: docUser,
      prescriptionText: j['prescription'] as String? ?? '',
      createdAt: j['created_at'] as String? ?? '',
    );
  }
}

// ─── Prediction ─────────────────────────────────────────────────
class Prediction {
  final int id;
  final Patient patient;
  final double? clinicalScore;
  final double? imageScore;
  final double finalScore;
  final String riskLevel;
  final String recommendation;
  final String? fusionNote;
  final List<String> overridesTriggered;
  final List<String> contributingFactors;
  final String modelVersion;
  final String createdAt;
  final ImageAnalysis? imageAnalysis;

  Prediction({
    required this.id,
    required this.patient,
    this.clinicalScore,
    this.imageScore,
    required this.finalScore,
    required this.riskLevel,
    required this.recommendation,
    this.fusionNote,
    this.overridesTriggered = const [],
    required this.contributingFactors,
    this.modelVersion = 'v1.0',
    required this.createdAt,
    this.imageAnalysis,
  });

  factory Prediction.fromJson(Map<String, dynamic> j) {
    Patient patient;
    final patientData = j['patient'];
    if (patientData is Map<String, dynamic>) {
      patient = Patient.fromJson(patientData);
    } else {
      patient = Patient(
        id: (patientData is num)
            ? patientData.toInt()
            : ((j['patient_id'] as num?)?.toInt() ?? 0),
        fullName: j['patient_name'] as String? ??
            j['full_name'] as String? ??
            '—',
        age: (j['patient_age'] as num?)?.toInt() ??
            (j['age'] as num?)?.toInt() ??
            0,
        sex: j['patient_sex'] as String? ??
            j['sex'] as String? ??
            '—',
        createdAt: '',
      );
    }

    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        // ✅ لو list of maps (contributing_factors من الـ backend)
        // نحول كل map لـ string بشكل مفيد
        return raw.map((e) {
          if (e is Map) {
            final factor = e['factor']?.toString() ?? '';
            final weight = e['weight'];
            if (factor.isNotEmpty && weight != null) {
              return '$factor (${weight.toString()}%)';
            }
            return e.values.first?.toString() ?? '';
          }
          return e.toString();
        }).where((s) => s.isNotEmpty).toList();
      }
      if (raw is String && raw.isNotEmpty) {
        // لو JSON string فيه list of objects
        try {
          // محاولة parse كـ JSON
          final trimmed = raw.trim();
          if (trimmed.startsWith('[')) {
            // نعمل parse يدوي بسيط للـ factor/weight objects
            final cleaned = trimmed
                .replaceAll('[', '')
                .replaceAll(']', '')
                .replaceAll('{', '')
                .replaceAll('}', '')
                .replaceAll('"', '')
                .replaceAll("'", '');
            // نستخرج الـ factor values بس
            final factors = <String>[];
            final parts = cleaned.split(',');
            for (int i = 0; i < parts.length; i++) {
              final part = parts[i].trim();
              if (part.startsWith('factor:') || part.startsWith('factor :')) {
                factors.add(part.replaceFirst(RegExp(r'factor\s*:\s*'), '').trim());
              }
            }
            if (factors.isNotEmpty) return factors;
          }
        } catch (_) {}

        // fallback: split عادي
        return raw
            .replaceAll('[', '')
            .replaceAll(']', '')
            .replaceAll('"', '')
            .replaceAll("'", '')
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return [];
    }

    final factors = parseStringList(j['contributing_factors']);
    final overrides = parseStringList(j['overrides_triggered']);

    ImageAnalysis? imageAnalysis;
    final rawImg = j['image_analysis'];
    if (rawImg is Map<String, dynamic>) {
      imageAnalysis = ImageAnalysis.fromJson(rawImg);
    }

    return Prediction(
      id: (j['id'] as num?)?.toInt() ?? 0,
      patient: patient,
      clinicalScore: (j['clinical_score'] as num?)?.toDouble(),
      imageScore: (j['image_score'] as num?)?.toDouble(),
      finalScore: (j['final_score'] as num?)?.toDouble() ?? 0.0,
      riskLevel: j['risk_level'] as String? ?? 'Low',
      recommendation: j['recommendation'] as String? ?? '',
      fusionNote: j['fusion_note'] as String?,
      overridesTriggered: overrides,
      contributingFactors: factors,
      modelVersion: j['model_version'] as String? ?? 'v1.0',
      createdAt: j['created_at'] as String? ?? '',
      imageAnalysis: imageAnalysis,
    );
  }
}

// ─── ImageAnalysis ──────────────────────────────────────────────
class ImageAnalysis {
  final String strokeType;
  final double confidence;
  final Map<String, double> probabilities;
  final String? gradcamUrl;

  ImageAnalysis({
    required this.strokeType,
    required this.confidence,
    required this.probabilities,
    this.gradcamUrl,
  });

  factory ImageAnalysis.fromJson(Map<String, dynamic> j) {
    final rawProbs = j['probabilities'] as Map<String, dynamic>? ?? {};
    final probs = rawProbs
        .map((k, v) => MapEntry(k, (v as num).toDouble()));
    return ImageAnalysis(
      strokeType: j['stroke_type'] as String? ?? '—',
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0.0,
      probabilities: probs,
      gradcamUrl: j['gradcam_url'] as String?,
    );
  }
}

// ─── DashboardStats ─────────────────────────────────────────────
class DashboardStats {
  final int totalPatients;
  final int totalPredictions;
  final int highRisk;
  final int mediumRisk;
  final int lowRisk;
  final double avgClinical;
  final double avgImage;
  final double avgFinal;

  DashboardStats({
    required this.totalPatients,
    required this.totalPredictions,
    required this.highRisk,
    required this.mediumRisk,
    required this.lowRisk,
    required this.avgClinical,
    required this.avgImage,
    required this.avgFinal,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> j) {
    final s = j['statistics'] as Map<String, dynamic>? ?? j;
    final r = s['risk_distribution'] as Map<String, dynamic>? ?? {};
    final a = s['average_scores'] as Map<String, dynamic>? ?? {};
    return DashboardStats(
      totalPatients: (s['total_patients'] as num?)?.toInt() ?? 0,
      totalPredictions: (s['total_predictions'] as num?)?.toInt() ?? 0,
      highRisk: (r['high'] as num?)?.toInt() ?? 0,
      mediumRisk: (r['medium'] as num?)?.toInt() ?? 0,
      lowRisk: (r['low'] as num?)?.toInt() ?? 0,
      avgClinical: (a['clinical'] as num?)?.toDouble() ?? 0.0,
      avgImage: (a['image'] as num?)?.toDouble() ?? 0.0,
      avgFinal: (a['final'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

// ─── PredictionInput ────────────────────────────────────────────
class PredictionInput {
  int? patientId;
  String fullName;
  int age;
  String sex;
  double bmi;
  String smoking;       // Yes / No
  String heartdisease;  // Yes / No
  String diabetic;      // Yes / No
  String kidneydisease; // Yes / No
  String diffwalking;   // Yes / No
  String genhealth;     // Excellent / Very good / Good / Fair / Poor
  double sleeptime;
  int physicalhealth;
  int mentalhealth;

  PredictionInput({
    this.patientId,
    this.fullName = '',
    this.age = 50,
    this.sex = 'Male',
    this.bmi = 27.5,
    this.smoking = 'No',
    this.heartdisease = 'No',
    this.diabetic = 'No',
    this.kidneydisease = 'No',
    this.diffwalking = 'No',
    this.genhealth = 'Good',
    this.sleeptime = 7,
    this.physicalhealth = 0,
    this.mentalhealth = 0,
  });

  // ✅ للـ JSON body (POST عادي بدون صورة)
  Map<String, dynamic> toJson() => {
    if (patientId != null) 'patient_id': patientId,
    if (fullName.isNotEmpty) 'full_name': fullName,
    'age': age,
    'sex': sex,
    'bmi': bmi,
    'smoking': smoking,
    'heartdisease': heartdisease,
    'diabetic': diabetic,
    'kidneydisease': kidneydisease,
    'diffwalking': diffwalking,
    'genhealth': genhealth,
    'sleeptime': sleeptime,
    'physicalhealth': physicalhealth,
    'mentalhealth': mentalhealth,
  };

  // ✅ للـ multipart/form-data (POST مع صورة CT)
  // كل القيم String صريحة بـ toStringAsFixed عشان نتجنب locale issues
  Map<String, String> toFormFields() {
    final fields = <String, String>{
      'age': age.toString(),
      'sex': sex,
      'bmi': bmi.toStringAsFixed(2),
      'smoking': smoking,
      'heartdisease': heartdisease,
      'diabetic': diabetic,
      'kidneydisease': kidneydisease,
      'diffwalking': diffwalking,
      'genhealth': genhealth,
      'sleeptime': sleeptime.toStringAsFixed(1),
      'physicalhealth': physicalhealth.toString(),
      'mentalhealth': mentalhealth.toString(),
    };
    if (patientId != null) fields['patient_id'] = patientId.toString();
    if (fullName.isNotEmpty) fields['full_name'] = fullName;
    return fields;
  }
}

// ─── PredictionResult ───────────────────────────────────────────
class PredictionResult {
  final bool success;
  final String message;
  final int patientId;
  final int predictionId;
  final double clinicalScore;
  final double? imageScore;
  final double finalScore;
  final String riskLevel;
  final String recommendation;
  final String fusionNote;
  final List<String> overridesTriggered;
  final List<String> contributingFactors;
  final ImageAnalysis? imageAnalysis;

  PredictionResult({
    required this.success,
    required this.message,
    required this.patientId,
    required this.predictionId,
    required this.clinicalScore,
    this.imageScore,
    required this.finalScore,
    required this.riskLevel,
    required this.recommendation,
    required this.fusionNote,
    required this.overridesTriggered,
    required this.contributingFactors,
    this.imageAnalysis,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> j) {
    List<String> parseList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) {
          if (e is Map) {
            final factor = e['factor']?.toString() ?? '';
            final weight = e['weight'];
            if (factor.isNotEmpty && weight != null) {
              return '$factor (${weight.toString()}%)';
            }
            return e.values.first?.toString() ?? '';
          }
          return e.toString();
        }).where((s) => s.isNotEmpty).toList();
      }
      if (raw is String && raw.isNotEmpty) {
        return raw
            .replaceAll('[', '')
            .replaceAll(']', '')
            .replaceAll('"', '')
            .replaceAll("'", '')
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return [];
    }

    ImageAnalysis? img;
    final rawImg = j['image_analysis'];
    if (rawImg is Map<String, dynamic>) {
      img = ImageAnalysis.fromJson(rawImg);
    }

    return PredictionResult(
      success: j['success'] as bool? ?? false,
      message: j['message'] as String? ?? '',
      patientId: (j['patient_id'] as num?)?.toInt() ?? 0,
      predictionId: (j['prediction_id'] as num?)?.toInt() ?? 0,
      clinicalScore: (j['clinical_score'] as num?)?.toDouble() ?? 0.0,
      imageScore: (j['image_score'] as num?)?.toDouble(),
      finalScore: (j['final_score'] as num?)?.toDouble() ?? 0.0,
      riskLevel: j['risk_level'] as String? ?? 'Low',
      recommendation: j['recommendation'] as String? ?? '',
      fusionNote: j['fusion_note'] as String? ?? '',
      overridesTriggered: parseList(j['overrides_triggered']),
      contributingFactors: parseList(j['contributing_factors']),
      imageAnalysis: img,
    );
  }

  Map<String, dynamic> toPatientMap(Map<String, dynamic> formData) => {
    'prediction_id': predictionId,
    'patient_id': patientId,
    'final_score': finalScore,
    'clinical_score': clinicalScore,
    'image_score': imageScore,
    'risk_level': riskLevel,
    'recommendation': recommendation,
    'fusion_note': fusionNote,
    'overrides_triggered': overridesTriggered,
    'contributing_factors': contributingFactors,
    if (imageAnalysis != null) 'image_analysis': {
      'stroke_type': imageAnalysis!.strokeType,
      'confidence': imageAnalysis!.confidence,
      'probabilities': imageAnalysis!.probabilities,
      'gradcam_url': imageAnalysis!.gradcamUrl,
    },
    ...formData,
  };
}

// ─── ModelVersionInfo ───────────────────────────────────────────
class ModelVersionInfo {
  final String versionName;
  final double accuracy;
  final int casesCount;
  final String status;
  final bool isActive;
  final String trainedAt;
  final String? notes;

  ModelVersionInfo({
    required this.versionName,
    required this.accuracy,
    required this.casesCount,
    required this.status,
    required this.isActive,
    required this.trainedAt,
    this.notes,
  });

  factory ModelVersionInfo.fromJson(Map<String, dynamic> j) =>
      ModelVersionInfo(
        versionName: j['version_name'] as String? ?? '—',
        accuracy: (j['accuracy'] as num?)?.toDouble() ?? 0.0,
        casesCount: (j['cases_count'] as num?)?.toInt() ?? 0,
        status: j['status'] as String? ?? 'archived',
        isActive: j['is_active'] as bool? ?? false,
        trainedAt: j['trained_at']?.toString() ?? '',
        notes: j['notes'] as String?,
      );
}