/// Status verifikasi tiket skrining di Pos BKK Cilacap.
enum ScreeningStatus {
  menunggu,
  terverifikasi,
  tindakLanjut;

  String get label => switch (this) {
        ScreeningStatus.menunggu => 'Menunggu',
        ScreeningStatus.terverifikasi => 'Terverifikasi',
        ScreeningStatus.tindakLanjut => 'Tindak Lanjut',
      };
}

/// Tingkat risiko hasil evaluasi awal skrining mandiri (Simulasi).
enum ScreeningRisk {
  rendah,
  perhatian,
  prioritasTindakLanjut;

  String get label => switch (this) {
        ScreeningRisk.rendah => 'Risiko Rendah',
        ScreeningRisk.perhatian => 'Perlu Evaluasi',
        ScreeningRisk.prioritasTindakLanjut => 'Perlu Konsultasi Pos',
      };
}

/// Deklarasi perjalanan peserta sebelum menjawab kuesioner skrining.
class TravelDeclaration {
  const TravelDeclaration({
    required this.travelerCategory,
    required this.direction,
    required this.originOrDestination,
    required this.travelDateLabel,
  });

  final String travelerCategory;
  final String direction;
  final String originOrDestination;
  final String travelDateLabel;

  String get routeSummary =>
      '$travelerCategory · $direction ($originOrDestination · $travelDateLabel)';

  TravelDeclaration copyWith({
    String? travelerCategory,
    String? direction,
    String? originOrDestination,
    String? travelDateLabel,
  }) {
    return TravelDeclaration(
      travelerCategory: travelerCategory ?? this.travelerCategory,
      direction: direction ?? this.direction,
      originOrDestination: originOrDestination ?? this.originOrDestination,
      travelDateLabel: travelDateLabel ?? this.travelDateLabel,
    );
  }
}

/// Model terketik pertanyaan kuesioner mandiri TB & HIV.
class ScreeningQuestion {
  const ScreeningQuestion({
    required this.id,
    required this.category,
    required this.prompt,
    required this.whyAsked,
    required this.helper,
    required this.isConfidentialHiv,
  });

  final String id;
  final String category;
  final String prompt;
  final String whyAsked;
  final String helper;
  final bool isConfidentialHiv;
}

/// Hasil evaluasi skrining mandiri TB & HIV (jembatan logika skrining awal).
class EvaluationResult {
  const EvaluationResult({
    required this.risk,
    required this.tbYesCount,
    required this.hivFlagged,
    required this.tbSummary,
    required this.hivPrivacySummary,
    required this.recommendation,
    required this.evaluatedAt,
    this.triggeredTbIndicators = const [],
    this.isSimulation = true,
  });

  final ScreeningRisk risk;
  final int tbYesCount;
  final bool hivFlagged;
  final String tbSummary;
  final String hivPrivacySummary;
  final String recommendation;
  final DateTime evaluatedAt;
  final List<String> triggeredTbIndicators;
  final bool isSimulation;
}

/// Data statistik kunjungan per jam (Simulasi) untuk bar chart Petugas BKK.
class HourlyQueueStat {
  const HourlyQueueStat({
    required this.hourLabel,
    required this.pos01Count,
    required this.pos02Count,
  });

  final String hourLabel;
  final int pos01Count;
  final int pos02Count;

  int countForPos(String? posCode) => switch (posCode) {
        'POS-01' => pos01Count,
        'POS-02' => pos02Count,
        _ => pos01Count + pos02Count,
      };
}

/// Item linimasa aktivitas peserta pada Ringkasan.
class ActivityTimelineItem {
  const ActivityTimelineItem({
    required this.title,
    required this.detail,
    required this.timeLabel,
    this.isCompleted = true,
    this.isSimulation = true,
  });

  final String title;
  final String detail;
  final String timeLabel;
  final bool isCompleted;
  final bool isSimulation;
}

/// Entri riwayat skrining sebelumnya (Simulasi) milik peserta.
class ScreeningHistoryEntry {
  const ScreeningHistoryEntry({
    required this.ticketCode,
    required this.posCode,
    required this.dateLabel,
    required this.status,
    required this.tbSummaryLabel,
    required this.routeSummary,
    required this.note,
    this.isSimulation = true,
  });

  final String ticketCode;
  final String posCode;
  final String dateLabel;
  final ScreeningStatus status;
  final String tbSummaryLabel;
  final String routeSummary;
  final String note;
  final bool isSimulation;
}

/// Tiket Paspor Kekarantinaan Digital peserta pada BKK Cilacap.
class ScreeningTicketModel {
  const ScreeningTicketModel({
    required this.ticketCode,
    required this.participantName,
    required this.participantEmail,
    required this.nikOrPassportMasked,
    required this.posCode,
    required this.status,
    required this.tbSummaryLabel,
    required this.hivPrivacyCode,
    required this.officerNote,
    required this.issuedAt,
    required this.expiresAt,
    required this.updatedAt,
    this.declaration,
    this.filledAt,
    this.verifiedAt,
    this.verifiedBy,
    this.tbTriggeredIndicators = const [],
    this.evaluation,
    this.isSimulation = true,
  });

  final String ticketCode;
  final String participantName;
  final String participantEmail;
  final String nikOrPassportMasked;
  final String posCode;
  final ScreeningStatus status;
  final String tbSummaryLabel;
  final String hivPrivacyCode;
  final String officerNote;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final DateTime updatedAt;
  final TravelDeclaration? declaration;
  final DateTime? filledAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final List<String> tbTriggeredIndicators;
  final EvaluationResult? evaluation;
  final bool isSimulation;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  String get validityLabel {
    if (status == ScreeningStatus.terverifikasi) return 'Sudah Diverifikasi';
    if (isExpired) return 'Kedaluwarsa - Simulasi';
    return 'Siap Dipindai';
  }

  ScreeningRisk get currentRisk => switch (status) {
        ScreeningStatus.terverifikasi => ScreeningRisk.rendah,
        ScreeningStatus.tindakLanjut => ScreeningRisk.prioritasTindakLanjut,
        ScreeningStatus.menunggu =>
          evaluation?.risk ?? ScreeningRisk.perhatian,
      };

  ScreeningTicketModel copyWith({
    String? ticketCode,
    String? participantName,
    String? participantEmail,
    String? nikOrPassportMasked,
    String? posCode,
    ScreeningStatus? status,
    String? tbSummaryLabel,
    String? hivPrivacyCode,
    String? officerNote,
    DateTime? issuedAt,
    DateTime? expiresAt,
    DateTime? updatedAt,
    TravelDeclaration? declaration,
    DateTime? filledAt,
    DateTime? verifiedAt,
    String? verifiedBy,
    List<String>? tbTriggeredIndicators,
    EvaluationResult? evaluation,
    bool? isSimulation,
  }) {
    return ScreeningTicketModel(
      ticketCode: ticketCode ?? this.ticketCode,
      participantName: participantName ?? this.participantName,
      participantEmail: participantEmail ?? this.participantEmail,
      nikOrPassportMasked: nikOrPassportMasked ?? this.nikOrPassportMasked,
      posCode: posCode ?? this.posCode,
      status: status ?? this.status,
      tbSummaryLabel: tbSummaryLabel ?? this.tbSummaryLabel,
      hivPrivacyCode: hivPrivacyCode ?? this.hivPrivacyCode,
      officerNote: officerNote ?? this.officerNote,
      issuedAt: issuedAt ?? this.issuedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      updatedAt: updatedAt ?? this.updatedAt,
      declaration: declaration ?? this.declaration,
      filledAt: filledAt ?? this.filledAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      tbTriggeredIndicators:
          tbTriggeredIndicators ?? this.tbTriggeredIndicators,
      evaluation: evaluation ?? this.evaluation,
      isSimulation: isSimulation ?? this.isSimulation,
    );
  }
}
