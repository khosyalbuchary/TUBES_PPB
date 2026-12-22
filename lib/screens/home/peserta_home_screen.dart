import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/pos_bkk_model.dart';
import '../../models/screening_ticket_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/auth_service.dart';
import '../../services/screening_service.dart';
import '../../widgets/portal_ui.dart';
import '../../widgets/sikekar_motion.dart';

class PesertaHomeScreen extends StatefulWidget {
  const PesertaHomeScreen({super.key});

  @override
  State<PesertaHomeScreen> createState() => _PesertaHomeScreenState();
}

class _PesertaHomeScreenState extends State<PesertaHomeScreen> {
  int _tabIndex = 0;
  bool _qrLightBoost = false;
  final Map<String, bool> _prepChecklist = {
    'doc': true,
    'pos': false,
    'mask': false,
  };

  static const _navItems = [
    (
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard_rounded,
      label: 'Ringkasan',
    ),
    (
      icon: Icons.qr_code_2_outlined,
      selectedIcon: Icons.qr_code_2_rounded,
      label: 'Tiket QR',
    ),
    (
      icon: Icons.map_outlined,
      selectedIcon: Icons.map_rounded,
      label: 'Pos BKK',
    ),
    (
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book_rounded,
      label: 'Panduan',
    ),
  ];

  Future<void> _copyTicketCode(String code) async {
    triggerLightHaptic();
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode tiket $code disalin ke clipboard (Simulasi).'),
      ),
    );
  }

  Future<void> _selectParticipantPos(UserModel user, String posCode) async {
    final auth = context.read<AuthProvider>();
    final screening = context.read<ScreeningService>();
    await auth.updateActivePos(posCode);
    screening.updateParticipantPos(
      user.copyWith(activePosCode: posCode),
      posCode,
    );
  }

  void _openNotificationsSheet(
    ScreeningTicketModel ticket,
    PosBkkModel activePos,
  ) {
    final colors = context.sikekarColors;
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Notifikasi Portal Peserta',
      subtitle: 'Pembaruan tiket & jadwal pos (Simulasi)',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LedgerRow(
              title: 'Tiket ${ticket.ticketCode} (${ticket.validityLabel})',
              subtitle:
                  'Terikat pada ${activePos.name} (${activePos.operatingHours}).',
              leading: Icon(
                Icons.qr_code_2_rounded,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Status Skrining: ${ticket.status.label}',
              subtitle: ticket.officerNote,
              leading: Icon(
                Icons.verified_outlined,
                color: colors.champagne,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Pemisahan Privasi Data HIV',
              subtitle:
                  'Informasi konseling privat tetap terkunci dan tidak tampil di antrean loket umum.',
              leading: Icon(
                Icons.shield_outlined,
                color: colors.brandPrimary,
                size: 20,
              ),
              showDivider: false,
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Tutup Notifikasi',
              variant: TactileButtonVariant.secondary,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  /// Wizard Skrining Mandiri:
  /// Langkah 0: Deklarasi Perjalanan + Disclaimer "bukan diagnosis medis"
  /// Langkah 1-3: 3 pertanyaan TB (dengan "Mengapa ditanyakan?")
  /// Langkah 4: Layar Informed Consent Kerahasiaan (checkbox wajib)
  /// Langkah 5: Pertanyaan 4 risiko HIV opsional/rahasia (dengan "Mengapa ditanyakan?")
  void _openStepScreeningSheet(UserModel user, ScreeningTicketModel ticket) {
    final screening = context.read<ScreeningService>();
    final questions = ScreeningService.selfScreeningQuestions;

    var step = 0; // 0: deklarasi, 1..3: TB, 4: consent, 5: HIV
    var travelerCategory = ticket.declaration?.travelerCategory ?? 'Penumpang';
    var direction = ticket.declaration?.direction ?? 'Keberangkatan';
    final routeController = TextEditingController(
      text: ticket.declaration?.originOrDestination ?? 'Pelabuhan Tanjung Perak',
    );
    var travelDateLabel = ticket.declaration?.travelDateLabel ?? 'Hari Ini';
    var consentChecked = false;
    final answers = <String, bool>{
      for (final q in questions) q.id: false,
    };
    var submitting = false;

    const totalWizardSteps = 6;

    showEditorialBottomSheet<void>(
      context: context,
      title: 'Skrining Mandiri TB & HIV',
      subtitle: 'Langkah bertahap (±2 menit · Mode Simulasi)',
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final colors = context.sikekarColors;

            Widget buildWizardBody() {
              if (step == 0) {
                return Column(
                  key: const ValueKey('wizard_step_0'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.champagneTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Catatan penting: Skrining awal ini bukan diagnosis medis dan tidak menggantikan pemeriksaan dokter di fasilitas kesehatan.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                          color: colors.waitingText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const SectionLabel('LANGKAH 0 · DEKLARASI PERJALANAN'),
                    const SizedBox(height: 8),
                    SlidingSegmentedControl<String>(
                      items: const [
                        (value: 'Penumpang', label: 'Penumpang'),
                        (value: 'Awak Kapal', label: 'Awak Kapal'),
                        (value: 'Lainnya', label: 'Lainnya'),
                      ],
                      selectedValue: travelerCategory,
                      onChanged: (v) =>
                          setSheetState(() => travelerCategory = v),
                    ),
                    const SizedBox(height: 10),
                    SlidingSegmentedControl<String>(
                      items: const [
                        (value: 'Kedatangan', label: 'Kedatangan'),
                        (value: 'Keberangkatan', label: 'Keberangkatan'),
                      ],
                      selectedValue: direction,
                      onChanged: (v) => setSheetState(() => direction = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: routeController,
                      decoration: InputDecoration(
                        labelText: direction == 'Kedatangan'
                            ? 'Kota / Pelabuhan / Bandara Asal'
                            : 'Kota / Pelabuhan / Bandara Tujuan',
                        hintText: 'Contoh: Pelabuhan Tanjung Perak',
                        prefixIcon: const Icon(Icons.route_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SlidingSegmentedControl<String>(
                      items: const [
                        (value: 'Hari Ini', label: 'Hari Ini'),
                        (value: 'Besok', label: 'Besok'),
                        (value: 'Jadwal Sandar', label: 'Jadwal Sandar'),
                      ],
                      selectedValue: travelDateLabel,
                      onChanged: (v) =>
                          setSheetState(() => travelDateLabel = v),
                    ),
                  ],
                );
              }

              if (step >= 1 && step <= 3) {
                final q = questions[step - 1];
                final currentAnswer = answers[q.id] ?? false;
                return Column(
                  key: ValueKey(q.id),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      q.category,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: colors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      q.prompt,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.elevatedWell,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            q.whyAsked,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: colors.brandPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            q.helper,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.45,
                              color: colors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SlidingSegmentedControl<bool>(
                      items: const [
                        (value: false, label: 'Tidak'),
                        (value: true, label: 'Ya'),
                      ],
                      selectedValue: currentAnswer,
                      onChanged: (val) =>
                          setSheetState(() => answers[q.id] = val),
                    ),
                  ],
                );
              }

              if (step == 4) {
                return Column(
                  key: const ValueKey('wizard_consent'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionLabel('PERSETUJUAN KERAHASIAAN (INFORMED CONSENT)'),
                    const SizedBox(height: 8),
                    Text(
                      'Perlindungan Privasi Pertanyaan Terakhir',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: colors.waitingBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Pertanyaan ke-4 bersifat opsional & rahasia terkait layanan konseling VCT/HIV. Jawaban Anda TIDAK akan pernah tampil pada daftar antrean loket umum dan hanya dapat diakses konselor resmi di ruang tertutup.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          color: colors.waitingText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () {
                        triggerLightHaptic();
                        setSheetState(() => consentChecked = !consentChecked);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.elevatedWell,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: consentChecked,
                              activeColor: colors.brandPrimary,
                              onChanged: (v) => setSheetState(
                                () => consentChecked = v ?? false,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Saya memahami jaminan kerahasiaan ini dan bersedia melanjutkan ke pertanyaan terakhir secara sukarela.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: colors.inkPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }

              // Step 5: Pertanyaan 4 HIV
              final q = questions[3];
              final currentAnswer = answers[q.id] ?? false;
              return Column(
                key: ValueKey(q.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    q.category,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: colors.champagne,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    q.prompt,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.waitingBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.whyAsked,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: colors.waitingText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          q.helper,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: colors.waitingText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SlidingSegmentedControl<bool>(
                    items: const [
                      (value: false, label: 'Tidak'),
                      (value: true, label: 'Ya, Jadwalkan Privat'),
                    ],
                    selectedValue: currentAnswer,
                    onChanged: (val) =>
                        setSheetState(() => answers[q.id] = val),
                  ),
                ],
              );
            }

            final canProceed = step != 4 || consentChecked;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const SimulationBadge(label: 'SIMULASI'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tahap ${step + 1} dari $totalWizardSteps',
                        style: AppTypography.mono(
                          color: colors.inkSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: (step + 1) / totalWizardSteps),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, _) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: val,
                        minHeight: 6,
                        backgroundColor: colors.elevatedWell,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(colors.brandPrimary),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutCubic,
                  child: buildWizardBody(),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (step > 0) ...[
                      Expanded(
                        child: TactileButton(
                          label: 'Sebelumnya',
                          variant: TactileButtonVariant.secondary,
                          onPressed: submitting
                              ? null
                              : () => setSheetState(() => step--),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: TactileButton(
                        label: step < totalWizardSteps - 1
                            ? 'Lanjut'
                            : 'Simpan & Evaluasi',
                        trailingIcon: step < totalWizardSteps - 1
                            ? Icons.arrow_forward_rounded
                            : Icons.check_rounded,
                        isLoading: submitting,
                        onPressed: !canProceed
                            ? null
                            : () async {
                                if (step < totalWizardSteps - 1) {
                                  setSheetState(() => step++);
                                  return;
                                }
                                setSheetState(() => submitting = true);
                                final routeText =
                                    routeController.text.trim().isEmpty
                                        ? 'Cilacap'
                                        : routeController.text.trim();
                                final updated =
                                    await screening.evaluateSelfScreening(
                                  user: user,
                                  answers: answers,
                                  declaration: TravelDeclaration(
                                    travelerCategory: travelerCategory,
                                    direction: direction,
                                    originOrDestination: routeText,
                                    travelDateLabel: travelDateLabel,
                                  ),
                                );
                                if (!sheetContext.mounted) return;
                                Navigator.of(sheetContext).pop();
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Skrining selesai: ${updated.currentRisk.label} (Simulasi).',
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(routeController.dispose);
  }

  void _openHistoryDetailSheet(ScreeningHistoryEntry entry) {
    final pos = PosBkkCatalog.byCode(entry.posCode);
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Ringkasan Kunjungan · ${entry.ticketCode}',
      subtitle: '${pos.name} (${entry.dateLabel})',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StatusPill(status: entry.status),
                const SizedBox(width: 8),
                const SimulationBadge(label: 'RIWAYAT SIMULASI'),
              ],
            ),
            const SizedBox(height: 12),
            LedgerRow(
              title: 'Rute Deklarasi',
              subtitle: entry.routeSummary,
            ),
            LedgerRow(
              title: 'Ringkasan Non-Sensitif TB',
              subtitle: entry.tbSummaryLabel,
            ),
            LedgerRow(
              title: 'Catatan Petugas Pos',
              subtitle: entry.note,
              showDivider: false,
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Tutup Ringkasan',
              variant: TactileButtonVariant.secondary,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  void _openPrintSummaryModal(
    UserModel user,
    ScreeningTicketModel ticket,
    PosBkkModel activePos,
  ) {
    final colors = context.sikekarColors;
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Simpan Ringkasan Tiket QR',
      subtitle:
          'Siapkan tangkapan layar (screenshot) sebagai cadangan bila sinyal lemah di dermaga/terminal',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.elevatedWell,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'PASPOR KEKARANTINAAN BKK CILACAP',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: colors.champagne,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user.name,
                    style: AppTypography.displaySerif(
                      color: colors.inkPrimary,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${user.maskedNikOrPassport} · ${activePos.code}',
                    style: AppTypography.mono(
                      color: colors.inkSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SimQrCodeBox(
                    code: ticket.ticketCode,
                    size: 132,
                    highContrastLight: true,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Terbit: ${formatSikekarDateTime(ticket.issuedAt)}\nBerlaku s.d.: ${formatSikekarDateTime(ticket.expiresAt)} (Simulasi)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: colors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    label: 'Salin Kode',
                    variant: TactileButtonVariant.secondary,
                    leadingIcon: Icons.copy_rounded,
                    onPressed: () {
                      _copyTicketCode(ticket.ticketCode);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactileButton(
                    label: 'Selesai',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _confirmLogout() {
    final auth = context.read<AuthProvider>();
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Keluar dari Sesi SiKekar?',
      subtitle: 'Sesi aktif di perangkat ini akan ditutup.',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Anda perlu masuk kembali untuk mengakses tiket QR skrining Anda.',
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    label: 'Batal',
                    variant: TactileButtonVariant.secondary,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactileButton(
                    label: 'Keluar',
                    isDestructive: true,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      auth.logout();
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final screening = context.watch<ScreeningService>();
    final user = auth.user;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ticket = screening.ensureParticipantTicket(user);
    final activePos = PosBkkCatalog.byCode(ticket.posCode);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 1080) {
          return _buildDesktopShell(
            user: user,
            ticket: ticket,
            activePos: activePos,
            theme: theme,
            screening: screening,
            maskedToken: auth.maskedToken,
          );
        }
        if (width >= 768) {
          return _buildTabletShell(
            user: user,
            ticket: ticket,
            activePos: activePos,
            theme: theme,
            screening: screening,
            maskedToken: auth.maskedToken,
          );
        }

        return Scaffold(
          backgroundColor: colors.canvas,
          appBar: AppBar(
            backgroundColor: colors.surface,
            titleSpacing: 16,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SiKekar · Peserta',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  activePos.shortName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: colors.inkSecondary),
                ),
              ],
            ),
            actions: [
              const Padding(
                padding: EdgeInsets.only(right: 2),
                child: SimulationBadge(label: 'SIMULASI'),
              ),
              IconButton(
                onPressed: () {
                  triggerLightHaptic();
                  _openNotificationsSheet(ticket, activePos);
                },
                tooltip: 'Notifikasi Simulasi',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 22),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: colors.champagne,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  triggerLightHaptic();
                  theme.toggleTheme();
                },
                tooltip: 'Ubah Tema',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  theme.isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: colors.surfaceRim),
            ),
          ),
          body: SafeArea(
            top: false,
            child: ObsidianAmbientBackground(
              child: _buildAnimatedTabBody(
                user: user,
                ticket: ticket,
                activePos: activePos,
                screening: screening,
                maskedToken: auth.maskedToken,
                layoutWidth: width,
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border:
                  Border(top: BorderSide(color: colors.surfaceRim, width: 1)),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (index) {
                triggerSelectionHaptic();
                setState(() => _tabIndex = index);
              },
              destinations: _navItems
                  .map(
                    (item) => NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabletShell({
    required UserModel user,
    required ScreeningTicketModel ticket,
    required PosBkkModel activePos,
    required ThemeProvider theme,
    required ScreeningService screening,
    required String maskedToken,
  }) {
    final colors = context.sikekarColors;
    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildStickyTopBar(
              user: user,
              ticket: ticket,
              activePos: activePos,
              theme: theme,
              breadcrumbLabel: _navItems[_tabIndex].label,
              compact: true,
            ),
            Expanded(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (i) {
                      triggerSelectionHaptic();
                      setState(() => _tabIndex = i);
                    },
                    backgroundColor: colors.sidebarBg,
                    labelType: NavigationRailLabelType.all,
                    indicatorColor:
                        colors.brandPrimary.withValues(alpha: 0.12),
                    destinations: _navItems
                        .map(
                          (item) => NavigationRailDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: Text(item.label),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  Container(width: 1, color: colors.surfaceRim),
                  Expanded(
                    child: ObsidianAmbientBackground(
                      child: _buildAnimatedTabBody(
                        user: user,
                        ticket: ticket,
                        activePos: activePos,
                        screening: screening,
                        maskedToken: maskedToken,
                        layoutWidth: 800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopShell({
    required UserModel user,
    required ScreeningTicketModel ticket,
    required PosBkkModel activePos,
    required ThemeProvider theme,
    required ScreeningService screening,
    required String maskedToken,
  }) {
    final colors = context.sikekarColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SizedBox.expand(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sidebar kiri 256px menyatu dengan tema + pemisah kanan halus
            Container(
              width: 256,
              decoration: BoxDecoration(
                color: colors.sidebarBg,
                border: Border(
                  right: BorderSide(color: colors.surfaceRim, width: 1),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SikekarWordmark(darkSurface: isDark, compact: true),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Text(
                      'Portal Kekarantinaan Peserta',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: SectionLabel('NAVIGASI PORTAL'),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _navItems.length; i++) ...[
                    _ShellSidebarItem(
                      icon: _tabIndex == i
                          ? _navItems[i].selectedIcon
                          : _navItems[i].icon,
                      label: _navItems[i].label,
                      selected: _tabIndex == i,
                      onTap: () => setState(() => _tabIndex = i),
                    ),
                    const SizedBox(height: 4),
                  ],
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.elevatedWell,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        BotanicalAvatar(name: user.name, size: 38),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: colors.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ticket.ticketCode,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.mono(
                                  color: colors.champagne,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TactileButton(
                    label: 'Keluar Sesi',
                    variant: TactileButtonVariant.ghost,
                    leadingIcon: Icons.logout_rounded,
                    isDestructive: true,
                    onPressed: _confirmLogout,
                  ),
                ],
              ),
            ),

            // Area kanan: Sticky Top Bar 68px + Konten Bento Grid maxWidth 1400px
            Expanded(
              child: ObsidianAmbientBackground(
                child: Column(
                  children: [
                    _buildStickyTopBar(
                      user: user,
                      ticket: ticket,
                      activePos: activePos,
                      theme: theme,
                      breadcrumbLabel: _navItems[_tabIndex].label,
                      compact: false,
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1400),
                          child: _buildAnimatedTabBody(
                            user: user,
                            ticket: ticket,
                            activePos: activePos,
                            screening: screening,
                            maskedToken: maskedToken,
                            layoutWidth: 1360,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyTopBar({
    required UserModel user,
    required ScreeningTicketModel ticket,
    required PosBkkModel activePos,
    required ThemeProvider theme,
    required String breadcrumbLabel,
    required bool compact,
  }) {
    final colors = context.sikekarColors;

    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 28),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.surfaceRim, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                if (!compact) ...[
                  Flexible(
                    child: Text(
                      'SiKekar  /  Peserta  /',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    breadcrumbLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const SimulationBadge(label: 'SIMULASI'),
              ],
            ),
          ),

          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: colors.elevatedWell,
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: activePos.code,
                borderRadius: BorderRadius.circular(12),
                dropdownColor: colors.surface,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: colors.inkSecondary,
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.inkPrimary,
                ),
                items: PosBkkCatalog.all
                    .map(
                      (pos) => DropdownMenuItem<String>(
                        value: pos.code,
                        child: Text(
                          compact
                              ? pos.code
                              : '${pos.code} · ${pos.shortName}',
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (code) {
                  if (code != null) {
                    triggerSelectionHaptic();
                    _selectParticipantPos(user, code);
                  }
                },
              ),
            ),
          ),
          const SizedBox(width: 8),

          IconButton(
            onPressed: () {
              triggerLightHaptic();
              _openNotificationsSheet(ticket, activePos);
            },
            tooltip: 'Notifikasi Simulasi',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  size: 22,
                  color: colors.inkPrimary,
                ),
                Positioned(
                  right: -1,
                  top: -1,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.champagne,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),

          ThemeTogglePill(
            isDark: theme.isDark,
            compact: compact,
            onPressed: () {
              triggerLightHaptic();
              theme.toggleTheme();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedTabBody({
    required UserModel user,
    required ScreeningTicketModel ticket,
    required PosBkkModel activePos,
    required ScreeningService screening,
    required String maskedToken,
    required double layoutWidth,
  }) {
    final twoColumns = layoutWidth >= 768;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0.02, 0),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(
        key: ValueKey('${_tabIndex}_$twoColumns'),
        child: switch (_tabIndex) {
          0 => _buildSummaryTab(
              user,
              ticket,
              activePos,
              screening,
              layoutWidth: layoutWidth,
            ),
          1 => _buildTicketTab(
              user,
              ticket,
              activePos,
              twoColumns: twoColumns,
            ),
          2 => _buildPosTab(
              user,
              activePos,
              screening,
              twoColumns: twoColumns,
            ),
          _ => _buildGuideTab(
              user,
              maskedToken,
              twoColumns: twoColumns,
            ),
        },
      ),
    );
  }

  Widget _buildSummaryTab(
    UserModel user,
    ScreeningTicketModel ticket,
    PosBkkModel activePos,
    ScreeningService screening, {
    required double layoutWidth,
  }) {
    final colors = context.sikekarColors;
    final eval = ticket.evaluation;
    final screeningDone = eval != null;
    final checklistDoneCount =
        _prepChecklist.values.where((v) => v).length + (screeningDone ? 1 : 0);
    final historyEntries = screening.participantHistory;
    final isWideDesktop = layoutWidth >= 1080;
    final twoColumns = layoutWidth >= 768;

    // 1. Hero Banner gelap ber-TopographicContourPainter
    final heroBanner = Container(
      decoration: BoxDecoration(
        gradient: colors.darkPanelGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: colors.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: TopographicContourPainter(
          lineColor: const Color(0xFF43B09D).withValues(alpha: 0.09),
          brassColor: colors.champagne.withValues(alpha: 0.12),
          showAmbient: true,
        ),
        child: Padding(
          padding: EdgeInsets.all(twoColumns ? 28 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const SimulationBadge(
                    label: 'PASPOR KEKARANTINAAN · SIMULASI',
                    darkSurface: true,
                  ),
                  StatusPill(status: ticket.status),
                  Material(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => _copyTicketCode(ticket.ticketCode),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ticket.ticketCode,
                              style: AppTypography.mono(
                                color: colors.champagne,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.copy_rounded,
                              size: 13.5,
                              color: colors.darkInkPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Selamat datang, ${user.name}',
                style: AppTypography.displaySerif(
                  color: colors.darkInkPrimary,
                  fontSize: twoColumns ? 30 : 24,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pos tujuan aktif: ${activePos.name} · Identitas ${user.maskedNikOrPassport}',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: colors.darkInkSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TactileButton(
                    label: 'Mulai Skrining TB & HIV',
                    trailingIcon: Icons.arrow_forward_rounded,
                    variant: TactileButtonVariant.invertedWhite,
                    fullWidth: false,
                    onPressed: () => _openStepScreeningSheet(user, ticket),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      triggerSelectionHaptic();
                      setState(() => _tabIndex = 1);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: colors.darkInkPrimary,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const Text('Lihat Tiket QR'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    // 2. Strip "Langkah Anda Saat Ini" dinamis mengikuti status
    final String nextActionMessage;
    final Color nextActionTint;
    final Color nextActionInk;
    if (!screeningDone) {
      nextActionMessage =
          'Lengkapi deklarasi perjalanan & 4 pertanyaan skrining awal (±2 menit) agar tiket QR siap digunakan di pos.';
      nextActionTint = colors.champagneTint;
      nextActionInk = colors.waitingText;
    } else if (eval.risk == ScreeningRisk.rendah &&
        ticket.status != ScreeningStatus.tindakLanjut) {
      nextActionMessage =
          'Tiket Anda siap dipindai. Bawa KTP/Paspor/Buku Pelaut dan tunjukkan kode QR saat tiba di loket.';
      nextActionTint = colors.verifiedBg;
      nextActionInk = colors.verifiedText;
    } else {
      nextActionMessage =
          'Tidak perlu khawatir — hasil ini bukan diagnosis medis. Tunjukkan tiket Anda di pos untuk konsultasi tertutup bersama petugas.';
      nextActionTint = colors.waitingBg;
      nextActionInk = colors.waitingText;
    }

    final currentStepBanner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: nextActionTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.explore_outlined,
            size: 20,
            color: nextActionInk,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LANGKAH ANDA SAAT INI',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.25,
                    color: nextActionInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  nextActionMessage,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: colors.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          GlossaryHelpButton(
            onPressed: () => showStatusGlossarySheet(context),
          ),
        ],
      ),
    );

    // 3. 4 KPI Cards (Status Skrining, Pos Tujuan, Kesiapan Berkas, Estimasi Antrean Simulasi)
    final queueEstMinutes = screeningDone
        ? (activePos.code == 'POS-01' ? 8 : 5)
        : (activePos.code == 'POS-01' ? 10 : 7);

    final kpiCards = [
      HoverSpotlightCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: SectionLabel('STATUS SKRINING')),
                GlossaryHelpButton(
                  onPressed: () => showStatusGlossarySheet(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            StatusPill(status: ticket.status),
            const SizedBox(height: 6),
            Text(
              ticket.validityLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: colors.inkSecondary),
            ),
          ],
        ),
      ),
      _ParticipantKpiCard(
        label: 'POS TUJUAN',
        value: activePos.code == 'POS-01' ? 1 : 2,
        prefix: 'POS-0',
        suffix: '',
        caption: activePos.shortName,
        accent: colors.brandPrimary,
      ),
      _ParticipantKpiCard(
        label: 'KESIAPAN BERKAS',
        value: checklistDoneCount,
        suffix: ' / 4',
        caption: 'Checklist pos terpenuhi',
        accent: checklistDoneCount == 4 ? colors.verifiedText : colors.champagne,
      ),
      _ParticipantKpiCard(
        label: 'ESTIMASI ANTREAN',
        value: queueEstMinutes,
        prefix: '±',
        suffix: ' mnt',
        caption: 'Perkiraan loket (Simulasi)',
        accent: colors.inkPrimary,
      ),
    ];

    final kpiGrid = isWideDesktop
        ? Row(
            children: [
              for (var i = 0; i < kpiCards.length; i++) ...[
                Expanded(child: kpiCards[i]),
                if (i < kpiCards.length - 1) const SizedBox(width: 14),
              ],
            ],
          )
        : Column(
            children: [
              Row(
                children: [
                  Expanded(child: kpiCards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: kpiCards[1]),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: kpiCards[2]),
                  const SizedBox(width: 12),
                  Expanded(child: kpiCards[3]),
                ],
              ),
            ],
          );

    // 4. Stepper 4 tahap (Tahap X dari 4)
    final currentStageNum = ticket.status == ScreeningStatus.terverifikasi
        ? 4
        : (screeningDone ? 3 : 2);
    final stageItems = [
      (num: '01', title: 'Daftar', done: true),
      (num: '02', title: 'Skrining', done: screeningDone),
      (num: '03', title: 'Tiket QR', done: true),
      (
        num: '04',
        title: 'Verifikasi',
        done: ticket.status == ScreeningStatus.terverifikasi,
      ),
    ];

    final stepperCard = HoverSpotlightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            'TAHAP $currentStageNum DARI 4 · ALUR PASPOR KESEHATAN',
            trailing: const SimulationBadge(label: '4 TAHAP'),
          ),
          const SizedBox(height: 14),
          if (twoColumns)
            Row(
              children: List.generate(stageItems.length, (i) {
                final item = stageItems[i];
                final active = i < currentStageNum;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: i < stageItems.length - 1 ? 10 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 4,
                          decoration: BoxDecoration(
                            color: item.done
                                ? colors.verifiedText
                                : (active
                                    ? colors.champagne
                                    : colors.elevatedWell),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.num,
                          style: AppTypography.mono(
                            color: item.done
                                ? colors.verifiedText
                                : colors.champagne,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: colors.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            )
          else
            Column(
              children: List.generate(stageItems.length, (i) {
                final item = stageItems[i];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: i < stageItems.length - 1 ? 10 : 0,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.done
                            ? Icons.check_circle_rounded
                            : Icons.timelapse_rounded,
                        size: 18,
                        color: item.done
                            ? colors.verifiedText
                            : colors.champagne,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        item.num,
                        style: AppTypography.mono(
                          color: colors.inkMuted,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );

    // 5. Kartu Wizard Skrining Mandiri (ramah pengguna awam)
    final selfScreeningPanel = HoverSpotlightCard(
      useChampagneTint: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel(
            'SKRINING MANDIRI TB & HIV',
            trailing: SimulationBadge(label: '±2 MENIT'),
          ),
          const SizedBox(height: 8),
          Text(
            screeningDone
                ? 'Hasil Evaluasi Awal Tersimpan'
                : 'Isi Deklarasi Perjalanan & 4 Pertanyaan Awal',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (eval != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                RiskPill(risk: eval.risk),
                const SimulationBadge(label: 'SIMULASI'),
              ],
            ),
            const SizedBox(height: 10),
            Text(eval.tbSummary, style: Theme.of(context).textTheme.bodyMedium),
            if (ticket.declaration != null) ...[
              const SizedBox(height: 4),
              Text(
                'Rute: ${ticket.declaration!.routeSummary}',
                style: TextStyle(
                  fontSize: 12,
                  color: colors.inkSecondary,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              eval.hivPrivacySummary,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: colors.brandPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              eval.recommendation,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else
            Text(
              'Meliputi deklarasi rute perjalanan dan 4 pertanyaan singkat. Hasil skrining bukan diagnosis medis dan informasi sensitif dijaga kerahasiaannya.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 16),
          TactileButton(
            label: screeningDone
                ? 'Perbarui Skrining Mandiri'
                : 'Mulai Skrining TB & HIV',
            leadingIcon: Icons.assignment_outlined,
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () => _openStepScreeningSheet(user, ticket),
          ),
        ],
      ),
    );

    // 6. Riwayat Skrining Sebelumnya (2-3 entri simulasi)
    final historyCard = HoverSpotlightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel(
            'RIWAYAT SKRINING SEBELUMNYA',
            trailing: SimulationBadge(label: 'SIMULASI'),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < historyEntries.length; i++)
            LedgerRow(
              title: '${historyEntries[i].ticketCode} · ${historyEntries[i].posCode}',
              subtitle:
                  '${historyEntries[i].dateLabel}\n${historyEntries[i].tbSummaryLabel}',
              trailing: StatusPill(status: historyEntries[i].status),
              onTap: () => _openHistoryDetailSheet(historyEntries[i]),
              showDivider: i < historyEntries.length - 1,
            ),
        ],
      ),
    );

    // 7. Preview Interactive3DHealthPass (kanan)
    final passPreviewPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Interactive3DHealthPass(
          participantName: user.name,
          maskedIdentity: user.maskedNikOrPassport,
          ticketCode: ticket.ticketCode,
          pos: activePos,
          status: ticket.status,
          hivPrivacyCode: ticket.hivPrivacyCode,
          tbSummary: ticket.tbSummaryLabel,
          qrLightBoost: _qrLightBoost,
          onToggleQrLightBoost: () =>
              setState(() => _qrLightBoost = !_qrLightBoost),
          validityLabel: ticket.validityLabel,
          issuedAtLabel: formatSikekarDateTime(ticket.issuedAt),
          expiresAtLabel: formatSikekarTime(ticket.expiresAt),
          declarationRoute: ticket.declaration?.routeSummary,
          compact: true,
        ),
        const SizedBox(height: 10),
        TactileButton(
          label: 'Buka Layar Tiket QR Penuh',
          variant: TactileButtonVariant.secondary,
          leadingIcon: Icons.qr_code_2_rounded,
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() => _tabIndex = 1),
        ),
      ],
    );

    // 8. Kartu Kesiapan Berkas ber-CircularProgressRing & checklist interaktif
    final checklistPanel = HoverSpotlightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircularProgressRing(
                progress: checklistDoneCount / 4,
                size: 72,
                strokeWidth: 6.5,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('KESIAPAN BERKAS POS'),
                    const SizedBox(height: 4),
                    Text(
                      '$checklistDoneCount dari 4 siap',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Verifikasi di ${activePos.officerCounter}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.surfaceRim),
          _ChecklistLedgerItem(
            title: 'Siapkan KTP / Paspor / Buku Pelaut asli',
            subtitle: 'Pencocokan identitas di ${activePos.officerCounter}.',
            checked: _prepChecklist['doc'] ?? false,
            onChanged: (v) => setState(() => _prepChecklist['doc'] = v),
          ),
          _ChecklistLedgerItem(
            title: 'Selesaikan skrining mandiri TB & HIV',
            subtitle: screeningDone
                ? 'Sudah dievaluasi dan terhubung ke tiket QR.'
                : 'Ketuk untuk mengisi deklarasi & 4 pertanyaan.',
            checked: screeningDone,
            onChanged: (_) => _openStepScreeningSheet(user, ticket),
          ),
          _ChecklistLedgerItem(
            title: 'Konfirmasi jadwal pos (${activePos.code})',
            subtitle: activePos.operatingHours,
            checked: _prepChecklist['pos'] ?? false,
            onChanged: (v) => setState(() => _prepChecklist['pos'] = v),
          ),
          _ChecklistLedgerItem(
            title: 'Siapkan masker medis bila memiliki keluhan batuk',
            subtitle: 'Etika pernapasan selama antrean di pos.',
            checked: _prepChecklist['mask'] ?? false,
            onChanged: (v) => setState(() => _prepChecklist['mask'] = v),
            showDivider: false,
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        twoColumns ? 28 : 16,
        twoColumns ? 24 : 16,
        twoColumns ? 28 : 16,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ringkasan Perjalanan & Skrining',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Pantau status tiket QR, kelengkapan berkas, dan langkah selanjutnya sebelum menuju pos BKK Cilacap.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          StaggeredEntrance(index: 0, child: heroBanner),
          const SizedBox(height: 14),
          StaggeredEntrance(index: 1, child: currentStepBanner),
          const SizedBox(height: 16),
          StaggeredEntrance(index: 2, child: kpiGrid),
          const SizedBox(height: 18),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 62,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      stepperCard,
                      const SizedBox(height: 16),
                      selfScreeningPanel,
                      const SizedBox(height: 16),
                      historyCard,
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 38,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      passPreviewPanel,
                      const SizedBox(height: 16),
                      checklistPanel,
                    ],
                  ),
                ),
              ],
            )
          else ...[
            stepperCard,
            const SizedBox(height: 14),
            selfScreeningPanel,
            const SizedBox(height: 14),
            passPreviewPanel,
            const SizedBox(height: 14),
            checklistPanel,
            const SizedBox(height: 14),
            historyCard,
          ],
        ],
      ),
    );
  }

  Widget _buildTicketTab(
    UserModel user,
    ScreeningTicketModel ticket,
    PosBkkModel activePos, {
    required bool twoColumns,
  }) {
    final colors = context.sikekarColors;

    final passCard = Interactive3DHealthPass(
      participantName: user.name,
      maskedIdentity: user.maskedNikOrPassport,
      ticketCode: ticket.ticketCode,
      pos: activePos,
      status: ticket.status,
      hivPrivacyCode: ticket.hivPrivacyCode,
      tbSummary: ticket.tbSummaryLabel,
      qrLightBoost: _qrLightBoost,
      onToggleQrLightBoost: () =>
          setState(() => _qrLightBoost = !_qrLightBoost),
      validityLabel: ticket.validityLabel,
      issuedAtLabel: formatSikekarDateTime(ticket.issuedAt),
      expiresAtLabel: formatSikekarDateTime(ticket.expiresAt),
      declarationRoute: ticket.declaration?.routeSummary,
    );

    final controlPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HoverSpotlightCard(
          useChampagneTint: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: SectionLabel(
                      'KONTROL TIKET & MODE TERANG QR',
                      trailing: SimulationBadge(label: 'BERLAKU 24 JAM'),
                    ),
                  ),
                  GlossaryHelpButton(
                    onPressed: () => showStatusGlossarySheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mode Terang QR (Kontras Tinggi)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Mengunci kartu ke latar putih terang agar pemindai loket lebih mudah membaca QR.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch.adaptive(
                    value: _qrLightBoost,
                    activeTrackColor: colors.brandPrimary,
                    onChanged: (v) {
                      triggerLightHaptic();
                      setState(() => _qrLightBoost = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  TactileButton(
                    label: 'Salin Kode',
                    variant: TactileButtonVariant.secondary,
                    leadingIcon: Icons.copy_rounded,
                    fullWidth: false,
                    onPressed: () => _copyTicketCode(ticket.ticketCode),
                  ),
                  TactileButton(
                    label: 'Simpan Ringkasan',
                    variant: TactileButtonVariant.primary,
                    leadingIcon: Icons.print_outlined,
                    fullWidth: false,
                    onPressed: () =>
                        _openPrintSummaryModal(user, ticket, activePos),
                  ),
                  TactileButton(
                    label: 'Ubah Pos Tujuan',
                    variant: TactileButtonVariant.ghost,
                    leadingIcon: Icons.swap_horiz_rounded,
                    fullWidth: false,
                    onPressed: () => setState(() => _tabIndex = 2),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const SectionLabel('UBAH POS CEPAT'),
              const SizedBox(height: 8),
              SlidingSegmentedControl<String>(
                items: const [
                  (value: 'POS-01', label: 'POS-01 · Tanjung Intan'),
                  (value: 'POS-02', label: 'POS-02 · Tunggul Wulung'),
                ],
                selectedValue: activePos.code,
                onChanged: (code) => _selectParticipantPos(user, code),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HoverSpotlightCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 6, bottom: 4),
                child: SectionLabel('PERSIAPAN & KEDATANGAN DI POS'),
              ),
              LedgerRow(
                title: 'Dokumen Wajib Dibawa',
                subtitle:
                    'KTP asli, Paspor aktif, atau Buku Pelaut untuk pencocokan di ${activePos.officerCounter}.',
                leading: Icon(
                  Icons.badge_outlined,
                  color: colors.brandPrimary,
                  size: 20,
                ),
              ),
              LedgerRow(
                title: 'Jam Operasional & Estimasi Durasi',
                subtitle:
                    '${activePos.operatingHours}\nEstimasi verifikasi loket: ${activePos.verificationDurationLabel}.',
                leading: Icon(
                  Icons.schedule_outlined,
                  color: colors.brandPrimary,
                  size: 20,
                ),
              ),
              LedgerRow(
                title: 'Tip Sinyal Lemah di Dermaga / Terminal',
                subtitle:
                    'Gunakan "Simpan Ringkasan" atau ambil screenshot Tiket QR ini sebelum memasuki area pelabuhan/bandara.',
                leading: Icon(
                  Icons.wifi_off_rounded,
                  color: colors.champagne,
                  size: 20,
                ),
                showDivider: false,
              ),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        twoColumns ? 28 : 16,
        twoColumns ? 24 : 16,
        twoColumns ? 28 : 16,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tiket QR Paspor Kesehatan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Tunjukkan kode QR ini kepada petugas di loket pos tujuan atau ketuk "Balik Kartu" untuk detail deklarasi.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          const SectionLabel(
            'PASPOR KEKARANTINAAN BKK',
            trailing: SimulationBadge(label: 'QR SIMULASI'),
          ),
          const SizedBox(height: 12),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: passCard),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: controlPanel),
              ],
            )
          else ...[
            passCard,
            const SizedBox(height: 16),
            controlPanel,
          ],
        ],
      ),
    );
  }

  Widget _buildPosTab(
    UserModel user,
    PosBkkModel activePos,
    ScreeningService screening, {
    required bool twoColumns,
  }) {
    final colors = context.sikekarColors;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        twoColumns ? 28 : 16,
        twoColumns ? 24 : 16,
        twoColumns ? 28 : 16,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pos Layanan BKK Cilacap',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Pilih pelabuhan atau bandara tujuan untuk menyinkronkan kode tiket QR dan panduan kedatangan Anda.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          const SectionLabel(
            'PETA KORIDOR & POS TUJUAN TIKET',
            trailing: SimulationBadge(label: 'SIMULASI'),
          ),
          const SizedBox(height: 12),
          CilacapVectorMap(
            selectedPosCode: activePos.code,
            height: twoColumns ? 276 : 224,
            onSelectPos: (pos) => _selectParticipantPos(user, pos.code),
          ),
          const SizedBox(height: 14),
          SlidingSegmentedControl<String>(
            items: const [
              (value: 'POS-01', label: 'POS-01 · Tanjung Intan'),
              (value: 'POS-02', label: 'POS-02 · Tunggul Wulung'),
            ],
            selectedValue: activePos.code,
            onChanged: (code) => _selectParticipantPos(user, code),
          ),
          const SizedBox(height: 18),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < PosBkkCatalog.all.length; i++) ...[
                  Expanded(
                    child: _PosDetailCard(
                      pos: PosBkkCatalog.all[i],
                      isActive: PosBkkCatalog.all[i].code == activePos.code,
                      liveEstimate: screening.estimateQueueForPos(
                        PosBkkCatalog.all[i].code,
                      ),
                      onSelect: () => _selectParticipantPos(
                        user,
                        PosBkkCatalog.all[i].code,
                      ),
                    ),
                  ),
                  if (i < PosBkkCatalog.all.length - 1)
                    const SizedBox(width: 16),
                ],
              ],
            )
          else
            Column(
              children: [
                for (var i = 0; i < PosBkkCatalog.all.length; i++) ...[
                  _PosDetailCard(
                    pos: PosBkkCatalog.all[i],
                    isActive: PosBkkCatalog.all[i].code == activePos.code,
                    liveEstimate: screening.estimateQueueForPos(
                      PosBkkCatalog.all[i].code,
                    ),
                    onSelect: () => _selectParticipantPos(
                      user,
                      PosBkkCatalog.all[i].code,
                    ),
                  ),
                  if (i < PosBkkCatalog.all.length - 1)
                    const SizedBox(height: 14),
                ],
              ],
            ),
          const SizedBox(height: 12),
          Text(
            'Jam operasional, estimasi antrean, dan nomor kontak pos berlabel Simulasi untuk keperluan demonstrasi.',
            style: TextStyle(fontSize: 12, color: colors.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideTab(
    UserModel user,
    String maskedToken, {
    required bool twoColumns,
  }) {
    final colors = context.sikekarColors;

    final faqPanel = HoverSpotlightCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, bottom: 4),
            child: SectionLabel('PERTANYAAN UMUM PESERTA'),
          ),
          const EditorialAccordion(
            initiallyExpanded: true,
            title: 'Bagaimana alur skrining dari awal hingga tiba di pos?',
            body:
                'Lengkapi deklarasi perjalanan dan 4 pertanyaan skrining singkat (±2 menit), lalu tunjukkan Tiket QR Anda di POS-01 Tanjung Intan atau POS-02 Tunggul Wulung untuk verifikasi petugas.',
          ),
          const EditorialAccordion(
            title: 'Apakah hasil "Tindak Lanjut" berarti penolakan berangkat?',
            body:
                'Tidak. Tindak Lanjut bukan diagnosis medis maupun penolakan perjalanan otomatis. Petugas hanya memberikan konsultasi tertutup atau pemeriksaan suhu/gejala ringan demi kenyamanan bersama.',
          ),
          const EditorialAccordion(
            title: 'Bagaimana privasi jawaban konseling HIV dijaga?',
            body:
                'Jawaban pertanyaan ke-4 bersifat opsional dan dikunci terpisah. Petugas loket antrean umum tidak melihat rincian sensitif tersebut; hanya konselor VCT berwenang yang dapat menindaklanjuti di ruang privat.',
          ),
          const EditorialAccordion(
            title: 'Mengapa perlu menyimpan tangkapan layar (screenshot) Tiket QR?',
            body:
                'Area dermaga atau terminal terkadang memiliki sinyal seluler lemah. Menyimpan ringkasan atau screenshot memastikan kode QR tetap dapat dipindai dengan cepat.',
            showDivider: false,
          ),
        ],
      ),
    );

    final helpAndTechColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HoverSpotlightCard(
          useChampagneTint: true,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel(
                'BANTUAN & LAYANAN POS',
                trailing: SimulationBadge(label: 'SIMULASI'),
              ),
              const SizedBox(height: 6),
              LedgerRow(
                title: 'Meja Bantuan Pelabuhan Tanjung Intan',
                subtitle: PosBkkCatalog.all[0].simContactPhone,
                leading: Icon(
                  Icons.directions_boat_outlined,
                  color: colors.brandPrimary,
                  size: 20,
                ),
              ),
              LedgerRow(
                title: 'Meja Bantuan Bandara Tunggul Wulung',
                subtitle: PosBkkCatalog.all[1].simContactPhone,
                leading: Icon(
                  Icons.flight_takeoff_rounded,
                  color: colors.brandPrimary,
                  size: 20,
                ),
              ),
              LedgerRow(
                title: 'Keterangan Status & Istilah',
                subtitle:
                    'Ketuk untuk membaca arti Menunggu, Terverifikasi, & Tindak Lanjut.',
                leading: Icon(
                  Icons.help_outline_rounded,
                  color: colors.champagne,
                  size: 20,
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: colors.inkSecondary,
                ),
                onTap: () => showStatusGlossarySheet(context),
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HoverSpotlightCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 6, bottom: 4),
                child: SectionLabel('SESI & INFO PENGUJIAN'),
              ),
              LedgerRow(
                title: 'Akun Aktif',
                subtitle: '${user.name} · ${user.role.label}',
              ),
              EditorialAccordion(
                title: 'Info Demo & Teknis (Untuk Pengujian)',
                body:
                    '• Mode Simulasi: Seluruh antrean, QR, jadwal, dan kontak bertanda Simulasi berjalan lokal sebelum integrasi backend.\n'
                    '• Konfigurasi API (.env): ${AuthService.apiBaseUrl}\n'
                    '• Token Sesi Tersamarkan: $maskedToken (disimpan via TokenStorage + fallback in-memory).\n'
                    '• Pemetaan Materi: Pertemuan 3 (autentikasi multi-peran & GoRouter guard) dan Pertemuan 4 (skrining mandiri TB & HIV serta verifikasi QR).',
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: TactileButton(
            label: 'Keluar dari Akun Peserta',
            variant: TactileButtonVariant.ghost,
            leadingIcon: Icons.logout_rounded,
            isDestructive: true,
            fullWidth: !twoColumns,
            onPressed: _confirmLogout,
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        twoColumns ? 28 : 16,
        twoColumns ? 24 : 16,
        twoColumns ? 28 : 16,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Panduan & Bantuan Layanan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Informasi prosedur pemeriksaan, perlindungan privasi peserta, dan kontak bantuan pos BKK Cilacap.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: faqPanel),
                const SizedBox(width: 18),
                Expanded(flex: 5, child: helpAndTechColumn),
              ],
            )
          else ...[
            faqPanel,
            const SizedBox(height: 16),
            helpAndTechColumn,
          ],
        ],
      ),
    );
  }
}

class _ShellSidebarItem extends StatelessWidget {
  const _ShellSidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        triggerSelectionHaptic();
        onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? colors.brandPrimary.withValues(alpha: isDark ? 0.14 : 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 3,
              height: selected ? 18 : 0,
              decoration: BoxDecoration(
                color: selected ? colors.champagne : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(width: selected ? 10 : 13),
            Icon(
              icon,
              size: 19,
              color: selected ? colors.brandPrimary : colors.inkSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? colors.inkPrimary : colors.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantKpiCard extends StatelessWidget {
  const _ParticipantKpiCard({
    required this.label,
    required this.value,
    this.prefix = '',
    required this.suffix,
    required this.caption,
    required this.accent,
  });

  final String label;
  final int value;
  final String prefix;
  final String suffix;
  final String caption;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return HoverSpotlightCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(label),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (prefix.isNotEmpty)
                Text(
                  prefix,
                  style: AppTypography.tabularKpi(
                    color: accent,
                    fontSize: 22,
                  ),
                ),
              Flexible(
                child: AnimatedNumberCounter(
                  value: value,
                  suffix: suffix,
                  style: AppTypography.tabularKpi(
                    color: accent,
                    fontSize: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: colors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _PosDetailCard extends StatelessWidget {
  const _PosDetailCard({
    required this.pos,
    required this.isActive,
    required this.liveEstimate,
    required this.onSelect,
  });

  final PosBkkModel pos;
  final bool isActive;
  final String liveEstimate;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;

    return HoverSpotlightCard(
      useChampagneTint: isActive,
      onTap: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  pos.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              PassportStamp(
                label: isActive ? 'POS AKTIF' : pos.code,
                isVerified: isActive,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${pos.location} · ${pos.mode.label}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.surfaceRim),
          LedgerRow(
            title: 'Jam Operasional (Simulasi)',
            subtitle: pos.operatingHours,
          ),
          LedgerRow(
            title: 'Estimasi Antrean & Kontak Bantuan',
            subtitle: '$liveEstimate (${pos.estimatedQueueLabel})\n${pos.simContactPhone}',
          ),
          LedgerRow(
            title: 'Siapa yang Dilayani',
            subtitle: pos.servedAudience,
          ),
          LedgerRow(
            title: 'Alur 3 Langkah di Loket',
            subtitle:
                '1. ${pos.counterFlowSteps[0]}\n2. ${pos.counterFlowSteps[1]}\n3. ${pos.counterFlowSteps[2]}',
            showDivider: false,
          ),
          const SizedBox(height: 12),
          TactileButton(
            label: isActive ? 'Pos Tujuan Aktif' : 'Pilih sebagai Pos Tujuan',
            variant: isActive
                ? TactileButtonVariant.primary
                : TactileButtonVariant.secondary,
            leadingIcon: isActive
                ? Icons.check_circle_outline_rounded
                : Icons.place_outlined,
            onPressed: onSelect,
          ),
        ],
      ),
    );
  }
}

class _ChecklistLedgerItem extends StatelessWidget {
  const _ChecklistLedgerItem({
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.onChanged,
    this.showDivider = true,
  });

  final String title;
  final String subtitle;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return Column(
      children: [
        InkWell(
          onTap: () {
            triggerLightHaptic();
            onChanged(!checked);
          },
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    checked
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 22,
                    color: checked ? colors.verifiedText : colors.inkSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: colors.inkPrimary,
                            decoration:
                                checked ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, thickness: 1, color: colors.surfaceRim),
      ],
    );
  }
}
