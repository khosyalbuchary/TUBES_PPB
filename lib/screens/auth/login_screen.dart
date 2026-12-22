import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/pos_bkk_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/portal_ui.dart';
import '../../widgets/sikekar_motion.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.peserta;
  bool _obscurePassword = true;
  int _activeStep = 0;
  String _selectedMapPosCode = 'POS-01';

  static const _steps = [
    (
      num: '01',
      title: 'Skrining',
      detail:
          'Isi deklarasi perjalanan & 4 pertanyaan kesehatan singkat (±2 menit).',
    ),
    (
      num: '02',
      title: 'Tiket QR',
      detail:
          'Tiket QR diterbitkan otomatis sesuai pos pelabuhan atau bandara tujuan.',
    ),
    (
      num: '03',
      title: 'Verifikasi',
      detail:
          'Petugas BKK memindai QR di loket karantina dan mencatat status Anda.',
    ),
  ];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillCredentialsFor(UserRole role) {
    triggerLightHaptic();
    context.read<AuthProvider>().clearError();
    setState(() {
      _selectedRole = role;
      if (role == UserRole.peserta) {
        _emailController.text = AuthService.testPesertaEmail;
        _passwordController.text = AuthService.testPesertaPassword;
      } else {
        _emailController.text = AuthService.testPetugasEmail;
        _passwordController.text = AuthService.testPetugasPassword;
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      email: _emailController.text,
      password: _passwordController.text,
      role: _selectedRole,
    );
    if (!mounted || !ok) return;
    context.go(_selectedRole.homeRoute);
  }

  void _showFlowRequirementsSheet() {
    final colors = context.sikekarColors;
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Alur & Persyaratan Layanan',
      subtitle: 'Panduan singkat sebelum mengisi skrining mandiri BKK Cilacap',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LedgerRow(
              title: 'Estimasi Waktu Pengisian ±2 Menit',
              subtitle:
                  'Terdiri dari deklarasi rute perjalanan singkat dan 4 pertanyaan kesehatan yang mudah dipahami.',
              leading: Icon(
                Icons.schedule_outlined,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Dokumen yang Disiapkan',
              subtitle:
                  'Siapkan KTP, Paspor aktif, atau Buku Pelaut untuk pencocokan identitas di pos layanan.',
              leading: Icon(
                Icons.badge_outlined,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Perbedaan Peran Peserta vs Petugas BKK',
              subtitle:
                  'Peserta mengisi skrining mandiri & membawa Tiket QR ke loket; Petugas BKK memindai QR serta memverifikasi antrean pos.',
              leading: Icon(
                Icons.swap_horiz_rounded,
                color: colors.champagne,
                size: 20,
              ),
              showDivider: false,
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Mengerti & Tutup',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  void _showSecuritySheet() {
    final colors = context.sikekarColors;
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Keamanan & Privasi Sesi',
      subtitle: 'Perlindungan data peserta & pemisahan informasi sensitif',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LedgerRow(
              title: 'Sesi Tersimpan Aman di Perangkat',
              subtitle:
                  'Status masuk Anda disimpan secara terenkripsi di perangkat sehingga tetap aman dan tidak hilang saat halaman dimuat ulang.',
              leading: Icon(
                Icons.lock_outline_rounded,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Pemisahan Akses Data TB vs HIV',
              subtitle:
                  'Ringkasan skrining pernapasan tampil di loket pos, sedangkan layanan konsultasi HIV terkunci terpisah hanya untuk konselor berwenang.',
              leading: Icon(
                Icons.verified_user_outlined,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Lingkungan Simulasi Akademik',
              subtitle:
                  'Seluruh data uji, tiket QR, dan jadwal layanan pada versi ini berlabel Simulasi untuk pengujian sistem.',
              leading: Icon(
                Icons.science_outlined,
                color: colors.champagne,
                size: 20,
              ),
              showDivider: false,
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Tutup Informasi',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (width >= 1080) {
            return _buildDesktopSplitLayout(constraints);
          }
          if (width >= 768) {
            return SafeArea(child: _buildTabletLayout());
          }
          return SafeArea(child: _buildMobileLayout());
        },
      ),
    );
  }

  Widget _buildDesktopSplitLayout(BoxConstraints viewport) {
    final colors = context.sikekarColors;
    final theme = context.watch<ThemeProvider>();
    final activePos = PosBkkCatalog.byCode(_selectedMapPosCode);

    return SizedBox(
      width: viewport.maxWidth,
      height: viewport.maxHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Panel kiri (56%) full-bleed #0B1D1B dengan topografi, headline serif, peta & 3 tahap horizontal
          Expanded(
            flex: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: colors.darkPanelGradient),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: TopographicContourPainter(
                        lineColor:
                            const Color(0xFF43B09D).withValues(alpha: 0.08),
                        brassColor: colors.champagne.withValues(alpha: 0.10),
                        showAmbient: true,
                      ),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, panelConstraints) {
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: panelConstraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(44, 34, 44, 34),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Header wordmark
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: SikekarWordmark(
                                          darkSurface: true,
                                          badgeLabel:
                                              'LAYANAN KEKARANTINAAN · CILACAP',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const SimulationBadge(
                                      label: 'SIMULASI',
                                      darkSurface: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),

                                // Hero headline serif + peta interaktif + floating pos summary
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'BALAI KEKARANTINAAN KESEHATAN CILACAP',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.5,
                                        color: colors.champagne,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Skrining Kesehatan.\nTerpadu di Setiap Gerbang.',
                                      style: AppTypography.displaySerif(
                                        color: colors.darkInkPrimary,
                                        fontSize: 34,
                                        height: 1.14,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Skrining awal TB & layanan konseling HIV terpisah untuk Pelabuhan Tanjung Intan dan Bandara Tunggul Wulung.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.5,
                                        color: colors.darkInkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    CilacapVectorMap(
                                      selectedPosCode: _selectedMapPosCode,
                                      height: 214,
                                      blendWithDarkPanel: true,
                                      showFloatingInfoBar: true,
                                      onSelectPos: (pos) => setState(
                                        () => _selectedMapPosCode = pos.code,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.04),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            activePos.mode ==
                                                    PosTransportMode.laut
                                                ? Icons.directions_boat_outlined
                                                : Icons.flight_takeoff_rounded,
                                            size: 16,
                                            color: colors.champagne,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              '${activePos.officerCounter} · ${activePos.location}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: colors.darkInkSecondary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            activePos.code,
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

                                const SizedBox(height: 24),

                                // 3 tahap horizontal tanpa nested border
                                _buildHorizontalSteps(),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Panel kanan (44%) permukaan polos menyatu (tanpa kartu border)
          Expanded(
            flex: 44,
            child: ObsidianAmbientBackground(
              child: LayoutBuilder(
                builder: (context, rightConstraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: rightConstraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(44, 28, 44, 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Bar atas: toggle tema + link Daftar Akun
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ThemeTogglePill(
                                  isDark: theme.isDark,
                                  onPressed: () {
                                    triggerLightHaptic();
                                    theme.toggleTheme();
                                  },
                                ),
                                TactileButton(
                                  label: 'Daftar Akun',
                                  variant: TactileButtonVariant.ghost,
                                  trailingIcon: Icons.arrow_forward_rounded,
                                  fullWidth: false,
                                  compact: true,
                                  onPressed: () => context.go('/register'),
                                ),
                              ],
                            ),

                            // Form login polos menyatu dengan canvas (maxWidth 390)
                            Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 390),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 20,
                                  ),
                                  child: _buildSeamlessLoginForm(
                                    showTitleSerif: true,
                                  ),
                                ),
                              ),
                            ),

                            // Footer keamanan & privasi sesi
                            Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 390),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    TactileButton(
                                      label: 'Keamanan & Privasi Sesi',
                                      variant: TactileButtonVariant.ghost,
                                      leadingIcon: Icons.shield_outlined,
                                      fullWidth: false,
                                      compact: true,
                                      onPressed: _showSecuritySheet,
                                    ),
                                    Text(
                                      'BKK Cilacap · Simulasi',
                                      style: AppTypography.mono(
                                        color: colors.inkMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletLayout() {
    final theme = context.watch<ThemeProvider>();

    return ObsidianAmbientBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SikekarWordmark(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ThemeTogglePill(
                      isDark: theme.isDark,
                      compact: true,
                      onPressed: () {
                        triggerLightHaptic();
                        theme.toggleTheme();
                      },
                    ),
                    const SizedBox(width: 6),
                    TactileButton(
                      label: 'Daftar Akun',
                      variant: TactileButtonVariant.ghost,
                      trailingIcon: Icons.arrow_forward_rounded,
                      fullWidth: false,
                      compact: true,
                      onPressed: () => context.go('/register'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSeamlessLoginForm(showTitleSerif: true),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TactileButton(
                              label: 'Keamanan Sesi',
                              variant: TactileButtonVariant.ghost,
                              leadingIcon: Icons.shield_outlined,
                              fullWidth: false,
                              compact: true,
                              onPressed: _showSecuritySheet,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionLabel('PETA POS BKK CILACAP'),
                          const SizedBox(height: 10),
                          CilacapVectorMap(
                            selectedPosCode: _selectedMapPosCode,
                            height: 210,
                            onSelectPos: (pos) => setState(
                              () => _selectedMapPosCode = pos.code,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const SectionLabel('ALUR 3 LANGKAH'),
                          const SizedBox(height: 10),
                          _buildCompactStepsList(),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    final theme = context.watch<ThemeProvider>();

    return ObsidianAmbientBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StaggeredEntrance(
              index: 0,
              child: Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SikekarWordmark(compact: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ThemeTogglePill(
                    isDark: theme.isDark,
                    compact: true,
                    onPressed: () {
                      triggerLightHaptic();
                      theme.toggleTheme();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            StaggeredEntrance(
              index: 1,
              child: _buildSeamlessLoginForm(showTitleSerif: true),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                TactileButton(
                  label: 'Daftar Akun',
                  variant: TactileButtonVariant.ghost,
                  trailingIcon: Icons.arrow_forward_rounded,
                  fullWidth: false,
                  compact: true,
                  onPressed: () => context.go('/register'),
                ),
                TactileButton(
                  label: 'Keamanan & Privasi Sesi',
                  variant: TactileButtonVariant.ghost,
                  leadingIcon: Icons.shield_outlined,
                  fullWidth: false,
                  compact: true,
                  onPressed: _showSecuritySheet,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionLabel('ALUR SKRINING 3 LANGKAH'),
            const SizedBox(height: 10),
            _buildCompactStepsList(),
            const SizedBox(height: 24),
            const SectionLabel(
              'POS LAYANAN CILACAP',
              trailing: SimulationBadge(label: 'SIMULASI'),
            ),
            const SizedBox(height: 10),
            CilacapVectorMap(
              selectedPosCode: _selectedMapPosCode,
              height: 206,
              onSelectPos: (pos) =>
                  setState(() => _selectedMapPosCode = pos.code),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalSteps() {
    final colors = context.sikekarColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(_steps.length, (index) {
        final item = _steps[index];
        final isSelected = _activeStep == index;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < _steps.length - 1 ? 18 : 0),
            child: InkWell(
              onTap: () {
                triggerSelectionHaptic();
                setState(() => _activeStep = index);
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      height: 2,
                      width: isSelected ? 42 : 20,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.champagne
                            : Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          item.num,
                          style: AppTypography.mono(
                            color: isSelected
                                ? colors.champagne
                                : colors.darkInkSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: colors.darkInkPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.detail,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.45,
                        color: isSelected
                            ? colors.darkInkPrimary.withValues(alpha: 0.85)
                            : colors.darkInkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildCompactStepsList() {
    final colors = context.sikekarColors;

    return Column(
      children: List.generate(_steps.length, (index) {
        final item = _steps[index];
        final isSelected = _activeStep == index;
        final isLast = index == _steps.length - 1;

        return Column(
          children: [
            InkWell(
              onTap: () {
                triggerSelectionHaptic();
                setState(() => _activeStep = index);
              },
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            item.num,
                            style: AppTypography.mono(
                              color: isSelected
                                  ? colors.champagne
                                  : colors.inkMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: colors.inkPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            isSelected
                                ? Icons.remove_rounded
                                : Icons.add_rounded,
                            size: 18,
                            color: colors.inkSecondary,
                          ),
                        ],
                      ),
                      AnimatedCrossFade(
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(left: 30, top: 6),
                          child: Text(
                            item.detail,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: colors.inkSecondary,
                            ),
                          ),
                        ),
                        crossFadeState: isSelected
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 200),
                        sizeCurve: Curves.easeOutCubic,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!isLast)
              Divider(height: 1, thickness: 1, color: colors.surfaceRim),
          ],
        );
      }),
    );
  }

  Widget _buildSeamlessLoginForm({required bool showTitleSerif}) {
    final colors = context.sikekarColors;
    final auth = context.watch<AuthProvider>();

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('PORTAL LAYANAN KESEHATAN'),
          const SizedBox(height: 8),
          Text(
            'Masuk ke Portal',
            style: showTitleSerif
                ? AppTypography.displaySerif(
                    color: colors.inkPrimary,
                    fontSize: 28,
                    height: 1.15,
                  )
                : Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Untuk pelaku perjalanan, awak kapal, penumpang jalur laut/udara Cilacap, dan petugas BKK.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TactileButton(
              label: 'Alur & Persyaratan',
              variant: TactileButtonVariant.ghost,
              leadingIcon: Icons.info_outline_rounded,
              fullWidth: false,
              compact: true,
              onPressed: _showFlowRequirementsSheet,
            ),
          ),
          const SizedBox(height: 14),

          // Sliding switcher Peserta / Petugas
          SlidingSegmentedControl<UserRole>(
            items: const [
              (value: UserRole.peserta, label: 'Peserta'),
              (value: UserRole.petugas, label: 'Petugas BKK'),
            ],
            selectedValue: _selectedRole,
            onChanged: (role) {
              auth.clearError();
              setState(() => _selectedRole = role);
            },
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            child: Container(
              key: ValueKey(_selectedRole),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: colors.elevatedWell,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _selectedRole == UserRole.peserta
                        ? Icons.qr_code_2_rounded
                        : Icons.verified_user_outlined,
                    size: 18,
                    color: colors.brandPrimary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedRole == UserRole.peserta
                          ? 'Peserta mengisi skrining mandiri TB & HIV, memilih pos tujuan, dan membawa Tiket QR ke loket pos.'
                          : 'Petugas BKK memindai Tiket QR peserta, memantau antrean lintas pos, dan mencatat verifikasi.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: colors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Chip "Isi data uji"
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Isi data uji:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.inkSecondary,
                ),
              ),
              _QuickFillChip(
                label: 'Peserta',
                icon: Icons.person_outline_rounded,
                selected: _selectedRole == UserRole.peserta &&
                    _emailController.text == AuthService.testPesertaEmail,
                onTap: () => _fillCredentialsFor(UserRole.peserta),
              ),
              _QuickFillChip(
                label: 'Petugas',
                icon: Icons.badge_outlined,
                selected: _selectedRole == UserRole.petugas &&
                    _emailController.text == AuthService.testPetugasEmail,
                onTap: () => _fillCredentialsFor(UserRole.petugas),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Khusus demo simulasi: pilih akun uji untuk mengisi email & sandi otomatis.',
            style: TextStyle(fontSize: 11.5, color: colors.inkMuted),
          ),
          const SizedBox(height: 16),

          // Input soft-filled rounded 12px
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email Terdaftar',
              hintText: 'nama@bkkcilacap.go.id',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty || !text.contains('@')) {
                return 'Masukkan alamat email yang valid';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Kata Sandi',
              hintText: 'Minimal 6 karakter',
              prefixIcon: const Icon(Icons.key_outlined, size: 20),
              suffixIcon: IconButton(
                onPressed: () {
                  triggerLightHaptic();
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                tooltip:
                    _obscurePassword ? 'Tampilkan sandi' : 'Sembunyikan sandi',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    key: ValueKey(_obscurePassword),
                    size: 20,
                  ),
                ),
              ),
            ),
            validator: (value) {
              if ((value ?? '').trim().length < 6) {
                return 'Kata sandi minimal 6 karakter';
              }
              return null;
            },
          ),

          if (auth.errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: colors.alertBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                auth.errorMessage!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.alertText,
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          TactileButton(
            label: 'Masuk ke Portal',
            trailingIcon: Icons.arrow_forward_rounded,
            isLoading: auth.isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _QuickFillChip extends StatelessWidget {
  const _QuickFillChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;

    return Material(
      color: selected ? colors.champagneTint : colors.elevatedWell,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? colors.champagne : colors.inkSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? colors.champagne : colors.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
