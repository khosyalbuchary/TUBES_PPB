import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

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

enum _QueueFilter {
  semua,
  menunggu,
  terverifikasi,
  tindakLanjut;

  String get label => switch (this) {
        _QueueFilter.semua => 'Semua',
        _QueueFilter.menunggu => 'Menunggu',
        _QueueFilter.terverifikasi => 'Terverifikasi',
        _QueueFilter.tindakLanjut => 'Lanjut',
      };

  ScreeningStatus? get toStatus => switch (this) {
        _QueueFilter.semua => null,
        _QueueFilter.menunggu => ScreeningStatus.menunggu,
        _QueueFilter.terverifikasi => ScreeningStatus.terverifikasi,
        _QueueFilter.tindakLanjut => ScreeningStatus.tindakLanjut,
      };
}

class PetugasHomeScreen extends StatefulWidget {
  const PetugasHomeScreen({super.key});

  @override
  State<PetugasHomeScreen> createState() => _PetugasHomeScreenState();
}

class _PetugasHomeScreenState extends State<PetugasHomeScreen> {
  int _tabIndex = 0;

  final _scanCodeController = TextEditingController();
  final _scanNoteController = TextEditingController();
  ScreeningStatus _scanTargetStatus = ScreeningStatus.terverifikasi;
  bool _isCameraActive = true;
  String? _lastScannedCode;

  final _searchController = TextEditingController();
  _QueueFilter _queueFilter = _QueueFilter.semua;
  String? _queuePosFilter;
  String? _chartPosFilter;

  String? _selectedQueueTicketCode;
  final _inspectorNoteController = TextEditingController();
  String? _hoveredTicketCode;

  static const _navItems = [
    (
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
      label: 'Ringkasan',
    ),
    (
      icon: Icons.qr_code_scanner_outlined,
      selectedIcon: Icons.qr_code_scanner_rounded,
      label: 'Pindai QR',
    ),
    (
      icon: Icons.list_alt_outlined,
      selectedIcon: Icons.list_alt_rounded,
      label: 'Antrean',
    ),
    (
      icon: Icons.shield_outlined,
      selectedIcon: Icons.shield_rounded,
      label: 'Pos & Panduan',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _scanCodeController.addListener(() => setState(() {}));
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _scanCodeController.dispose();
    _scanNoteController.dispose();
    _searchController.dispose();
    _inspectorNoteController.dispose();
    super.dispose();
  }

  void _syncInspectorTicket(ScreeningTicketModel ticket) {
    setState(() {
      _selectedQueueTicketCode = ticket.ticketCode;
      _inspectorNoteController.text = ticket.officerNote;
    });
  }

  void _resetQueueFilters() {
    triggerLightHaptic();
    _searchController.clear();
    setState(() {
      _queueFilter = _QueueFilter.semua;
      _queuePosFilter = null;
    });
  }

  Future<void> _confirmAndApplyVerification({
    required ScreeningTicketModel ticket,
    required ScreeningStatus status,
    required String note,
    required String officerName,
  }) async {
    if (status == ScreeningStatus.tindakLanjut) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final colors = context.sikekarColors;
          return AlertDialog(
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              'Konfirmasi Status Tindak Lanjut',
              style: AppTypography.displaySerif(
                color: colors.inkPrimary,
                fontSize: 20,
              ),
            ),
            content: Text(
              'Peserta ${ticket.participantName} (${ticket.ticketCode}) akan diarahkan ke konsultasi tertutup di pos. Status ini bukan penolakan otomatis.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.alertText,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Ya, Tindak Lanjut'),
              ),
            ],
          );
        },
      );
      if (confirmed != true) return;
    }

    await _applyVerification(
      ticket: ticket,
      status: status,
      note: note,
      officerName: officerName,
    );
  }

  Future<void> _applyVerification({
    required ScreeningTicketModel ticket,
    required ScreeningStatus status,
    required String note,
    String? officerName,
  }) async {
    final screening = context.read<ScreeningService>();
    final previous = await screening.verifyTicket(
      ticketCode: ticket.ticketCode,
      newStatus: status,
      officerNote: note,
      officerName: officerName,
    );
    if (!mounted || previous == null) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text(
          '${ticket.ticketCode} diperbarui ke ${status.label} (Simulasi).',
        ),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => screening.restoreTicket(previous),
        ),
      ),
    );
  }

  void _showChartAxisHelpSheet() {
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Penjelasan Grafik Trafik Per Jam',
      subtitle: 'Cara membaca grafik kedatangan peserta di pos BKK',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LedgerRow(
              title: 'Sumbu Mendatar (X) · Jam Layanan (WIB)',
              subtitle:
                  'Menunjukkan rentang jam operasional pos (pukul 07.00 hingga 15.00 WIB · Simulasi).',
            ),
            const LedgerRow(
              title: 'Sumbu Tegak (Y) · Jumlah Peserta',
              subtitle:
                  'Menunjukkan perkiraan jumlah peserta yang melakukan check-in QR pada jam tersebut.',
            ),
            const LedgerRow(
              title: 'Filter Pos (Semua / POS-01 / POS-02)',
              subtitle:
                  'Gunakan switcher di atas grafik untuk memisahkan trafik Pelabuhan Tanjung Intan dan Bandara Tunggul Wulung.',
              showDivider: false,
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Tutup',
              variant: TactileButtonVariant.secondary,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  void _openNotificationsSheet(
    ScreeningService screening,
    PosBkkModel activeDutyPos,
  ) {
    final colors = context.sikekarColors;
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Notifikasi Operasional Pos',
      subtitle: 'Ringkasan antrean & kewaspadaan pos (Simulasi)',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LedgerRow(
              title: '${screening.waitingCount} Tiket Menunggu Verifikasi',
              subtitle:
                  'Pos jaga aktif: ${activeDutyPos.name} (${activeDutyPos.officerCounter}).',
              leading: Icon(
                Icons.pending_actions_rounded,
                color: colors.waitingText,
                size: 20,
              ),
            ),
            LedgerRow(
              title: '${screening.followUpCount} Peserta Tindak Lanjut',
              subtitle:
                  'Arahkan peserta bertanda Tindak Lanjut ke ruang konsultasi tertutup.',
              leading: Icon(
                Icons.medical_services_outlined,
                color: colors.alertText,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Pemisahan Privasi Data HIV',
              subtitle:
                  'Kode konseling VCT tetap terkunci pada sistem antrean loket umum.',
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

  void _openTicketDetailSheet(
    ScreeningTicketModel ticket,
    String officerName,
  ) {
    var selectedStatus = ticket.status;
    final noteController = TextEditingController(text: ticket.officerNote);
    final pos = PosBkkCatalog.byCode(ticket.posCode);
    var saving = false;

    showEditorialBottomSheet<void>(
      context: context,
      title: '${ticket.participantName} · ${ticket.ticketCode}',
      subtitle: '${pos.name} · ID ${ticket.nikOrPassportMasked}',
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusPill(status: ticket.status),
                    SimulationBadge(label: ticket.validityLabel),
                  ],
                ),
                const SizedBox(height: 12),
                if (ticket.declaration != null)
                  LedgerRow(
                    title: 'Deklarasi Perjalanan',
                    subtitle: ticket.declaration!.routeSummary,
                  ),
                LedgerRow(
                  title: 'Ringkasan Skrining TB',
                  subtitle: ticket.tbSummaryLabel,
                ),
                LedgerRow(
                  title: 'Akses Terbatas Petugas · Privasi HIV',
                  subtitle:
                      'Kode ${ticket.hivPrivacyCode} terkunci — hanya konselor resmi VCT yang membuka di ruang privat.',
                ),
                LedgerRow(
                  title: 'Log Riwayat Waktu (Simulasi)',
                  subtitle:
                      'Isi: ${ticket.filledAt != null ? formatSikekarDateTime(ticket.filledAt!) : "Belum diisi"}\n'
                      'Verifikasi: ${ticket.verifiedAt != null ? "${formatSikekarDateTime(ticket.verifiedAt!)} (${ticket.verifiedBy ?? officerName})" : "Belum diverifikasi"}',
                  showDivider: false,
                ),
                const SizedBox(height: 12),
                const SectionLabel('UBAH STATUS VERIFIKASI'),
                const SizedBox(height: 8),
                _StatusActionSelector(
                  selected: selectedStatus,
                  onChanged: (s) => setSheetState(() => selectedStatus = s),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Petugas BKK',
                    hintText: 'Tambahkan catatan pemeriksaan pos...',
                  ),
                ),
                const SizedBox(height: 14),
                TactileButton(
                  label: 'Simpan Status Peserta',
                  isLoading: saving,
                  onPressed: () async {
                    setSheetState(() => saving = true);
                    final note = noteController.text;
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    await _confirmAndApplyVerification(
                      ticket: ticket,
                      status: selectedStatus,
                      note: note,
                      officerName: officerName,
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(noteController.dispose);
  }

  void _confirmLogout() {
    final auth = context.read<AuthProvider>();
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Akhiri Tugas Sesi Petugas?',
      subtitle: 'Sesi otorisasi Petugas BKK akan ditutup.',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pastikan seluruh perubahan verifikasi antrean telah tersimpan.',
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

    final activeDutyPos = PosBkkCatalog.byCode(screening.officerActivePosCode);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 1080) {
          return _buildDesktopShell(
            user: user,
            screening: screening,
            activeDutyPos: activeDutyPos,
            theme: theme,
            maskedToken: auth.maskedToken,
          );
        }
        if (width >= 768) {
          return _buildTabletShell(
            user: user,
            screening: screening,
            activeDutyPos: activeDutyPos,
            theme: theme,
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
                  'SiKekar · Petugas BKK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Pos Jaga: ${activeDutyPos.shortName}',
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
                  _openNotificationsSheet(screening, activeDutyPos);
                },
                tooltip: 'Notifikasi Operasional',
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
                screening: screening,
                activeDutyPos: activeDutyPos,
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
    required ScreeningService screening,
    required PosBkkModel activeDutyPos,
    required ThemeProvider theme,
    required String maskedToken,
  }) {
    final colors = context.sikekarColors;
    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildStickyTopBar(
              screening: screening,
              activeDutyPos: activeDutyPos,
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
                        screening: screening,
                        activeDutyPos: activeDutyPos,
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
    required ScreeningService screening,
    required PosBkkModel activeDutyPos,
    required ThemeProvider theme,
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
                      'Konsol Verifikasi Petugas BKK',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: SectionLabel('KONSOL PETUGAS'),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _navItems.length; i++) ...[
                    _OfficerSidebarItem(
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
                                'Pos Jaga · ${activeDutyPos.code}',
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
            Expanded(
              child: ObsidianAmbientBackground(
                child: Column(
                  children: [
                    _buildStickyTopBar(
                      screening: screening,
                      activeDutyPos: activeDutyPos,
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
                            screening: screening,
                            activeDutyPos: activeDutyPos,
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
    required ScreeningService screening,
    required PosBkkModel activeDutyPos,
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
                      'SiKekar  /  Petugas BKK  /',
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
                value: activeDutyPos.code,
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
                    screening.setOfficerActivePos(code);
                  }
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              triggerLightHaptic();
              _openNotificationsSheet(screening, activeDutyPos);
            },
            tooltip: 'Notifikasi Operasional',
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
    required ScreeningService screening,
    required PosBkkModel activeDutyPos,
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
              screening,
              activeDutyPos,
              layoutWidth: layoutWidth,
            ),
          1 => _buildScannerTab(
              user,
              screening,
              twoColumns: twoColumns,
            ),
          2 => _buildQueueTab(
              user,
              screening,
              layoutWidth: layoutWidth,
            ),
          _ => _buildPosAndGuideTab(
              user,
              screening,
              activeDutyPos,
              maskedToken,
              twoColumns: twoColumns,
            ),
        },
      ),
    );
  }

  Widget _buildSummaryTab(
    UserModel user,
    ScreeningService screening,
    PosBkkModel activePos, {
    required double layoutWidth,
  }) {
    final colors = context.sikekarColors;
    final latestTickets = screening.allTickets.take(5).toList(growable: false);
    final isWideDesktop = layoutWidth >= 1080;
    final twoColumns = layoutWidth >= 768;

    final kpiCards = [
      _OfficerKpiCard(
        label: 'TOTAL ANTREAN',
        value: screening.totalCount,
        caption: 'Lintas POS-01 & POS-02',
        accent: colors.inkPrimary,
        onHelp: () => showStatusGlossarySheet(context),
      ),
      _OfficerKpiCard(
        label: 'MENUNGGU',
        value: screening.waitingCount,
        caption: 'Siap dipindai di loket',
        accent: colors.waitingText,
      ),
      _OfficerKpiCard(
        label: 'TERVERIFIKASI',
        value: screening.verifiedCount,
        caption: 'Sudah dicek di pos',
        accent: colors.verifiedText,
      ),
      _OfficerKpiCard(
        label: 'TINDAK LANJUT',
        value: screening.followUpCount,
        caption: 'Konsultasi tertutup pos',
        accent: colors.alertText,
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

    final hourlyChartCard = HoverSpotlightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionLabel('TRAFIK KUNJUNGAN PER JAM'),
              ),
              const SimulationBadge(label: 'SIMULASI'),
              const SizedBox(width: 4),
              GlossaryHelpButton(
                tooltip: 'Arti sumbu grafik',
                onPressed: _showChartAxisHelpSheet,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SlidingSegmentedControl<String?>(
            items: const [
              (value: null, label: 'Semua Pos'),
              (value: 'POS-01', label: 'POS-01'),
              (value: 'POS-02', label: 'POS-02'),
            ],
            selectedValue: _chartPosFilter,
            onChanged: (v) => setState(() => _chartPosFilter = v),
          ),
          const SizedBox(height: 14),
          InteractiveHourlyBarChart(
            stats: ScreeningService.hourlyStats,
            posFilter: _chartPosFilter,
          ),
        ],
      ),
    );

    final donutChartCard = HoverSpotlightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionLabel('KOMPOSISI STATUS VERIFIKASI'),
              ),
              const SimulationBadge(label: 'SIMULASI'),
              const SizedBox(width: 4),
              GlossaryHelpButton(
                onPressed: () => showStatusGlossarySheet(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          VerificationDonutChart(
            verified: screening.verifiedCount,
            waiting: screening.waitingCount,
            followUp: screening.followUpCount,
          ),
          const SizedBox(height: 18),
          TactileButton(
            label: 'Buka Pemindai QR',
            leadingIcon: Icons.qr_code_scanner_rounded,
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () => setState(() => _tabIndex = 1),
          ),
        ],
      ),
    );

    final recentTableCard = HoverSpotlightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (twoColumns)
            Row(
              children: [
                const Expanded(
                  child: SectionLabel(
                    'ANTREAN TERBARU LINTAS POS',
                    trailing: SimulationBadge(label: 'SIMULASI'),
                  ),
                ),
                const SizedBox(width: 12),
                TactileButton(
                  label: 'Lihat Semua Antrean',
                  variant: TactileButtonVariant.ghost,
                  trailingIcon: Icons.arrow_forward_rounded,
                  fullWidth: false,
                  compact: true,
                  onPressed: () => setState(() => _tabIndex = 2),
                ),
              ],
            )
          else ...[
            const SectionLabel(
              'ANTREAN TERBARU LINTAS POS',
              trailing: SimulationBadge(label: 'SIMULASI'),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TactileButton(
                label: 'Lihat Semua Antrean',
                variant: TactileButtonVariant.ghost,
                trailingIcon: Icons.arrow_forward_rounded,
                fullWidth: false,
                compact: true,
                onPressed: () => setState(() => _tabIndex = 2),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (twoColumns) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      'PESERTA',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'KODE & POS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      'INDIKATOR TERBATAS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'STATUS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 86),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.surfaceRim),
            for (var i = 0; i < latestTickets.length; i++) ...[
              _RecentQueueTableRow(
                ticket: latestTickets[i],
                onInspect: () {
                  if (isWideDesktop) {
                    _syncInspectorTicket(latestTickets[i]);
                    setState(() => _tabIndex = 2);
                  } else {
                    _openTicketDetailSheet(latestTickets[i], user.name);
                  }
                },
              ),
              if (i < latestTickets.length - 1)
                Divider(height: 1, thickness: 1, color: colors.surfaceRim),
            ],
          ] else
            for (var i = 0; i < latestTickets.length; i++)
              LedgerRow(
                leading: BotanicalAvatar(
                  name: latestTickets[i].participantName,
                  size: 36,
                ),
                title: latestTickets[i].participantName,
                subtitle:
                    '${latestTickets[i].ticketCode} · ${latestTickets[i].posCode}',
                trailing: StatusPill(status: latestTickets[i].status),
                onTap: () => _openTicketDetailSheet(latestTickets[i], user.name),
                showDivider: i < latestTickets.length - 1,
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
          StaggeredEntrance(
            index: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: AppTypography.displaySerif(
                    color: colors.inkPrimary,
                    fontSize: twoColumns ? 28 : 23,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ringkasan trafik kunjungan, komposisi status verifikasi, dan antrean terbaru di ${activePos.name}.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StaggeredEntrance(index: 1, child: kpiGrid),
          const SizedBox(height: 18),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 62, child: hourlyChartCard),
                const SizedBox(width: 18),
                Expanded(flex: 38, child: donutChartCard),
              ],
            )
          else ...[
            hourlyChartCard,
            const SizedBox(height: 14),
            donutChartCard,
          ],
          const SizedBox(height: 18),
          recentTableCard,
        ],
      ),
    );
  }

  Widget _buildScannerTab(
    UserModel user,
    ScreeningService screening, {
    required bool twoColumns,
  }) {
    final colors = context.sikekarColors;
    final rawCode = _scanCodeController.text.trim().toUpperCase();
    final matchedTicket =
        rawCode.isEmpty ? null : screening.findByCode(rawCode);

    void applySampleCode(String code) {
      triggerLightHaptic();
      _scanCodeController.text = code;
      final found = screening.findByCode(code);
      if (found != null) {
        setState(() {
          _scanTargetStatus = found.status;
          _scanNoteController.text = found.officerNote;
        });
      }
    }

    final scannerLeft = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 280,
            color: Colors.black,
            child: _isCameraActive
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        onDetect: (capture) {
                          final barcodes = capture.barcodes;
                          if (barcodes.isEmpty) return;
                          final value = barcodes.first.rawValue?.trim().toUpperCase();
                          if (value == null || value.isEmpty) return;
                          if (value == _lastScannedCode) return;

                          _lastScannedCode = value;
                          applySampleCode(value);
                        },
                      ),
                      // Bingkai bidik sederhana di tengah
                      Center(
                        child: Container(
                          width: 190,
                          height: 190,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: matchedTicket != null
                                  ? Colors.greenAccent
                                  : Colors.white.withValues(alpha: 0.85),
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Text(
                      'Kamera dijeda',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TactileButton(
                label: _isCameraActive ? 'Jeda Kamera' : 'Aktifkan Kamera',
                leadingIcon: _isCameraActive
                    ? Icons.pause_circle_outline_rounded
                    : Icons.qr_code_scanner_rounded,
                onPressed: () {
                  setState(() {
                    _isCameraActive = !_isCameraActive;
                    if (_isCameraActive) _lastScannedCode = null;
                  });
                },
              ),
            ),
            if (rawCode.isNotEmpty) ...[
              const SizedBox(width: 10),
              TactileButton(
                label: 'Reset',
                variant: TactileButtonVariant.secondary,
                fullWidth: false,
                onPressed: () {
                  _lastScannedCode = null;
                  _scanCodeController.clear();
                  _scanNoteController.clear();
                  setState(() {});
                },
              ),
            ],
          ],
        ),
      ],
    );

    final rightControlsAndResult = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HoverSpotlightCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel(
                'INPUT MANUAL & CONTOH KODE VALID',
                trailing: SimulationBadge(label: 'SIMULASI'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _scanCodeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Input Manual Kode Tiket QR',
                  hintText: 'Contoh: BKK-P01-4821',
                  prefixIcon: Icon(Icons.confirmation_number_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: screening.sampleTicketCodes.map((code) {
                  final selected = rawCode == code;
                  return Material(
                    color: selected
                        ? colors.champagneTint
                        : colors.elevatedWell,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => applySampleCode(code),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text(
                          code,
                          style: AppTypography.mono(
                            color: selected
                                ? colors.champagne
                                : colors.inkPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (rawCode.isNotEmpty && matchedTicket == null)
          HoverSpotlightCard(
            backgroundColor: colors.alertBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kode "$rawCode" tidak ditemukan di daftar tiket simulasi.',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: colors.alertText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Gunakan format resmi pos seperti BKK-P01-4821 (Tanjung Intan) atau BKK-P02-2154 (Tunggul Wulung).',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: colors.alertText,
                  ),
                ),
                const SizedBox(height: 12),
                TactileButton(
                  label: 'Pakai kode contoh (BKK-P01-4821)',
                  variant: TactileButtonVariant.secondary,
                  leadingIcon: Icons.qr_code_2_rounded,
                  fullWidth: false,
                  compact: true,
                  onPressed: () => applySampleCode('BKK-P01-4821'),
                ),
              ],
            ),
          )
        else if (matchedTicket != null)
          HoverSpotlightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    BotanicalAvatar(
                      name: matchedTicket.participantName,
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            matchedTicket.participantName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${matchedTicket.ticketCode} · ${PosBkkCatalog.byCode(matchedTicket.posCode).shortName}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    StatusPill(status: matchedTicket.status),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, thickness: 1, color: colors.surfaceRim),
                if (matchedTicket.declaration != null)
                  LedgerRow(
                    title: 'Deklarasi Perjalanan',
                    subtitle: matchedTicket.declaration!.routeSummary,
                  ),
                LedgerRow(
                  title: 'Evaluasi TB',
                  subtitle: matchedTicket.tbSummaryLabel,
                ),
                LedgerRow(
                  title: 'Akses Terbatas Petugas · Privasi HIV',
                  subtitle:
                      '${matchedTicket.hivPrivacyCode} (terpisah & terkunci)',
                  showDivider: false,
                ),
                const SizedBox(height: 10),
                const SectionLabel('UBAH STATUS TIKET'),
                const SizedBox(height: 8),
                _StatusActionSelector(
                  selected: _scanTargetStatus,
                  onChanged: (s) => setState(() => _scanTargetStatus = s),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _scanNoteController,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Petugas',
                    hintText: 'Tambahkan catatan pemeriksaan pos...',
                  ),
                ),
                const SizedBox(height: 14),
                TactileButton(
                  label: 'Simpan Verifikasi Tiket',
                  trailingIcon: Icons.check_rounded,
                  onPressed: () => _confirmAndApplyVerification(
                    ticket: matchedTicket,
                    status: _scanTargetStatus,
                    note: _scanNoteController.text,
                    officerName: user.name,
                  ),
                ),
              ],
            ),
          )
        else
          HoverSpotlightCard(
            useChampagneTint: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('MENUNGGU PEMINDAIAN'),
                const SizedBox(height: 8),
                Text(
                  'Tekan "Simulasi Scan Acak" atau ketuk chip kode tiket valid untuk memeriksa status TB & melakukan verifikasi.',
                  style: Theme.of(context).textTheme.bodySmall,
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
            'Pindai & Verifikasi Tiket QR',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Validasi kode tiket QR peserta secara cepat atau ketik kode tiket manual di loket pos.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: scannerLeft),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: rightControlsAndResult),
              ],
            )
          else ...[
            scannerLeft,
            const SizedBox(height: 16),
            rightControlsAndResult,
          ],
        ],
      ),
    );
  }

  Widget _buildQueueTab(
    UserModel user,
    ScreeningService screening, {
    required double layoutWidth,
  }) {
    final colors = context.sikekarColors;
    final isDesktopMasterDetail = layoutWidth >= 1080;
    final twoColumns = layoutWidth >= 768;

    final filtered = screening.filterTickets(
      query: _searchController.text,
      statusFilter: _queueFilter.toStatus,
      posCodeFilter: _queuePosFilter,
    );

    ScreeningTicketModel? inspectedTicket;
    if (filtered.isNotEmpty) {
      inspectedTicket = filtered.firstWhere(
        (t) => t.ticketCode == _selectedQueueTicketCode,
        orElse: () => filtered.first,
      );
      if (_selectedQueueTicketCode != inspectedTicket.ticketCode) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _syncInspectorTicket(inspectedTicket!);
          }
        });
      }
    }

    int countFor(_QueueFilter f) {
      return screening
          .filterTickets(
            query: _searchController.text,
            statusFilter: f.toStatus,
            posCodeFilter: _queuePosFilter,
          )
          .length;
    }

    final toolbar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (twoColumns)
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Cari Peserta atau Kode Tiket',
                    hintText: 'Nama peserta atau BKK-P01...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () => _searchController.clear(),
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SlidingSegmentedControl<String?>(
                  items: const [
                    (value: null, label: 'Semua Pos'),
                    (value: 'POS-01', label: 'POS-01'),
                    (value: 'POS-02', label: 'POS-02'),
                  ],
                  selectedValue: _queuePosFilter,
                  onChanged: (v) => setState(() => _queuePosFilter = v),
                ),
              ),
            ],
          )
        else ...[
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Cari Peserta atau Kode Tiket',
              hintText: 'Nama peserta atau BKK-P01...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => _searchController.clear(),
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SlidingSegmentedControl<String?>(
            items: const [
              (value: null, label: 'Semua Pos'),
              (value: 'POS-01', label: 'POS-01'),
              (value: 'POS-02', label: 'POS-02'),
            ],
            selectedValue: _queuePosFilter,
            onChanged: (v) => setState(() => _queuePosFilter = v),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SlidingSegmentedControl<_QueueFilter>(
                items: _QueueFilter.values
                    .map(
                      (f) => (
                        value: f,
                        label: '${f.label} (${countFor(f)})',
                      ),
                    )
                    .toList(growable: false),
                selectedValue: _queueFilter,
                onChanged: (value) => setState(() => _queueFilter = value),
              ),
            ),
            const SizedBox(width: 6),
            GlossaryHelpButton(
              onPressed: () => showStatusGlossarySheet(context),
            ),
          ],
        ),
      ],
    );

    final listCard = HoverSpotlightCard(
      padding: EdgeInsets.symmetric(
        horizontal: twoColumns ? 16 : 14,
        vertical: 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SectionLabel(
              'DAFTAR ANTREAN (${filtered.length})',
              trailing: const SimulationBadge(label: 'PRIVASI TERJAGA'),
            ),
          ),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 32,
                    color: colors.inkMuted,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tidak ada tiket yang cocok dengan pencarian atau filter pos saat ini.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TactileButton(
                    label: 'Reset Filter',
                    variant: TactileButtonVariant.secondary,
                    leadingIcon: Icons.refresh_rounded,
                    fullWidth: false,
                    compact: true,
                    onPressed: _resetQueueFilters,
                  ),
                ],
              ),
            )
          else if (twoColumns) ...[
            Divider(height: 1, thickness: 1, color: colors.surfaceRim),
            for (var i = 0; i < filtered.length; i++) ...[
              _QueueMasterRow(
                ticket: filtered[i],
                selected: isDesktopMasterDetail &&
                    inspectedTicket?.ticketCode == filtered[i].ticketCode,
                hovered: _hoveredTicketCode == filtered[i].ticketCode,
                onHoverChanged: (hovering) {
                  setState(() {
                    _hoveredTicketCode =
                        hovering ? filtered[i].ticketCode : null;
                  });
                },
                onTap: () {
                  triggerLightHaptic();
                  if (isDesktopMasterDetail) {
                    _syncInspectorTicket(filtered[i]);
                  } else {
                    _openTicketDetailSheet(filtered[i], user.name);
                  }
                },
              ),
              if (i < filtered.length - 1)
                Divider(height: 1, thickness: 1, color: colors.surfaceRim),
            ],
          ] else ...[
            Divider(height: 1, thickness: 1, color: colors.surfaceRim),
            for (var i = 0; i < filtered.length; i++)
              LedgerRow(
                leading: BotanicalAvatar(
                  name: filtered[i].participantName,
                  size: 36,
                ),
                title: filtered[i].participantName,
                subtitle:
                    '${filtered[i].ticketCode} · ${filtered[i].posCode}\n${filtered[i].tbSummaryLabel}',
                trailing: StatusPill(status: filtered[i].status),
                onTap: () => _openTicketDetailSheet(filtered[i], user.name),
                showDivider: i < filtered.length - 1,
              ),
          ],
        ],
      ),
    );

    final inspectorCard = inspectedTicket == null
        ? HoverSpotlightCard(
            child: Text(
              'Pilih peserta pada tabel antrean di kiri untuk meninjau deklarasi, status TB, & verifikasi.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        : HoverSpotlightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel(
                  'INSPECTOR DETAIL PESERTA',
                  trailing: SimulationBadge(label: 'SIMULASI'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    BotanicalAvatar(
                      name: inspectedTicket.participantName,
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            inspectedTicket.participantName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${inspectedTicket.ticketCode} · ${inspectedTicket.posCode}',
                            style: AppTypography.mono(
                              color: colors.champagne,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(status: inspectedTicket.status),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, thickness: 1, color: colors.surfaceRim),
                LedgerRow(
                  title: 'NIK / Paspor Tersamarkan',
                  subtitle: inspectedTicket.nikOrPassportMasked,
                ),
                LedgerRow(
                  title: 'Deklarasi Perjalanan & Masa Berlaku',
                  subtitle:
                      '${inspectedTicket.declaration?.routeSummary ?? "Belum dideklarasikan"}\n'
                      'Status Tiket: ${inspectedTicket.validityLabel} · Berlaku s.d. ${formatSikekarDateTime(inspectedTicket.expiresAt)}',
                ),
                LedgerRow(
                  title: 'Evaluasi Skrining TB',
                  subtitle: inspectedTicket.tbTriggeredIndicators.isEmpty
                      ? inspectedTicket.tbSummaryLabel
                      : '${inspectedTicket.tbSummaryLabel}\nPemicu: ${inspectedTicket.tbTriggeredIndicators.join(", ")}',
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.waitingBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AKSES TERBATAS PETUGAS · PRIVASI HIV',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: colors.waitingText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kode ${inspectedTicket.hivPrivacyCode} terkunci ketat — tidak ditampilkan di daftar antrean umum dan hanya dibuka konselor VCT.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: colors.waitingText,
                        ),
                      ),
                    ],
                  ),
                ),
                LedgerRow(
                  title: 'Log Riwayat Waktu (Simulasi)',
                  subtitle:
                      'Terbit: ${formatSikekarDateTime(inspectedTicket.issuedAt)}\n'
                      'Isi skrining: ${inspectedTicket.filledAt != null ? formatSikekarDateTime(inspectedTicket.filledAt!) : "Belum diisi"}\n'
                      'Verifikasi: ${inspectedTicket.verifiedAt != null ? "${formatSikekarDateTime(inspectedTicket.verifiedAt!)} · ${inspectedTicket.verifiedBy ?? user.name}" : "Menunggu loket"}',
                  showDivider: false,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _inspectorNoteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Petugas BKK',
                    hintText: 'Tambahkan catatan pemeriksaan pos...',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: 'Verifikasi',
                        leadingIcon: Icons.check_circle_outline_rounded,
                        onPressed: () => _confirmAndApplyVerification(
                          ticket: inspectedTicket!,
                          status: ScreeningStatus.terverifikasi,
                          note: _inspectorNoteController.text,
                          officerName: user.name,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        label: 'Tindak Lanjut',
                        variant: TactileButtonVariant.secondary,
                        isDestructive: true,
                        leadingIcon: Icons.medical_services_outlined,
                        onPressed: () => _confirmAndApplyVerification(
                          ticket: inspectedTicket!,
                          status: ScreeningStatus.tindakLanjut,
                          note: _inspectorNoteController.text,
                          officerName: user.name,
                        ),
                      ),
                    ),
                  ],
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
            'Antrean & Verifikasi Lintas Pos',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Cari peserta, pantau indikator TB tanpa membuka data sensitif HIV, dan catat keputusan loket.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          toolbar,
          const SizedBox(height: 16),
          if (isDesktopMasterDetail)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 62, child: listCard),
                const SizedBox(width: 18),
                Expanded(flex: 38, child: inspectorCard),
              ],
            )
          else
            listCard,
        ],
      ),
    );
  }

  Widget _buildPosAndGuideTab(
    UserModel user,
    ScreeningService screening,
    PosBkkModel activeDutyPos,
    String maskedToken, {
    required bool twoColumns,
  }) {
    final mapSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('GANTI POS TUGAS AKTIF'),
        const SizedBox(height: 10),
        CilacapVectorMap(
          selectedPosCode: activeDutyPos.code,
          height: twoColumns ? 268 : 224,
          onSelectPos: (pos) => screening.setOfficerActivePos(pos.code),
        ),
        const SizedBox(height: 12),
        SlidingSegmentedControl<String>(
          items: const [
            (value: 'POS-01', label: 'POS-01 · Tanjung Intan'),
            (value: 'POS-02', label: 'POS-02 · Tunggul Wulung'),
          ],
          selectedValue: activeDutyPos.code,
          onChanged: screening.setOfficerActivePos,
        ),
      ],
    );

    final sopAndSession = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HoverSpotlightCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 6, bottom: 4),
                child: SectionLabel('SOP VERIFIKASI PETUGAS'),
              ),
              EditorialAccordion(
                initiallyExpanded: true,
                title: 'SOP 01 · Verifikasi Tiket QR & Identitas',
                body:
                    'Pindai kode tiket BKK-P01/BKK-P02 dan cocokkan NIK/paspor atau Buku Pelaut sebelum mengubah status menjadi Terverifikasi.',
              ),
              EditorialAccordion(
                title: 'SOP 02 · Penanganan Indikasi Gejala TB',
                body:
                    'Bila hasil menunjukkan Tindak Lanjut atau batuk >=2 minggu, arahkan peserta ke ruang konsultasi tertutup dengan masker medis.',
              ),
              EditorialAccordion(
                title: 'SOP 03 · Pemisahan Akses Data HIV',
                body:
                    'Petugas loket antrean umum tidak membuka rincian faktor risiko HIV; kode konseling privat ditangani langsung oleh konselor VCT.',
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
                child: SectionLabel(
                  'DETAIL SESI & INFO PENGUJIAN',
                  trailing: SimulationBadge(label: 'SIMULASI'),
                ),
              ),
              LedgerRow(
                title: 'Petugas Bertugas',
                subtitle: '${user.name} · ${user.role.label}',
              ),
              EditorialAccordion(
                title: 'Info Demo & Teknis (Untuk Pengujian)',
                body:
                    '• Mode Simulasi: Seluruh data antrean, grafik per jam, dan verifikasi berjalan lokal sebelum integrasi backend.\n'
                    '• Konfigurasi API (.env): ${AuthService.apiBaseUrl}\n'
                    '• Token Sesi Tersamarkan: $maskedToken (disimpan via TokenStorage + fallback in-memory).\n'
                    '• Pemetaan Materi: Pertemuan 3 (otorisasi peran Petugas) dan Pertemuan 4 (verifikasi QR & audit log simulasi).',
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: TactileButton(
            label: 'Keluar dari Sesi Petugas',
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
            'Pos Tugas & Panduan SOP',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Atur pos jaga aktif Anda dan tinjau prosedur standar pemeriksaan serta privasi data peserta.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (twoColumns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: mapSection),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: sopAndSession),
              ],
            )
          else ...[
            mapSection,
            const SizedBox(height: 18),
            sopAndSession,
          ],
        ],
      ),
    );
  }
}

class _OfficerSidebarItem extends StatelessWidget {
  const _OfficerSidebarItem({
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

class _OfficerKpiCard extends StatelessWidget {
  const _OfficerKpiCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.accent,
    this.onHelp,
  });

  final String label;
  final int value;
  final String caption;
  final Color accent;
  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return HoverSpotlightCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: SectionLabel(label)),
              if (onHelp != null) GlossaryHelpButton(onPressed: onHelp!),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedNumberCounter(
            value: value,
            style: AppTypography.tabularKpi(
              color: accent,
              fontSize: 25,
            ),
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

class _RecentQueueTableRow extends StatelessWidget {
  const _RecentQueueTableRow({
    required this.ticket,
    required this.onInspect,
  });

  final ScreeningTicketModel ticket;
  final VoidCallback onInspect;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final tooltipMessage = ticket.tbTriggeredIndicators.isEmpty
        ? 'Tidak ada gejala TB pemicu tercatat (Simulasi)'
        : 'Pemicu (Simulasi): ${ticket.tbTriggeredIndicators.join(" · ")}';

    return InkWell(
      onTap: onInspect,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  BotanicalAvatar(name: ticket.participantName, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.participantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: colors.inkPrimary,
                          ),
                        ),
                        Text(
                          ticket.validityLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                '${ticket.ticketCode}\n${ticket.posCode}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.mono(
                  color: colors.inkPrimary,
                  fontSize: 11.5,
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Tooltip(
                message: tooltipMessage,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        ticket.tbSummaryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.inkSecondary,
                        ),
                      ),
                    ),
                    if (ticket.tbTriggeredIndicators.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: colors.champagne,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusPill(status: ticket.status),
              ),
            ),
            TactileButton(
              label: 'Tinjau',
              variant: TactileButtonVariant.ghost,
              trailingIcon: Icons.arrow_forward_rounded,
              fullWidth: false,
              compact: true,
              onPressed: onInspect,
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueMasterRow extends StatelessWidget {
  const _QueueMasterRow({
    required this.ticket,
    required this.selected,
    required this.hovered,
    required this.onHoverChanged,
    required this.onTap,
  });

  final ScreeningTicketModel ticket;
  final bool selected;
  final bool hovered;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final tooltipMessage = ticket.tbTriggeredIndicators.isEmpty
        ? 'Tidak ada gejala TB pemicu tercatat (Simulasi)'
        : 'Pemicu (Simulasi): ${ticket.tbTriggeredIndicators.join(" · ")}';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? colors.champagneTint.withValues(alpha: 0.65)
                : (hovered ? colors.elevatedWell : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              BotanicalAvatar(name: ticket.participantName, size: 36),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.participantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: colors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Tooltip(
                      message: tooltipMessage,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              ticket.tbSummaryLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.inkSecondary,
                              ),
                            ),
                          ),
                          if (ticket.tbTriggeredIndicators.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: colors.champagne,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Text(
                  '${ticket.ticketCode}\n${ticket.posCode}',
                  style: AppTypography.mono(
                    color: colors.inkPrimary,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(status: ticket.status),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusActionSelector extends StatelessWidget {
  const _StatusActionSelector({
    required this.selected,
    required this.onChanged,
  });

  final ScreeningStatus selected;
  final ValueChanged<ScreeningStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return Row(
      children: ScreeningStatus.values.map((status) {
        final isSelected = status == selected;
        final (fg, bg) = switch (status) {
          ScreeningStatus.terverifikasi => (
              colors.verifiedText,
              colors.verifiedBg,
            ),
          ScreeningStatus.menunggu => (
              colors.waitingText,
              colors.waitingBg,
            ),
          ScreeningStatus.tindakLanjut => (
              colors.alertText,
              colors.alertBg,
            ),
        };
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: status != ScreeningStatus.tindakLanjut ? 6 : 0,
            ),
            child: Material(
              color: isSelected ? bg : colors.elevatedWell,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  triggerLightHaptic();
                  onChanged(status);
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        status == ScreeningStatus.tindakLanjut
                            ? 'Lanjut'
                            : status.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? fg : colors.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }
}
