import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../models/pos_bkk_model.dart';
import '../models/screening_ticket_model.dart';
import '../models/user_model.dart';

/// Layanan simulasi skrining mandiri TB & HIV dan antrean QR Petugas BKK.
class ScreeningService extends ChangeNotifier {
  ScreeningService() {
    _seedInitialQueue();
  }

  static String get apiBaseUrl {
    if (dotenv.isInitialized) {
      return dotenv.env['API_BASE_URL'] ?? 'http://localhost:8000/api';
    }
    return 'http://localhost:8000/api';
  }

  /// 4 pertanyaan bertahap skrining mandiri dengan penjelasan empatik.
  static const List<ScreeningQuestion> selfScreeningQuestions = [
    ScreeningQuestion(
      id: 'tb_batuk',
      category: 'PERTANYAAN 1 DARI 4 · KESEHATAN PERNAPASAN',
      prompt:
          'Apakah Anda mengalami batuk terus-menerus selama 2 minggu atau lebih?',
      whyAsked:
          'Mengapa ditanyakan? Batuk berkepanjangan membantu petugas menyiapkan masker dan jalur pemeriksaan yang lebih nyaman bagi Anda serta penumpang lain.',
      helper:
          'Termasuk batuk berdahak maupun kering yang belum membaik setelah pengobatan biasa.',
      isConfidentialHiv: false,
    ),
    ScreeningQuestion(
      id: 'tb_demam',
      category: 'PERTANYAAN 2 DARI 4 · KONDISI TUBUH',
      prompt:
          'Apakah Anda mengalami demam ringan berkepanjangan atau berkeringat di malam hari tanpa aktivitas?',
      whyAsked:
          'Mengapa ditanyakan? Gejala ini membantu petugas menilai apakah Anda perlu istirahat sejenak atau pengecekan suhu ringan saat tiba di pos.',
      helper:
          'Jawab sesuai kondisi yang dirasakan dalam 14 hari terakhir.',
      isConfidentialHiv: false,
    ),
    ScreeningQuestion(
      id: 'tb_kontak',
      category: 'PERTANYAAN 3 DARI 4 · RIWAYAT KONTAK',
      prompt:
          'Apakah dalam 3 bulan terakhir Anda tinggal serumah atau kontak erat dengan pasien TB aktif?',
      whyAsked:
          'Mengapa ditanyakan? Mengetahui riwayat kontak erat membantu tim kesehatan memberikan edukasi pencegahan sejak dini.',
      helper:
          'Pelaut atau kru kapal yang berbagi kabin kerja juga termasuk kontak erat.',
      isConfidentialHiv: false,
    ),
    ScreeningQuestion(
      id: 'hiv_rahasia',
      category: 'PERTANYAAN 4 DARI 4 · LAYANAN KONSELING PRIVAT',
      prompt:
          'Apakah Anda memiliki riwayat risiko paparan HIV atau ingin dijadwalkan layanan konseling VCT tertutup?',
      whyAsked:
          'Mengapa ditanyakan? Kami ingin memastikan siapa pun yang membutuhkan konsultasi VCT mendapat akses ruang privat secara aman tanpa terlihat di antrean umum.',
      helper:
          'Bersifat opsional & rahasia. Jawaban ini dikunci terpisah dan TIDAK tampil di daftar antrean loket umum.',
      isConfidentialHiv: true,
    ),
  ];

  /// Data trafik antrean per jam (Simulasi) untuk bar chart Petugas BKK.
  static const List<HourlyQueueStat> hourlyStats = [
    HourlyQueueStat(hourLabel: '07', pos01Count: 4, pos02Count: 2),
    HourlyQueueStat(hourLabel: '08', pos01Count: 7, pos02Count: 5),
    HourlyQueueStat(hourLabel: '09', pos01Count: 9, pos02Count: 6),
    HourlyQueueStat(hourLabel: '10', pos01Count: 6, pos02Count: 8),
    HourlyQueueStat(hourLabel: '11', pos01Count: 5, pos02Count: 4),
    HourlyQueueStat(hourLabel: '13', pos01Count: 8, pos02Count: 3),
    HourlyQueueStat(hourLabel: '15', pos01Count: 6, pos02Count: 5),
  ];

  /// Riwayat kunjungan sebelumnya (Simulasi) untuk tampilan non-sensitif peserta.
  static const List<ScreeningHistoryEntry> _seededParticipantHistory = [
    ScreeningHistoryEntry(
      ticketCode: 'BKK-P01-3192',
      posCode: 'POS-01',
      dateLabel: '12 Nov 2026 · 08.40 WIB',
      status: ScreeningStatus.terverifikasi,
      tbSummaryLabel: 'Risiko rendah (0/3 indikator · Simulasi)',
      routeSummary: 'Awak Kapal · Keberangkatan (Pelabuhan Gresik)',
      note: 'Terverifikasi di Loket Karantina Dermaga 2 (Simulasi).',
    ),
    ScreeningHistoryEntry(
      ticketCode: 'BKK-P02-1840',
      posCode: 'POS-02',
      dateLabel: '03 Okt 2026 · 10.15 WIB',
      status: ScreeningStatus.terverifikasi,
      tbSummaryLabel: 'Risiko rendah (0/3 indikator · Simulasi)',
      routeSummary: 'Penumpang · Kedatangan (Bandara Halim Perdanakusuma)',
      note: 'Pemeriksaan cepat selesai dalam 3 menit (Simulasi).',
    ),
    ScreeningHistoryEntry(
      ticketCode: 'BKK-P01-0975',
      posCode: 'POS-01',
      dateLabel: '19 Agu 2026 · 14.20 WIB',
      status: ScreeningStatus.tindakLanjut,
      tbSummaryLabel: 'Perlu evaluasi (1/3 indikator · Simulasi)',
      routeSummary: 'Awak Kapal · Kedatangan (Pelabuhan Tanjung Priok)',
      note: 'Konsultasi ringan & pemberian masker medis di pos (Simulasi).',
    ),
  ];

  final List<ScreeningTicketModel> _tickets = [];
  String _officerActivePosCode = 'POS-01';
  ScreeningTicketModel? _participantTicket;

  List<ScreeningTicketModel> get allTickets => List.unmodifiable(_tickets);
  String get officerActivePosCode => _officerActivePosCode;
  List<ScreeningHistoryEntry> get participantHistory =>
      _seededParticipantHistory;

  int get totalCount => _tickets.length;

  int get waitingCount =>
      _tickets.where((t) => t.status == ScreeningStatus.menunggu).length;

  int get verifiedCount =>
      _tickets.where((t) => t.status == ScreeningStatus.terverifikasi).length;

  int get followUpCount =>
      _tickets.where((t) => t.status == ScreeningStatus.tindakLanjut).length;

  List<String> get sampleTicketCodes =>
      _tickets.take(4).map((t) => t.ticketCode).toList(growable: false);

  String estimateQueueForPos(String posCode) {
    final waitingInPos = _tickets
        .where(
          (t) => t.posCode == posCode && t.status == ScreeningStatus.menunggu,
        )
        .length;
    final mins = max(4, waitingInPos * 5 + 3);
    return '±$mins mnt';
  }

  List<ActivityTimelineItem> buildParticipantTimeline(
    ScreeningTicketModel ticket,
  ) {
    final pos = PosBkkCatalog.byCode(ticket.posCode);
    final hasEval = ticket.evaluation != null;
    return [
      ActivityTimelineItem(
        title: 'Paspor Kesehatan Diterbitkan (Simulasi)',
        detail: 'Kode tiket ${ticket.ticketCode} terikat ke ${pos.shortName}.',
        timeLabel: 'Aktif',
        isCompleted: true,
      ),
      ActivityTimelineItem(
        title: hasEval
            ? 'Skrining Mandiri TB & HIV Selesai'
            : 'Menunggu Skrining Mandiri TB & HIV',
        detail: hasEval
            ? ticket.evaluation!.tbSummary
            : 'Lengkapi deklarasi perjalanan & 4 pertanyaan singkat (±2 menit).',
        timeLabel: hasEval ? 'Tercatat' : 'Tertunda',
        isCompleted: hasEval,
      ),
      ActivityTimelineItem(
        title: 'Status Verifikasi Loket ${pos.code}',
        detail: ticket.officerNote,
        timeLabel: ticket.status.label,
        isCompleted: ticket.status == ScreeningStatus.terverifikasi,
      ),
    ];
  }

  void _seedInitialQueue() {
    if (_tickets.isNotEmpty) return;
    final now = DateTime.now();
    _tickets.addAll([
      ScreeningTicketModel(
        ticketCode: 'BKK-P01-4821',
        participantName: 'Raka Pratama',
        participantEmail: 'peserta@bkkcilacap.go.id',
        nikOrPassportMasked: '3301••••••003',
        posCode: 'POS-01',
        status: ScreeningStatus.menunggu,
        tbSummaryLabel: 'Belum isi skrining mandiri (Simulasi)',
        hivPrivacyCode: 'HIV-LOCKED-01',
        officerNote: 'Menunggu pengisian skrining awal & verifikasi Dermaga 2 (Simulasi).',
        issuedAt: now.subtract(const Duration(minutes: 25)),
        expiresAt: now.add(const Duration(hours: 23, minutes: 35)),
        updatedAt: now.subtract(const Duration(minutes: 14)),
        declaration: const TravelDeclaration(
          travelerCategory: 'Awak Kapal',
          direction: 'Keberangkatan',
          originOrDestination: 'Pelabuhan Tanjung Perak',
          travelDateLabel: 'Hari Ini',
        ),
      ),
      ScreeningTicketModel(
        ticketCode: 'BKK-P01-7390',
        participantName: 'Hendra Wijaya',
        participantEmail: 'hendra.abk@maritim.id',
        nikOrPassportMasked: '3302••••••118',
        posCode: 'POS-01',
        status: ScreeningStatus.terverifikasi,
        tbSummaryLabel: 'Risiko rendah (0/3 indikator TB)',
        hivPrivacyCode: 'HIV-LOCKED-02',
        officerNote: 'Buku Pelaut sesuai, status laik layar (Simulasi).',
        issuedAt: now.subtract(const Duration(hours: 2)),
        expiresAt: now.add(const Duration(hours: 22)),
        filledAt: now.subtract(const Duration(hours: 1, minutes: 45)),
        verifiedAt: now.subtract(const Duration(minutes: 32)),
        verifiedBy: 'dr. Nadia Kusuma',
        updatedAt: now.subtract(const Duration(minutes: 32)),
        declaration: const TravelDeclaration(
          travelerCategory: 'Awak Kapal',
          direction: 'Kedatangan',
          originOrDestination: 'Pelabuhan Tanjung Emas',
          travelDateLabel: 'Hari Ini',
        ),
      ),
      ScreeningTicketModel(
        ticketCode: 'BKK-P02-2154',
        participantName: 'Siti Aminah',
        participantEmail: 'siti.aminah@mail.id',
        nikOrPassportMasked: '3301••••••441',
        posCode: 'POS-02',
        status: ScreeningStatus.tindakLanjut,
        tbSummaryLabel: 'Perlu evaluasi (2/3 indikator TB)',
        hivPrivacyCode: 'HIV-LOCKED-03',
        officerNote: 'Diarahkan untuk konsultasi tertutup di Pos Kesehatan Terminal (Simulasi).',
        issuedAt: now.subtract(const Duration(hours: 1, minutes: 20)),
        expiresAt: now.add(const Duration(hours: 22, minutes: 40)),
        filledAt: now.subtract(const Duration(hours: 1, minutes: 10)),
        verifiedAt: now.subtract(const Duration(minutes: 45)),
        verifiedBy: 'dr. Nadia Kusuma',
        tbTriggeredIndicators: const [
          'Batuk >= 2 minggu (Simulasi)',
          'Demam ringan / keringat malam (Simulasi)',
        ],
        updatedAt: now.subtract(const Duration(minutes: 45)),
        declaration: const TravelDeclaration(
          travelerCategory: 'Penumpang',
          direction: 'Keberangkatan',
          originOrDestination: 'Bandara Halim Perdanakusuma',
          travelDateLabel: 'Hari Ini',
        ),
      ),
      ScreeningTicketModel(
        ticketCode: 'BKK-P02-6608',
        participantName: 'Bagus Santoso',
        participantEmail: 'bagus.crew@udara.id',
        nikOrPassportMasked: '3374••••••905',
        posCode: 'POS-02',
        status: ScreeningStatus.menunggu,
        tbSummaryLabel: 'Risiko rendah (0/3 indikator TB)',
        hivPrivacyCode: 'HIV-LOCKED-04',
        officerNote: 'Menunggu pemindaian QR terminal keberangkatan (Simulasi).',
        issuedAt: now.subtract(const Duration(hours: 1, minutes: 30)),
        expiresAt: now.add(const Duration(hours: 22, minutes: 30)),
        filledAt: now.subtract(const Duration(hours: 1, minutes: 15)),
        updatedAt: now.subtract(const Duration(hours: 1, minutes: 5)),
        declaration: const TravelDeclaration(
          travelerCategory: 'Awak Kapal',
          direction: 'Keberangkatan',
          originOrDestination: 'Bandara Ahmad Yani',
          travelDateLabel: 'Hari Ini',
        ),
      ),
      ScreeningTicketModel(
        ticketCode: 'BKK-P01-9043',
        participantName: 'Darmawan Putra',
        participantEmail: 'darmawan.p@logistik.id',
        nikOrPassportMasked: '3301••••••712',
        posCode: 'POS-01',
        status: ScreeningStatus.terverifikasi,
        tbSummaryLabel: 'Risiko rendah (0/3 indikator TB)',
        hivPrivacyCode: 'HIV-LOCKED-05',
        officerNote: 'Terverifikasi petugas jaga pagi (Simulasi).',
        issuedAt: now.subtract(const Duration(hours: 3)),
        expiresAt: now.add(const Duration(hours: 21)),
        filledAt: now.subtract(const Duration(hours: 2, minutes: 40)),
        verifiedAt: now.subtract(const Duration(hours: 2)),
        verifiedBy: 'Petugas Jaga Pagi',
        updatedAt: now.subtract(const Duration(hours: 2)),
        declaration: const TravelDeclaration(
          travelerCategory: 'Lainnya',
          direction: 'Kedatangan',
          originOrDestination: 'Pelabuhan Benoa',
          travelDateLabel: 'Hari Ini',
        ),
      ),
    ]);
  }

  ScreeningTicketModel ensureParticipantTicket(UserModel user) {
    // TODO(api): Ambil tiket aktif peserta dari GET $apiBaseUrl/screening/tickets/me.
    final index = _tickets.indexWhere(
      (t) => t.participantEmail.toLowerCase() == user.email.toLowerCase(),
    );

    if (index != -1) {
      final existing = _tickets[index];
      final syncedCode =
          _syncTicketCodeWithPos(existing.ticketCode, user.activePosCode);
      if (existing.posCode != user.activePosCode ||
          existing.ticketCode != syncedCode) {
        final updated = existing.copyWith(
          posCode: user.activePosCode,
          ticketCode: syncedCode,
          updatedAt: DateTime.now(),
        );
        _tickets[index] = updated;
        _participantTicket = updated;
        return updated;
      }
      _participantTicket = existing;
      return existing;
    }

    if (_participantTicket != null &&
        _participantTicket!.participantEmail.toLowerCase() ==
            user.email.toLowerCase()) {
      return _participantTicket!;
    }

    final now = DateTime.now();
    final prefix = PosBkkCatalog.byCode(user.activePosCode).ticketPrefix;
    final suffix = (user.email.hashCode.abs() % 8999 + 1000).toString();
    final created = ScreeningTicketModel(
      ticketCode: 'BKK-$prefix-$suffix',
      participantName: user.name,
      participantEmail: user.email,
      nikOrPassportMasked: user.maskedNikOrPassport,
      posCode: user.activePosCode,
      status: ScreeningStatus.menunggu,
      tbSummaryLabel: 'Belum isi skrining mandiri (Simulasi)',
      hivPrivacyCode: 'HIV-LOCKED-${suffix.substring(0, 2)}',
      officerNote: 'Tunjukkan tiket QR di pos tujuan untuk verifikasi petugas.',
      issuedAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      updatedAt: now,
      declaration: const TravelDeclaration(
        travelerCategory: 'Penumpang',
        direction: 'Keberangkatan',
        originOrDestination: 'Cilacap',
        travelDateLabel: 'Hari Ini',
      ),
    );
    _tickets.insert(0, created);
    _participantTicket = created;
    return created;
  }

  String _syncTicketCodeWithPos(String code, String posCode) {
    final prefix = PosBkkCatalog.byCode(posCode).ticketPrefix;
    final parts = code.split('-');
    if (parts.length == 3) {
      return 'BKK-$prefix-${parts[2]}';
    }
    return code;
  }

  /// Evaluasi hasil skrining mandiri (Deklarasi Perjalanan + 4 pertanyaan TB & HIV).
  Future<ScreeningTicketModel> evaluateSelfScreening({
    required UserModel user,
    required Map<String, bool> answers,
    TravelDeclaration? declaration,
  }) async {
    // TODO(api): Kirim jawaban kuesioner ke POST $apiBaseUrl/screening/self-assessment.
    await Future<void>.delayed(const Duration(milliseconds: 220));

    final current = ensureParticipantTicket(user);
    final batuk = answers['tb_batuk'] ?? false;
    final demam = answers['tb_demam'] ?? false;
    final kontak = answers['tb_kontak'] ?? false;
    final hivFlag = answers['hiv_rahasia'] ?? false;

    final triggeredIndicators = <String>[
      if (batuk) 'Batuk >= 2 minggu (Simulasi)',
      if (demam) 'Demam ringan / keringat malam (Simulasi)',
      if (kontak) 'Riwayat kontak erat TB (Simulasi)',
    ];
    final tbYesCount = triggeredIndicators.length;

    final ScreeningRisk risk;
    if (batuk || tbYesCount >= 2 || hivFlag) {
      risk = ScreeningRisk.prioritasTindakLanjut;
    } else if (tbYesCount == 1) {
      risk = ScreeningRisk.perhatian;
    } else {
      risk = ScreeningRisk.rendah;
    }

    final tbSummary = tbYesCount == 0
        ? 'Risiko rendah (0/3 indikator TB · Simulasi)'
        : 'Perlu evaluasi ($tbYesCount/3 indikator TB · Simulasi)';

    final hivPrivacySummary = hivFlag
        ? 'Permintaan konsultasi VCT tertutup dijadwalkan terpisah (rincian terkunci).'
        : 'Tidak ada permintaan konseling khusus (rincian terkunci).';

    final recommendation = switch (risk) {
      ScreeningRisk.prioritasTindakLanjut =>
        'Tidak perlu khawatir — hasil ini bukan diagnosis medis. Tunjukkan tiket di pos untuk konsultasi tertutup bersama petugas.',
      ScreeningRisk.perhatian =>
        'Tunjukkan tiket Anda di loket pos tujuan untuk pengecekan singkat dan arahan petugas.',
      ScreeningRisk.rendah =>
        'Tiket Anda siap dipindai. Bawa KTP/Paspor/Buku Pelaut dan tunjukkan kode QR saat tiba di loket.',
    };

    final now = DateTime.now();
    final evaluation = EvaluationResult(
      risk: risk,
      tbYesCount: tbYesCount,
      hivFlagged: hivFlag,
      tbSummary: tbSummary,
      hivPrivacySummary: hivPrivacySummary,
      recommendation: recommendation,
      evaluatedAt: now,
      triggeredTbIndicators: triggeredIndicators,
    );

    final nextStatus = risk == ScreeningRisk.prioritasTindakLanjut
        ? ScreeningStatus.tindakLanjut
        : ScreeningStatus.menunggu;

    final updated = current.copyWith(
      status: nextStatus,
      tbSummaryLabel: tbSummary,
      officerNote: recommendation,
      declaration: declaration ?? current.declaration,
      filledAt: now,
      issuedAt: current.issuedAt,
      expiresAt: now.add(const Duration(hours: 24)),
      tbTriggeredIndicators: triggeredIndicators,
      evaluation: evaluation,
      updatedAt: now,
    );

    _upsertTicket(updated);
    _participantTicket = updated;
    notifyListeners();
    return updated;
  }

  void updateParticipantPos(UserModel user, String posCode) {
    // TODO(api): Sinkronkan perubahan pos tujuan via PATCH $apiBaseUrl/screening/tickets/me.
    final current = ensureParticipantTicket(user);
    final updated = current.copyWith(
      posCode: posCode,
      ticketCode: _syncTicketCodeWithPos(current.ticketCode, posCode),
      updatedAt: DateTime.now(),
    );
    _upsertTicket(updated);
    _participantTicket = updated;
    notifyListeners();
  }

  void setOfficerActivePos(String posCode) {
    _officerActivePosCode = posCode;
    notifyListeners();
  }

  ScreeningTicketModel? findByCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final ticket in _tickets) {
      if (ticket.ticketCode.toUpperCase() == normalized) {
        return ticket;
      }
    }
    return null;
  }

  String pickRandomSimulationCode() {
    if (_tickets.isEmpty) return 'BKK-P01-4821';
    final idx = Random().nextInt(_tickets.length);
    return _tickets[idx].ticketCode;
  }

  List<ScreeningTicketModel> filterTickets({
    required String query,
    ScreeningStatus? statusFilter,
    String? posCodeFilter,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return _tickets.where((ticket) {
      final matchesStatus =
          statusFilter == null || ticket.status == statusFilter;
      final matchesPos =
          posCodeFilter == null || ticket.posCode == posCodeFilter;
      final matchesQuery = normalizedQuery.isEmpty ||
          ticket.participantName.toLowerCase().contains(normalizedQuery) ||
          ticket.ticketCode.toLowerCase().contains(normalizedQuery) ||
          ticket.posCode.toLowerCase().contains(normalizedQuery);
      return matchesStatus && matchesPos && matchesQuery;
    }).toList(growable: false);
  }

  Future<ScreeningTicketModel?> verifyTicket({
    required String ticketCode,
    required ScreeningStatus newStatus,
    required String officerNote,
    String? officerName,
  }) async {
    // TODO(api): Kirim pembaruan verifikasi ke PATCH $apiBaseUrl/officer/tickets/{code}.
    await Future<void>.delayed(const Duration(milliseconds: 160));

    final index = _tickets.indexWhere(
      (t) => t.ticketCode.toUpperCase() == ticketCode.trim().toUpperCase(),
    );
    if (index == -1) return null;

    final previous = _tickets[index];
    final cleanNote = officerNote.trim().isEmpty
        ? switch (newStatus) {
            ScreeningStatus.terverifikasi =>
              'Terverifikasi petugas di ${PosBkkCatalog.byCode(previous.posCode).shortName} (Simulasi).',
            ScreeningStatus.tindakLanjut =>
              'Diarahkan untuk konsultasi tertutup di ruang karantina (Simulasi).',
            ScreeningStatus.menunggu =>
              'Dikembalikan ke antrean menunggu (Simulasi).',
          }
        : officerNote.trim();

    final now = DateTime.now();
    final updated = previous.copyWith(
      status: newStatus,
      officerNote: cleanNote,
      verifiedAt: now,
      verifiedBy: officerName ?? 'Petugas BKK Cilacap',
      updatedAt: now,
    );

    _tickets[index] = updated;
    if (_participantTicket?.ticketCode == updated.ticketCode) {
      _participantTicket = updated;
    }
    notifyListeners();
    return previous;
  }

  void restoreTicket(ScreeningTicketModel previous) {
    _upsertTicket(previous);
    if (_participantTicket?.ticketCode == previous.ticketCode) {
      _participantTicket = previous;
    }
    notifyListeners();
  }

  void _upsertTicket(ScreeningTicketModel ticket) {
    final index = _tickets.indexWhere(
      (t) => t.ticketCode.toUpperCase() == ticket.ticketCode.toUpperCase(),
    );
    if (index == -1) {
      _tickets.insert(0, ticket);
    } else {
      _tickets[index] = ticket;
    }
  }
}
