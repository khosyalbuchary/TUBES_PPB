enum PosTransportMode {
  laut,
  udara;

  String get label => switch (this) {
        PosTransportMode.laut => 'Jalur Laut',
        PosTransportMode.udara => 'Jalur Udara',
      };
}

/// Representasi Pos Layanan Balai Kekarantinaan Kesehatan (BKK) Cilacap.
class PosBkkModel {
  const PosBkkModel({
    required this.code,
    required this.ticketPrefix,
    required this.name,
    required this.shortName,
    required this.location,
    required this.mode,
    required this.operatingHours,
    required this.estimatedQueueLabel,
    required this.verificationDurationLabel,
    required this.servedAudience,
    required this.simContactPhone,
    required this.counterFlowSteps,
    required this.services,
    required this.mapNormalizedX,
    required this.mapNormalizedY,
    required this.officerCounter,
    required this.guidanceNote,
  });

  final String code;
  final String ticketPrefix;
  final String name;
  final String shortName;
  final String location;
  final PosTransportMode mode;
  final String operatingHours;
  final String estimatedQueueLabel;
  final String verificationDurationLabel;
  final String servedAudience;
  final String simContactPhone;
  final List<String> counterFlowSteps;
  final List<String> services;
  final double mapNormalizedX;
  final double mapNormalizedY;
  final String officerCounter;
  final String guidanceNote;
}

class PosBkkCatalog {
  static const List<PosBkkModel> all = [
    PosBkkModel(
      code: 'POS-01',
      ticketPrefix: 'P01',
      name: 'POS-01 Pelabuhan Tanjung Intan',
      shortName: 'Pelabuhan Tanjung Intan',
      location: 'Jl. Laut Jawa, Tambakreja, Cilacap Selatan',
      mode: PosTransportMode.laut,
      operatingHours: '07.00 – 21.00 WIB (Mengikuti jadwal sandar kapal)',
      estimatedQueueLabel: '±8–12 menit (Simulasi)',
      verificationDurationLabel: '±3–5 menit di loket (Simulasi)',
      servedAudience:
          'Pelaut, awak kapal (ABK), pekerja maritim, & penumpang kapal laut',
      simContactPhone: '(0282) 530-101 · Nomor Simulasi',
      counterFlowSteps: [
        'Check-in QR di Loket Karantina Dermaga 2',
        'Cek identitas KTP / Paspor / Buku Pelaut',
        'Arahan petugas & validasi paspor kesehatan',
      ],
      services: [
        'Skrining Gejala TB Pelaut & ABK',
        'Konseling & Rujukan HIV Rahasia',
        'Verifikasi Tiket QR & Buku Kesehatan Pelaut',
      ],
      mapNormalizedX: 0.44,
      mapNormalizedY: 0.68,
      officerCounter: 'Loket Karantina Dermaga 2',
      guidanceNote:
          'Siapkan KTP/Paspor atau Buku Pelaut sebelum mendekati Loket Karantina Dermaga 2.',
    ),
    PosBkkModel(
      code: 'POS-02',
      ticketPrefix: 'P02',
      name: 'POS-02 Bandara Tunggul Wulung',
      shortName: 'Bandara Tunggul Wulung',
      location: 'Jl. Raya Tritih Lor, Jeruklegi, Cilacap',
      mode: PosTransportMode.udara,
      operatingHours: '06.00 – 17.00 WIB (Mengikuti jadwal penerbangan)',
      estimatedQueueLabel: '±5–9 menit (Simulasi)',
      verificationDurationLabel: '±2–4 menit di loket (Simulasi)',
      servedAudience:
          'Penumpang penerbangan domestik, kru pesawat, & pelaku perjalanan dinas',
      simContactPhone: '(0282) 530-202 · Nomor Simulasi',
      counterFlowSteps: [
        'Check-in QR di Pos Kesehatan Terminal Utama',
        'Cek identitas KTP / Paspor & boarding pass',
        'Arahan petugas sebelum masuk area keberangkatan',
      ],
      services: [
        'Skrining Gejala TB Penumpang & Kru Penerbangan',
        'Konseling & Rujukan HIV Rahasia',
        'Verifikasi Tiket QR Terminal Keberangkatan',
      ],
      mapNormalizedX: 0.64,
      mapNormalizedY: 0.27,
      officerCounter: 'Pos Kesehatan Terminal Utama',
      guidanceNote:
          'Tunjukkan Tiket QR minimal 45 menit sebelum boarding di Pos Kesehatan Terminal Utama.',
    ),
  ];

  static PosBkkModel byCode(String code) {
    return all.firstWhere(
      (pos) => pos.code == code,
      orElse: () => all.first,
    );
  }
}
