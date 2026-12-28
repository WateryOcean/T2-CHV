import 'package:firebase_database/firebase_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/data_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final DataService _dataService;
  bool _updatingLed = false;

  @override
  void initState() {
    super.initState();
    _dataService = DataService();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IoT Dashboard'),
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
            final data = _mapToSensorData(snapshot.data?.snapshot.value);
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

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: _Header(isOnline: snapshot.hasData),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        _StatusCard(
                          isLoading: isLoading,
                          temperature: data.temperature,
                          humidity: data.humidity,
                          ldr: data.ldr,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _SensorCard(
                                label: 'Temperature',
                                value: data.temperature != null
                                    ? '${data.temperature?.toStringAsFixed(1)} °C'
                                    : '—',
                                unit: 'Celsius',
                                icon: Icons.thermostat_outlined,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF6B6B),
                                    Color(0xFFFF8E53),
                                  ],
                                ),
                                isLoading: isLoading,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _SensorCard(
                                label: 'Humidity',
                                value: data.humidity != null
                                    ? '${data.humidity?.toStringAsFixed(0)}%'
                                    : '—',
                                unit: 'Relative',
                                icon: Icons.water_drop_outlined,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF4ECDC4),
                                    Color(0xFF44A08D),
                                  ],
                                ),
                                isLoading: isLoading,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SensorCard(
                          label: 'Light Intensity',
                          value: data.ldr != null ? data.ldr.toString() : '—',
                          unit: 'LDR Value',
                          icon: Icons.wb_sunny_outlined,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFEAC5E), Color(0xFFF093FB)],
                          ),
                          isLoading: isLoading,
                          wide: true,
                        ),
                        const SizedBox(height: 20),
                        _LedControl(
                          isOn: data.ledOn,
                          onChanged: (value) => _updateLed(value, context),
                          isLoading: isLoading || _updatingLed,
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

  Future<void> _updateLed(bool isOn, BuildContext context) async {
    try {
      setState(() => _updatingLed = true);
      await _dataService.setLed(isOn);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update LED: $e'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _updatingLed = false);
    }
  }

  SensorData _mapToSensorData(dynamic value) {
    if (value is Map) {
      return SensorData(
        temperature: _asDouble(value['suhu']),
        humidity: _asDouble(value['kelembaban']),
        ldr: _asInt(value['ldr']),
        ledOn: (value['led']?.toString().toUpperCase() == 'ON'),
      );
    }
    return const SensorData();
  }

  double? _asDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw);
    return null;
  }

  int? _asInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }
}

class SensorData {
  const SensorData({
    this.temperature,
    this.humidity,
    this.ldr,
    this.ledOn = false,
  });
  final double? temperature;
  final double? humidity;
  final int? ldr;
  final bool ledOn;
}

class _Header extends StatelessWidget {
  const _Header({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'IoT Dashboard',
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Real-time monitoring',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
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
                      color: isOnline
                          ? const Color(0xFF10B981)
                          : Colors.grey[700],
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.isLoading,
    required this.temperature,
    required this.humidity,
    required this.ldr,
  });

  final bool isLoading;
  final double? temperature;
  final double? humidity;
  final int? ldr;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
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
                  Icons.dashboard_outlined,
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
                      'System Status',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'All sensors active',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  context,
                  label: 'Temp',
                  value: isLoading || temperature == null
                      ? '—'
                      : '${temperature!.toStringAsFixed(1)} °C',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStat(
                  context,
                  label: 'Humidity',
                  value: isLoading || humidity == null
                      ? '—'
                      : '${humidity!.toStringAsFixed(0)}%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStat(
                  context,
                  label: 'Light',
                  value: isLoading || ldr == null ? '—' : ldr.toString(),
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
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 16,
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
                  fontSize: wide ? 28 : 26,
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

class _LedControl extends StatelessWidget {
  const _LedControl({
    required this.isOn,
    required this.onChanged,
    required this.isLoading,
  });

  final bool isOn;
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
                color: isOn ? const Color(0xFFFEF3C7) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.lightbulb_outlined,
                color: isOn ? const Color(0xFFF59E0B) : Colors.grey[400],
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LED Control',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isOn ? 'Currently ON' : 'Currently OFF',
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
                value: isOn,
                onChanged: isLoading ? null : onChanged,
                activeThumbColor: const Color(0xFF6366F1),
                activeTrackColor: const Color(0xFF6366F1).withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
