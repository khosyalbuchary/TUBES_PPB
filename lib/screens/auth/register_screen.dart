import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/portal_ui.dart';
import '../../widgets/sikekar_motion.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nikController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _privacyAccepted = false;

  @override
  void initState() {
    super.initState();
    for (final c in [
      _nameController,
      _nikController,
      _emailController,
      _phoneController,
      _passwordController,
    ]) {
      c.addListener(_onFormChanged);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onFormChanged() => setState(() {});

  List<({String num, String label, bool done})> get _checklistItems => [
        (
          num: '01',
          label: 'Nama Lengkap sesuai dokumen perjalanan',
          done: _nameController.text.trim().length >= 3,
        ),
        (
          num: '02',
          label: 'NIK / Nomor Paspor untuk verifikasi pos',
          done: _nikController.text.trim().length >= 6,
        ),
        (
          num: '03',
          label: 'Email aktif penerimaan tiket paspor',
          done: _emailController.text.trim().contains('@'),
        ),
        (
          num: '04',
          label: 'Nomor HP / WhatsApp koordinasi petugas',
          done: _phoneController.text.trim().length >= 9,
        ),
        (
          num: '05',
          label: 'Kata sandi keamanan akun (min. 8 karakter)',
          done: _passwordController.text.length >= 8,
        ),
      ];

  int get _completedStepCount => _checklistItems.where((i) => i.done).length;

  int get _passwordStrengthSegments {
    final pass = _passwordController.text;
    if (pass.isEmpty) return 0;
    var score = 1;
    if (pass.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(pass) && RegExp(r'[0-9]').hasMatch(pass)) {
      score++;
    }
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(pass) &&
        pass.length >= 10) {
      score++;
    }
    return score.clamp(1, 4);
  }

  String get _passwordStrengthLabel => switch (_passwordStrengthSegments) {
        0 => 'Belum diisi · gunakan kombinasi huruf besar, angka & simbol',
        1 => 'Lemah · minimal 8 karakter',
        2 => 'Cukup · tambahkan huruf besar & angka',
        3 => 'Kuat · siap digunakan',
        _ => 'Sangat kuat · perlindungan optimal',
      };

  void _fillTestData() {
    triggerLightHaptic();
    context.read<AuthProvider>().clearError();
    _nameController.text = 'Aulia Rahmawati';
    _nikController.text = '3301065408990002';
    _emailController.text = 'aulia.peserta@bkkcilacap.go.id';
    _phoneController.text = '081227889910';
    _passwordController.text = 'Cilacap#2026';
    setState(() => _privacyAccepted = true);
  }

  void _showPrivacyPolicySheet() {
    final colors = context.sikekarColors;
    showEditorialBottomSheet<void>(
      context: context,
      title: 'Ringkasan Kebijakan Privasi SiKekar',
      subtitle: 'Perlindungan identitas peserta skrining TB & HIV BKK Cilacap',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LedgerRow(
              title: 'Fungsi NIK / Nomor Paspor',
              subtitle:
                  'Digunakan untuk pencocokan identitas peserta di loket Pelabuhan Tanjung Intan (POS-01) dan Bandara Tunggul Wulung (POS-02).',
              leading: Icon(
                Icons.badge_outlined,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Kerahasiaan & Pemisahan Data HIV',
              subtitle:
                  'Jawaban skrining risiko HIV tidak pernah ditampilkan pada antrean umum dan hanya dapat diakses konselor resmi.',
              leading: Icon(
                Icons.shield_outlined,
                color: colors.brandPrimary,
                size: 20,
              ),
            ),
            LedgerRow(
              title: 'Status Simulasi Akademik',
              subtitle:
                  'Data pendaftaran disimpan aman secara lokal menggunakan TokenStorage berlabel Simulasi.',
              leading: Icon(
                Icons.science_outlined,
                color: colors.champagne,
                size: 20,
              ),
              showDivider: false,
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'Setujui & Tutup',
              onPressed: () {
                setState(() => _privacyAccepted = true);
                Navigator.of(sheetContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_privacyAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setujui ringkasan privasi data terlebih dahulu.'),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameController.text,
      nikOrPassport: _nikController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
    );
    if (!mounted || !ok) return;
    context.go('/peserta');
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

    return SizedBox(
      width: viewport.maxWidth,
      height: viewport.maxHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Panel kiri (44%) full-bleed #0B1D1B dengan CircularProgressRing + checklist 01–05 live
          Expanded(
            flex: 44,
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
                            padding: const EdgeInsets.fromLTRB(40, 34, 40, 34),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const SikekarWordmark(darkSurface: true),
                                    const Spacer(),
                                    const SimulationBadge(
                                      label: 'PASPOR SIMULASI',
                                      darkSurface: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PENDAFTARAN PESERTA SKRINING',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.5,
                                        color: colors.champagne,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Buat Paspor Kesehatan Digital Anda.',
                                      style: AppTypography.displaySerif(
                                        color: colors.darkInkPrimary,
                                        fontSize: 30,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Lengkapi kelima identitas berikut agar tiket QR BKK Cilacap dapat diterbitkan otomatis.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.5,
                                        color: colors.darkInkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _buildLiveProgressPanel(darkSurface: true),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Data HIV terenkripsi & dipisahkan dari antrean loket umum.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.darkInkSecondary,
                                  ),
                                ),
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

          // Panel kanan (56%) permukaan polos menyatu (tanpa kartu border)
          Expanded(
            flex: 56,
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
                            Row(
                              children: [
                                TactileButton(
                                  label: 'Kembali ke Masuk',
                                  variant: TactileButtonVariant.ghost,
                                  leadingIcon: Icons.arrow_back_rounded,
                                  fullWidth: false,
                                  compact: true,
                                  onPressed: () => context.go('/login'),
                                ),
                                const Spacer(),
                                ThemeTogglePill(
                                  isDark: theme.isDark,
                                  onPressed: () {
                                    triggerLightHaptic();
                                    theme.toggleTheme();
                                  },
                                ),
                              ],
                            ),
                            Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 620),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 20,
                                  ),
                                  child: _buildSeamlessRegisterForm(
                                    twoColumns: true,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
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
                    TactileButton(
                      label: 'Kembali',
                      variant: TactileButtonVariant.ghost,
                      leadingIcon: Icons.arrow_back_rounded,
                      fullWidth: false,
                      compact: true,
                      onPressed: () => context.go('/login'),
                    ),
                    const Spacer(),
                    ThemeTogglePill(
                      isDark: theme.isDark,
                      onPressed: () {
                        triggerLightHaptic();
                        theme.toggleTheme();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildLiveProgressPanel(darkSurface: false),
                const SizedBox(height: 22),
                _buildSeamlessRegisterForm(twoColumns: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    final colors = context.sikekarColors;
    final theme = context.watch<ThemeProvider>();

    return ObsidianAmbientBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => context.go('/login'),
                  tooltip: 'Kembali ke Masuk',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Registrasi Peserta',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.displaySerif(
                      color: colors.inkPrimary,
                      fontSize: 19,
                    ),
                  ),
                ),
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
            const SizedBox(height: 12),
            _buildLiveProgressPanel(darkSurface: false),
            const SizedBox(height: 22),
            _buildSeamlessRegisterForm(twoColumns: false),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveProgressPanel({required bool darkSurface}) {
    final colors = context.sikekarColors;
    final completed = _completedStepCount;
    final items = _checklistItems;

    final panelBg = darkSurface
        ? Colors.white.withValues(alpha: 0.04)
        : colors.elevatedWell;
    final dividerColor = darkSurface
        ? Colors.white.withValues(alpha: 0.09)
        : colors.surfaceRim;
    final textPrimary =
        darkSurface ? colors.darkInkPrimary : colors.inkPrimary;
    final textSecondary =
        darkSurface ? colors.darkInkSecondary : colors.inkSecondary;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircularProgressRing(
                progress: completed / 5,
                size: 74,
                strokeWidth: 6.5,
                darkSurface: darkSurface,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROGRES KELENGKAPAN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '0$completed / 05',
                      style: AppTypography.mono(
                        color: completed == 5
                            ? colors.verifiedText
                            : colors.champagne,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      completed == 5
                          ? 'Semua data siap diterbitkan'
                          : 'Terisi otomatis saat Anda mengetik',
                      style: TextStyle(
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, thickness: 1, color: dividerColor),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      items[i].done
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(items[i].done),
                      size: 18,
                      color: items[i].done ? colors.verifiedText : textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    items[i].num,
                    style: AppTypography.mono(
                      color: items[i].done ? colors.champagne : textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      items[i].label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            items[i].done ? FontWeight.w600 : FontWeight.w400,
                        color: items[i].done ? textPrimary : textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              Divider(height: 1, thickness: 1, color: dividerColor),
          ],
        ],
      ),
    );
  }

  Widget _buildSeamlessRegisterForm({required bool twoColumns}) {
    final colors = context.sikekarColors;
    final auth = context.watch<AuthProvider>();
    final strength = _passwordStrengthSegments;

    final strengthColor = switch (strength) {
      0 => colors.inkMuted.withValues(alpha: 0.28),
      1 => colors.alertText,
      2 => colors.waitingText,
      3 => colors.brandPrimary,
      _ => colors.verifiedText,
    };

    final nameField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: '01 · Nama Lengkap (sesuai KTP/Paspor)',
            hintText: 'Contoh: Aulia Rahmawati',
          ),
          validator: (v) =>
              (v?.trim().length ?? 0) < 3 ? 'Nama minimal 3 karakter' : null,
        ),
        const SizedBox(height: 5),
        Text(
          'Ditampilkan pada tiket QR Anda.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );

    final nikField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _nikController,
          decoration: const InputDecoration(
            labelText: '02 · NIK / Nomor Paspor',
            hintText: '16 digit NIK atau nomor paspor aktif',
          ),
          validator: (v) => (v?.trim().length ?? 0) < 6
              ? 'NIK atau nomor paspor minimal 6 karakter'
              : null,
        ),
        const SizedBox(height: 5),
        Text(
          'Digunakan untuk mencocokkan identitas saat tiba di pos BKK.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );

    final emailField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: '03 · Email Aktif',
            hintText: 'nama@email.com',
          ),
          validator: (v) {
            final text = v?.trim() ?? '';
            return (text.isEmpty || !text.contains('@'))
                ? 'Masukkan email yang valid'
                : null;
          },
        ),
        const SizedBox(height: 5),
        Text(
          'Untuk masuk kembali dan melihat riwayat tiket.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );

    final phoneField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: '04 · Nomor HP / WhatsApp',
            hintText: '0812xxxxxxxx',
          ),
          validator: (v) =>
              (v?.trim().length ?? 0) < 9 ? 'Nomor HP minimal 9 digit' : null,
        ),
        const SizedBox(height: 5),
        Text(
          'Koordinasi jadwal pos atau panggilan tindak lanjut.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('IDENTITAS PESERTA'),
                    const SizedBox(height: 6),
                    Text(
                      'Registrasi Paspor Peserta',
                      style: AppTypography.displaySerif(
                        color: colors.inkPrimary,
                        fontSize: 25,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TactileButton(
                label: 'Isi data uji',
                variant: TactileButtonVariant.secondary,
                leadingIcon: Icons.auto_fix_high_outlined,
                fullWidth: false,
                compact: true,
                onPressed: _fillTestData,
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (twoColumns) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: nameField),
                const SizedBox(width: 14),
                Expanded(child: nikField),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: emailField),
                const SizedBox(width: 14),
                Expanded(child: phoneField),
              ],
            ),
          ] else ...[
            nameField,
            const SizedBox(height: 12),
            nikField,
            const SizedBox(height: 12),
            emailField,
            const SizedBox(height: 12),
            phoneField,
          ],
          const SizedBox(height: 14),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: '05 · Kata Sandi',
              hintText: 'Minimal 8 karakter',
              suffixIcon: IconButton(
                onPressed: () {
                  triggerLightHaptic();
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (v) =>
                (v ?? '').length < 8 ? 'Kata sandi minimal 8 karakter' : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(4, (index) {
              final active = index < strength;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 5,
                  margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: active ? strengthColor : colors.elevatedWell,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(
            'Kekuatan sandi: $_passwordStrengthLabel',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: strength == 0 ? colors.inkSecondary : strengthColor,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, thickness: 1, color: colors.surfaceRim),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  value: _privacyAccepted,
                  activeColor: colors.brandPrimary,
                  onChanged: (val) =>
                      setState(() => _privacyAccepted = val ?? false),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saya menyetujui pemrosesan data skrining TB & HIV secara rahasia oleh BKK Cilacap.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      TactileButton(
                        label: 'Baca ringkasan kebijakan privasi',
                        variant: TactileButtonVariant.ghost,
                        fullWidth: false,
                        compact: true,
                        onPressed: _showPrivacyPolicySheet,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (auth.errorMessage != null) ...[
            const SizedBox(height: 10),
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
          const SizedBox(height: 16),
          TactileButton(
            label: 'Daftar & Buat Paspor Peserta',
            trailingIcon: Icons.arrow_forward_rounded,
            isLoading: auth.isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
