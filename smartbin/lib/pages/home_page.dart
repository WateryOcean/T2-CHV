import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../services/data_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final DataService _dataService;
  bool _updatingControl = false;
  bool _penuhNotifShown = false;

  @override
  void initState() {
    super.initState();
    _dataService = DataService();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('T2-CHV Smartbin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Future.delayed(Duration.zero);
              await _signOut();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: _dataService.iotStream,
          builder: (context, snapshot) {
            final rawValue = snapshot.data?.snapshot.value;
            final hasData = rawValue is Map && rawValue.isNotEmpty;
            final data = _mapToBinData(rawValue);
            final isLoading =
                snapshot.connectionState == ConnectionState.waiting;

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal membaca data: ${snapshot.error}',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            // Notifikasi otomatis di aplikasi saat status berubah menjadi PENUH
            _checkFullNotification(data.status);

            final bool isError =
                data.keterisian == -1 || data.status == 'SENSOR ERROR';
            final bool isFull = data.status == 'PENUH';
            final bool isOnline = hasData && data.isFresh;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: _Header(
                      kodeTim: data.kodeTim,
                      isOnline: isOnline,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        if (!isLoading && !hasData) ...[
                          const _AlertBanner(
                            title: 'Menunggu Data dari Perangkat',
                            subtitle:
                                'Node /iot/t2-chv masih kosong. Pastikan ESP32 sudah aktif dan terhubung ke Firebase.',
                            isError: true,
                          ),
                          const SizedBox(height: 16),
                        ] else if (isFull) ...[
                          const _AlertBanner(
                            title: 'PERINGATAN: Tempat Sampah PENUH!',
                            subtitle:
                                'Keterisian sudah mencapai ≥ 80%. Segera kosongkan bak sampah.',
                          ),
                          const SizedBox(height: 16),
                        ] else if (isError) ...[
                          const _AlertBanner(
                            title: 'SENSOR ERROR',
                            subtitle:
                                'Sensor ultrasonik tidak terbaca. Periksa kabel atau posisi sensor.',
                            isError: true,
                          ),
                          const SizedBox(height: 16),
                        ],
                        _StatusCard(
                          isLoading: isLoading,
                          keterisian: data.keterisian,
                          status: data.status,
                          mode: data.mode,
                          jumlahBuka: data.jumlahBuka,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _SensorCard(
                                label: 'Keterisian',
                                value: isError
                                    ? 'ERR'
                                    : (data.keterisian != null
                                        ? '${data.keterisian}%'
                                        : '—'),
                                unit: 'Kapasitas',
                                icon: Icons.delete_outline,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFB91C1C),
                                    Color(0xFFEF4444),
                                  ],
                                ),
                                isLoading: isLoading,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _SensorCard(
                                label: 'Jumlah Buka',
                                value: data.jumlahBuka != null
                                    ? data.jumlahBuka.toString()
                                    : '—',
                                unit: 'Kali',
                                icon: Icons.touch_app_outlined,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF1D4ED8),
                                    Color(0xFF3B82F6),
                                  ],
                                ),
                                isLoading: isLoading,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SensorCard(
                          label: 'Status Bak',
                          value: data.status,
                          unit:
                              'Mode saat ini: ${data.mode} • Update: ${data.formattedTime}',
                          icon: Icons.info_outline,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFB91C1C), Color(0xFF1D4ED8)],
                          ),
                          isLoading: isLoading,
                          wide: true,
                        ),
                        const SizedBox(height: 20),
                        _BinControl(
                          isHoldOpen: data.kontrolBuka,
                          mode: data.mode,
                          onChanged: (value) => _updateKontrolBuka(value),
                          isLoading: isLoading || _updatingControl,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _checkFullNotification(String status) {
    if (status == 'PENUH' && !_penuhNotifShown) {
      _penuhNotifShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '[T2-CHV] Tempat sampah PENUH! Segera kosongkan bak.',
            ),
            backgroundColor: const Color(0xFFB91C1C),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      });
    } else if (status != 'PENUH') {
      _penuhNotifShown = false;
    }
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
    }
  }

  Future<void> _updateKontrolBuka(bool buka) async {
    try {
      setState(() => _updatingControl = true);
      await _dataService.setKontrolBuka(buka);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim perintah: $e'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _updatingControl = false);
    }
  }

  SmartBinData _mapToBinData(dynamic value) {
    if (value is Map) {
      final kontrol = value['kontrol'];
      final bool buka = (kontrol is Map && kontrol['buka'] == true);
      return SmartBinData(
        kodeTim: value['kode_tim']?.toString() ?? 'T2-CHV',
        keterisian: _asInt(value['keterisian']),
        status: value['status']?.toString().toUpperCase() ?? '—',
        jumlahBuka: _asInt(value['jumlah_buka']),
        mode: value['mode']?.toString().toUpperCase() ?? 'AUTO',
        timestampRaw: _asInt(value['timestamp']),
        kontrolBuka: buka,
      );
    }
    return const SmartBinData();
  }

  int? _asInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }
}

class SmartBinData {
  const SmartBinData({
    this.kodeTim = 'T2-CHV',
    this.keterisian,
    this.status = '—',
    this.jumlahBuka,
    this.mode = 'AUTO',
    this.timestampRaw,
    this.kontrolBuka = false,
  });

  final String kodeTim;
  final int? keterisian;
  final String status;
  final int? jumlahBuka;
  final String mode;
  final int? timestampRaw;
  final bool kontrolBuka;

  /// Normalisasi timestamp ke milidetik (mendukung detik 10 digit & ms 13 digit)
  int? get timestampMs {
    if (timestampRaw == null || timestampRaw! <= 0) return null;
    return timestampRaw! < 1000000000000 ? timestampRaw! * 1000 : timestampRaw!;
  }

  /// Dianggap Online bila timestamp terakhir ≤ 30 detik yang lalu
  bool get isFresh {
    final ms = timestampMs;
    if (ms == null) return false;
    final diffMs = DateTime.now().millisecondsSinceEpoch - ms;
    return diffMs.abs() <= 30000;
  }

  String get formattedTime {
    final ms = timestampMs;
    if (ms == null) return '—';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.kodeTim, required this.isOnline});

  final String kodeTim;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$kodeTim Smartbin',
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Monitoring tempat sampah otomatis',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isOnline
                ? const Color(0xFF10B981).withValues(alpha: 0.1)
                : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isOnline
                  ? const Color(0xFF10B981).withValues(alpha: 0.3)
                  : Colors.grey.shade300,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isOnline ? const Color(0xFF10B981) : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                isOnline ? 'Online' : 'Offline',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isOnline ? const Color(0xFF10B981) : Colors.grey[700],
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.title,
    required this.subtitle,
    this.isError = false,
  });

  final String title;
  final String subtitle;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFF1D4ED8) : const Color(0xFFB91C1C);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.sensors_off : Icons.warning_amber_rounded,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.isLoading,
    required this.keterisian,
    required this.status,
    required this.mode,
    required this.jumlahBuka,
  });

  final bool isLoading;
  final int? keterisian;
  final String status;
  final String mode;
  final int? jumlahBuka;

  @override
  Widget build(BuildContext context) {
    final bool isError = keterisian == -1 || status == 'SENSOR ERROR';
    final double progress = (!isError && keterisian != null)
        ? (keterisian!.clamp(0, 100) / 100)
        : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB91C1C), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.delete_outline,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status Tempat Sampah',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Mode: $mode',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: isLoading ? null : progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  context,
                  label: 'Keterisian',
                  value: isLoading || keterisian == null
                      ? '—'
                      : (isError ? 'ERR' : '$keterisian%'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStat(
                  context,
                  label: 'Status',
                  value: isLoading ? '—' : status,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStat(
                  context,
                  label: 'Buka',
                  value: isLoading || jumlahBuka == null
                      ? '—'
                      : '${jumlahBuka}x',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.gradient,
    required this.isLoading,
    this.wide = false,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Gradient gradient;
  final bool isLoading;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final displayValue = isLoading ? '—' : value;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                if (!wide)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      unit,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                displayValue,
                key: ValueKey(displayValue),
                style: GoogleFonts.outfit(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
            if (wide) ...[
              const SizedBox(height: 4),
              Text(
                unit,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[500],
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BinControl extends StatelessWidget {
  const _BinControl({
    required this.isHoldOpen,
    required this.mode,
    required this.onChanged,
    required this.isLoading,
  });

  final bool isHoldOpen;
  final String mode;
  final bool isLoading;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: isHoldOpen
                    ? const LinearGradient(
                        colors: [Color(0xFFB91C1C), Color(0xFF1D4ED8)],
                      )
                    : null,
                color: isHoldOpen ? null : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isHoldOpen ? Icons.lock_open : Icons.auto_mode,
                color: isHoldOpen ? Colors.white : Colors.grey[500],
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kontrol Tutup (BUKA / AUTO)',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isHoldOpen
                        ? 'HOLD-OPEN (Tutup terbuka manual)'
                        : 'AUTO (Buka otomatis ≤ 15 cm) • Mode: $mode',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Transform.scale(
              scale: 0.9,
              child: Switch(
                value: isHoldOpen,
                onChanged: isLoading ? null : onChanged,
                activeThumbColor: const Color(0xFF1D4ED8),
                activeTrackColor:
                    const Color(0xFFB91C1C).withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}