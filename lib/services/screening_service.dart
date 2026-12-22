import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pos_bkk_model.dart';
import '../models/screening_ticket_model.dart';
import '../models/user_model.dart';

/// Layanan skrining mandiri TB & HIV dan antrean QR Petugas BKK (Supabase + local cache).
class ScreeningService extends ChangeNotifier {
  ScreeningService() {
    _seedInitialQueue();
    syncTicketsFromSupabase();
  }

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static String get apiBaseUrl {
    if (dotenv.isInitialized) {
      return dotenv.env['SUPABASE_URL'] ?? '';
    }
    return '';
  }

  /// 4 pertanyaan bertahap skrining mandiri dengan penjelasan empatik.
  static const List<ScreeningQuestion> selfScreeningQuestions = [
    ScreeningQuestion(
      id: 'tb_batuk',
      category: 'PERTANYAAN 1 DARI 4 · KESEHATAN PERNAPASAN',
      prompt: 'Apakah Anda mengalami batuk terus-menerus selama 2 minggu atau lebih?',
      whyAsked: 'Mengapa ditanyakan? Batuk berkepanjangan membantu petugas menyiapkan masker dan jalur pemeriksaan yang lebih nyaman bagi Anda serta penumpang lain.',
      helper: 'Termasuk batuk berdahak maupun kering yang belum membaik setelah pengobatan biasa.',
      isConfidentialHiv: false,
    ),
    ScreeningQuestion(
      id: 'tb_demam',
      category: 'PERTANYAAN 2 DARI 4 · KONDISI TUBUH',
      prompt: 'Apakah Anda mengalami demam ringan berkepanjangan atau berkeringat di malam hari tanpa aktivitas?',
      whyAsked: 'Mengapa ditanyakan? Gejala ini membantu petugas menilai apakah Anda perlu istirahat sejenak atau pengecekan suhu ringan saat tiba di pos.',
      helper: 'Jawab sesuai kondisi yang dirasakan dalam 14 hari terakhir.',
      isConfidentialHiv: false,
    ),
    ScreeningQuestion(
      id: 'tb_kontak',
      category: 'PERTANYAAN 3 DARI 4 · RIWAYAT KONTAK',
      prompt: 'Apakah dalam 3 bulan terakhir Anda tinggal serumah atau kontak erat dengan pasien TB aktif?',
      whyAsked: 'Mengapa ditanyakan? Mengetahui riwayat kontak erat membantu tim kesehatan memberikan edukasi pencegahan sejak dini.',
      helper: 'Pelaut atau kru kapal yang berbagi kabin kerja juga termasuk kontak erat.',
      isConfidentialHiv: false,
    ),
    ScreeningQuestion(
      id: 'hiv_rahasia',
      category: 'PERTANYAAN 4 DARI 4 · LAYANAN KONSELING PRIVAT',
      prompt: 'Apakah Anda memiliki riwayat risiko paparan HIV atau ingin dijadwalkan layanan konseling VCT tertutup?',
      whyAsked: 'Mengapa ditanyakan? Kami ingin memastikan siapa pun yang membutuhkan konsultasi VCT mendapat akses ruang privat secara aman tanpa terlihat di antrean umum.',
      helper: 'Bersifat opsional & rahasia. Jawaban ini dikunci terpisah dan TIDAK tampil di daftar antrean loket umum.',
      isConfidentialHiv: true,
    ),
  ];

  /// Data trafik antrean per jam untuk bar chart Petugas BKK.
  static const List<HourlyQueueStat> hourlyStats = [
    HourlyQueueStat(hourLabel: '07', pos01Count: 4, pos02Count: 2),
    HourlyQueueStat(hourLabel: '08', pos01Count: 7, pos02Count: 5),
    HourlyQueueStat(hourLabel: '09', pos01Count: 9, pos02Count: 6),
    HourlyQueueStat(hourLabel: '10', pos01Count: 6, pos02Count: 8),
    HourlyQueueStat(hourLabel: '11', pos01Count: 5, pos02Count: 4),
    HourlyQueueStat(hourLabel: '13', pos01Count: 8, pos02Count: 3),
    HourlyQueueStat(hourLabel: '15', pos01Count: 6, pos02Count: 5),
  ];

  static const List<ScreeningHistoryEntry> _seededParticipantHistory = [
    ScreeningHistoryEntry(
      ticketCode: 'BKK-P01-3192',
      posCode: 'POS-01',
      dateLabel: '12 Nov 2026 · 08.40 WIB',
      status: ScreeningStatus.terverifikasi,
      tbSummaryLabel: 'Risiko rendah (0/3 indikator)',
      routeSummary: 'Awak Kapal · Keberangkatan (Pelabuhan Gresik)',
      note: 'Terverifikasi di Loket Karantina Dermaga 2.',
    ),
    ScreeningHistoryEntry(
      ticketCode: 'BKK-P02-1840',
      posCode: 'POS-02',
      dateLabel: '03 Okt 2026 · 10.15 WIB',
      status: ScreeningStatus.terverifikasi,
      tbSummaryLabel: 'Risiko rendah (0/3 indikator)',
      routeSummary: 'Penumpang · Kedatangan (Bandara Halim Perdanakusuma)',
      note: 'Pemeriksaan cepat selesai dalam 3 menit.',
    ),
    ScreeningHistoryEntry(
      ticketCode: 'BKK-P01-0975',
      posCode: 'POS-01',
      dateLabel: '19 Agu 2026 · 14.20 WIB',
      status: ScreeningStatus.tindakLanjut,
      tbSummaryLabel: 'Perlu evaluasi (1/3 indikator)',
      routeSummary: 'Awak Kapal · Kedatangan (Pelabuhan Tanjung Priok)',
      note: 'Konsultasi ringan & pemberian masker medis di pos.',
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

  /// Sinkronisasi tiket terbaru dari Supabase ke memori lokal.
  Future<void> syncTicketsFromSupabase() async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return;

    try {
      final rows = await client
          .from('tickets')
          .select()
          .order('created_at', ascending: false);

      if (rows.isNotEmpty) {
        for (final raw in rows) {
          final map = Map<String, dynamic>.from(raw as Map);
          final ticket = _mapRowToTicket(map);
          _upsertTicket(ticket);
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Supabase syncTickets error: $e');
    }
  }

  List<ActivityTimelineItem> buildParticipantTimeline(
    ScreeningTicketModel ticket,
  ) {
    final pos = PosBkkCatalog.byCode(ticket.posCode);
    final hasEval = ticket.evaluation != null;
    return [
      ActivityTimelineItem(
        title: 'Paspor Kesehatan Diterbitkan',
        detail: 'Kode tiket ${ticket.ticketCode} terikat ke${pos.shortName}.',
        timeLabel: 'Aktif',
        isCompleted: true,
      ),
      ActivityTimelineItem(
        title: hasEval
            ? 'Skrining Mandiri TB & HIV Selesai'
            : 'Menunggu Skrining Mandiri TB & HIV',
        detail: hasEval ? ticket.evaluation!.tbSummary : 'Lengkapi deklarasi perjalanan & 4 pertanyaan singkat (±2 menit).',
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
        tbSummaryLabel: 'Belum isi skrining mandiri',
        hivPrivacyCode: 'HIV-LOCKED-01',
        officerNote: 'Menunggu pengisian skrining awal & verifikasi Dermaga 2.',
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
        officerNote: 'Buku Pelaut sesuai, status laik layar.',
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
        officerNote:
            'Diarahkan untuk konsultasi tertutup di Pos Kesehatan Terminal.',
        issuedAt: now.subtract(const Duration(hours: 1, minutes: 20)),
        expiresAt: now.add(const Duration(hours: 22, minutes: 40)),
        filledAt: now.subtract(const Duration(hours: 1, minutes: 10)),
        verifiedAt: now.subtract(const Duration(minutes: 45)),
        verifiedBy: 'dr. Nadia Kusuma',
        tbTriggeredIndicators: const [
          'Batuk >= 2 minggu',
          'Demam ringan / keringat malam',
        ],
        updatedAt: now.subtract(const Duration(minutes: 45)),
        declaration: const TravelDeclaration(
          travelerCategory: 'Penumpang',
          direction: 'Keberangkatan',
          originOrDestination: 'Bandara Halim Perdanakusuma',
          travelDateLabel: 'Hari Ini',
        ),
      ),
    ]);
  }

  ScreeningTicketModel ensureParticipantTicket(UserModel user) {
    final index = _tickets.indexWhere(
      (t) => t.participantEmail.toLowerCase() == user.email.toLowerCase(),
    );

    if (index != -1) {
      final existing = _tickets[index];
      final syncedCode = _syncTicketCodeWithPos(
        existing.ticketCode,
        user.activePosCode,
      );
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
      tbSummaryLabel: 'Belum isi skrining mandiri',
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
    _saveTicketToSupabase(created);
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

  /// Evaluasi hasil skrining mandiri & simpan ke Supabase (tabel screenings & tickets).
  Future<ScreeningTicketModel> evaluateSelfScreening({
    required UserModel user,
    required Map<String, bool> answers,
    TravelDeclaration? declaration,
  }) async {
    final current = ensureParticipantTicket(user);
    final batuk = answers['tb_batuk'] ?? false;
    final demam = answers['tb_demam'] ?? false;
    final kontak = answers['tb_kontak'] ?? false;
    final hivFlag = answers['hiv_rahasia'] ?? false;

    final triggeredIndicators = <String>[
      if (batuk) 'Batuk >= 2 minggu',
      if (demam) 'Demam ringan / keringat malam',
      if (kontak) 'Riwayat kontak erat TB',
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
        ? 'Risiko rendah (0/3 indikator TB)'
        : 'Perlu evaluasi ($tbYesCount/3 indikator TB)';

    final hivPrivacySummary = hivFlag
        ? 'Permintaan konsultasi VCT tertutup dijadwalkan terpisah (rincian terkunci).'
        : 'Tidak ada permintaan konseling khusus (rincian terkunci).';

    final recommendation = switch (risk) {
      ScreeningRisk.prioritasTindakLanjut => 'Tidak perlu khawatir — hasil ini bukan diagnosis medis. Tunjukkan tiket di pos untuk konsultasi tertutup bersama petugas.',
      ScreeningRisk.perhatian => 'Tunjukkan tiket Anda di loket pos tujuan untuk pengecekan singkat dan arahan petugas.',
      ScreeningRisk.rendah => 'Tiket Anda siap dipindai. Bawa KTP/Paspor/Buku Pelaut dan tunjukkan kode QR saat tiba di loket.',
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

    // Simpan ke Supabase
    await _saveScreeningAndTicketToSupabase(
      user: user,
      ticket: updated,
      answers: answers,
      tbSummary: tbSummary,
    );

    return updated;
  }

  Future<void> _saveScreeningAndTicketToSupabase({
    required UserModel user,
    required ScreeningTicketModel ticket,
    required Map<String, bool> answers,
    required String tbSummary,
  }) async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) return;

    try {
      final insertedScreening = await client
          .from('screenings')
          .insert({
            'user_id': authUser.id,
            'status': 'selesai',
            'result_summary': tbSummary,
            'screening_data': answers,
          })
          .select('id')
          .single();

      await _saveTicketToSupabase(
        ticket,
        screeningId: insertedScreening['id'] as String?,
      );
    } catch (e) {
      debugPrint('Supabase saveScreening error: $e');
    }
  }

  Future<void> _saveTicketToSupabase(
    ScreeningTicketModel ticket, {
    String? screeningId,
  }) async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) return;

    try {
      final payload = <String, dynamic>{
        'user_id': authUser.id,
        'ticket_code': ticket.ticketCode,
        'participant_name': ticket.participantName,
        'participant_email': ticket.participantEmail,
        'nik_or_passport_masked': ticket.nikOrPassportMasked,
        'pos_code': ticket.posCode,
        'status': ticket.status.name,
        'tb_summary_label': ticket.tbSummaryLabel,
        'hiv_privacy_code': ticket.hivPrivacyCode,
        'officer_note': ticket.officerNote,
        'tb_triggered_indicators': ticket.tbTriggeredIndicators,
        'filled_at': ticket.filledAt?.toIso8601String(),
        'expires_at': ticket.expiresAt.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (screeningId != null) {
        payload['screening_id'] = screeningId;
      }
      if (ticket.declaration != null) {
        payload['declaration'] = {
          'travelerCategory': ticket.declaration!.travelerCategory,
          'direction': ticket.declaration!.direction,
          'originOrDestination': ticket.declaration!.originOrDestination,
          'travelDateLabel': ticket.declaration!.travelDateLabel,
        };
      }

      await client.from('tickets').upsert(payload, onConflict: 'ticket_code');
    } catch (e) {
      debugPrint('Supabase saveTicket error: $e');
    }
  }

  void updateParticipantPos(UserModel user, String posCode) {
    final current = ensureParticipantTicket(user);
    final updated = current.copyWith(
      posCode: posCode,
      ticketCode: _syncTicketCodeWithPos(current.ticketCode, posCode),
      updatedAt: DateTime.now(),
    );
    _upsertTicket(updated);
    _participantTicket = updated;
    _saveTicketToSupabase(updated);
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
    return _tickets
        .where((ticket) {
          final matchesStatus =
              statusFilter == null || ticket.status == statusFilter;
          final matchesPos =
              posCodeFilter == null || ticket.posCode == posCodeFilter;
          final matchesQuery =
              normalizedQuery.isEmpty ||
              ticket.participantName.toLowerCase().contains(normalizedQuery) ||
              ticket.ticketCode.toLowerCase().contains(normalizedQuery) ||
              ticket.posCode.toLowerCase().contains(normalizedQuery);
          return matchesStatus && matchesPos && matchesQuery;
        })
        .toList(growable: false);
  }

  Future<ScreeningTicketModel?> verifyTicket({
    required String ticketCode,
    required ScreeningStatus newStatus,
    required String officerNote,
    String? officerName,
  }) async {
    final index = _tickets.indexWhere(
      (t) => t.ticketCode.toUpperCase() == ticketCode.trim().toUpperCase(),
    );
    if (index == -1) return null;

    final previous = _tickets[index];
    final cleanNote = officerNote.trim().isEmpty
        ? switch (newStatus) {
            ScreeningStatus.terverifikasi =>
              'Terverifikasi petugas di ${PosBkkCatalog.byCode(previous.posCode).shortName}.',
            ScreeningStatus.tindakLanjut =>
              'Diarahkan untuk konsultasi tertutup di ruang karantina.',
            ScreeningStatus.menunggu => 'Dikembalikan ke antrean menunggu.',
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

    // Update status tiket ke Supabase
    final client = _client;
    if (client != null && client.auth.currentUser != null) {
      try {
        await client
            .from('tickets')
            .update({
              'status': newStatus.name,
              'is_used': newStatus == ScreeningStatus.terverifikasi,
              'officer_note': cleanNote,
              'verified_by': officerName ?? 'Petugas BKK Cilacap',
              'scanned_at': now.toIso8601String(),
              'scanned_by': client.auth.currentUser!.id,
              'updated_at': now.toIso8601String(),
            })
            .eq('ticket_code', updated.ticketCode);
      } catch (e) {
        debugPrint('Supabase verifyTicket error: $e');
      }
    }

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

  ScreeningTicketModel _mapRowToTicket(Map<String, dynamic> map) {
    final statusName = (map['status'] as String?) ?? 'menunggu';
    final status = switch (statusName) {
      'terverifikasi' => ScreeningStatus.terverifikasi,
      'tindakLanjut' => ScreeningStatus.tindakLanjut,
      _ => ScreeningStatus.menunggu,
    };

    final declRaw = map['declaration'];
    TravelDeclaration? declaration;
    if (declRaw is Map) {
      declaration = TravelDeclaration(
        travelerCategory:
            (declRaw['travelerCategory'] as String?) ?? 'Penumpang',
        direction: (declRaw['direction'] as String?) ?? 'Keberangkatan',
        originOrDestination:
            (declRaw['originOrDestination'] as String?) ?? 'Cilacap',
        travelDateLabel: (declRaw['travelDateLabel'] as String?) ?? 'Hari Ini',
      );
    }

    final indicatorsRaw = map['tb_triggered_indicators'];
    final indicators = indicatorsRaw is List
        ? indicatorsRaw.map((e) => e.toString()).toList()
        : <String>[];

    final createdAt =
        DateTime.tryParse(map['created_at']?.toString() ?? '') ??
        DateTime.now();
    return ScreeningTicketModel(
      ticketCode: (map['ticket_code'] as String?) ?? 'BKK-P01-0000',
      participantName: (map['participant_name'] as String?) ?? 'Peserta',
      participantEmail: (map['participant_email'] as String?) ?? '',
      nikOrPassportMasked: (map['nik_or_passport_masked'] as String?) ?? '',
      posCode: (map['pos_code'] as String?) ?? 'POS-01',
      status: status,
      tbSummaryLabel:
          (map['tb_summary_label'] as String?) ?? 'Belum isi skrining mandiri',
      hivPrivacyCode: (map['hiv_privacy_code'] as String?) ?? 'HIV-LOCKED',
      officerNote: (map['officer_note'] as String?) ?? '',
      issuedAt: createdAt,
      expiresAt:
          DateTime.tryParse(map['expires_at']?.toString() ?? '') ??
          createdAt.add(const Duration(hours: 24)),
      filledAt: DateTime.tryParse(map['filled_at']?.toString() ?? ''),
      verifiedAt: DateTime.tryParse(map['scanned_at']?.toString() ?? ''),
      verifiedBy: map['verified_by'] as String?,
      tbTriggeredIndicators: indicators,
      declaration: declaration,
      updatedAt:
          DateTime.tryParse(map['updated_at']?.toString() ?? '') ?? createdAt,
    );
  }
}
