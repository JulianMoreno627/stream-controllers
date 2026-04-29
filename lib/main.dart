import 'package:flutter/material.dart';
import 'disaster_service.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const DisasterApp());
}

class DisasterApp extends StatelessWidget {
  const DisasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emergency Command Center',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0E12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.redAccent,
          brightness: Brightness.dark,
          surface: const Color(0xFF151B22),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1C222D),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DisasterMonitoringService _service;

  @override
  void initState() {
    super.initState();
    _service = DisasterMonitoringService();
    _service.startMonitoring();
  }

  @override
  void dispose() {
    _service.stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.radar, color: Colors.redAccent),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SISTEMA SAT-GLOBAL', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                Text('CENTRO DE COMANDO Y CONTROL ASÍNCRONO', style: TextStyle(fontSize: 10, color: Colors.redAccent.withOpacity(0.8))),
              ],
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0A0E12),
        actions: [
          IconButton(
            onPressed: () => _service.triggerManualEmergency(),
            icon: const Icon(Icons.emergency_share, color: Colors.orange),
            tooltip: 'Simular Emergencia',
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: StreamBuilder<DisasterSystemState>(
        stream: _service.monitoringStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Colors.redAccent));
          }

          final state = snapshot.data!;
          return Column(
            children: [
              _buildRiskHeader(state.globalRiskLevel),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _buildSensorPanel(state.sensorData),
                    ),
                    Expanded(
                      flex: 2,
                      child: _buildAlertPipeline(state.activeAlerts),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRiskHeader(AlertLevel level) {
    Color color;
    String label;
    switch (level) {
      case AlertLevel.normal: color = Colors.green; label = "SISTEMA NOMINAL"; break;
      case AlertLevel.monitoring: color = Colors.blue; label = "MONITOREO ACTIVO"; break;
      case AlertLevel.warning: color = Colors.yellow; label = "ADVERTENCIA DE PATRÓN"; break;
      case AlertLevel.danger: color = Colors.orange; label = "ESTADO DE PELIGRO"; break;
      case AlertLevel.critical: color = Colors.red; label = "EMERGENCIA CRÍTICA"; break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        border: Border.symmetric(horizontal: BorderSide(color: color.withOpacity(0.3))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.gpp_maybe, color: color),
              const SizedBox(width: 10),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
            ],
          ),
          Text(DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now()), 
            style: const TextStyle(fontSize: 12, color: Colors.white38, fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _buildSensorPanel(Map<SensorType, List<SensorReading>> data) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sensorGroup('SISMÓGRAFOS (Mw)', data[SensorType.seismic]!, Icons.waves, Colors.orangeAccent),
        const SizedBox(height: 20),
        _sensorGroup('ESTACIONES METEOROLÓGICAS (km/h)', data[SensorType.weather]!, Icons.air, Colors.blueAccent),
        const SizedBox(height: 20),
        _sensorGroup('NIVELES DE RÍOS (m)', data[SensorType.riverLevel]!, Icons.water, Colors.cyanAccent),
      ],
    );
  }

  Widget _sensorGroup(String title, List<SensorReading> readings, IconData icon, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white60)),
            ],
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 2.2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: readings.length,
          itemBuilder: (context, index) {
            final s = readings[index];
            return Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.zone, 
                      style: const TextStyle(fontSize: 9, color: Colors.white38),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Text(s.value.toStringAsFixed(1), 
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                          const SizedBox(width: 4),
                          Text(s.unit, style: TextStyle(fontSize: 9, color: color)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAlertPipeline(List<AlertNotification> alerts) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F141A),
        border: Border(left: BorderSide(color: Colors.white10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('PIPELINE DE ESCALADA', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.redAccent)),
          ),
          Expanded(
            child: alerts.isEmpty 
              ? const Center(child: Text('Esperando datos convergentes...', style: TextStyle(color: Colors.white10)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: alerts.length,
                  itemBuilder: (context, index) {
                    final alert = alerts[index];
                    return _buildAlertCard(alert);
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard(AlertNotification alert) {
    Color levelColor;
    switch (alert.level) {
      case AlertLevel.monitoring: levelColor = Colors.blue; break;
      case AlertLevel.warning: levelColor = Colors.yellow; break;
      case AlertLevel.danger: levelColor = Colors.orange; break;
      case AlertLevel.critical: levelColor = Colors.red; break;
      default: levelColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: levelColor.withOpacity(0.05),
        border: Border(left: BorderSide(color: levelColor, width: 4)),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(alert.title, 
                  style: TextStyle(color: levelColor, fontWeight: FontWeight.bold, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(DateFormat('HH:mm').format(alert.timestamp), 
                style: const TextStyle(fontSize: 9, color: Colors.white24)),
            ],
          ),
          const SizedBox(height: 6),
          Text(alert.message, 
            style: const TextStyle(fontSize: 12, color: Colors.white70),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          const Text('DESTINATARIOS:', style: TextStyle(fontSize: 8, color: Colors.white30, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: alert.recipients.map((r) => Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(r, style: const TextStyle(fontSize: 8, color: Colors.white54)),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 16),
          Text('ERROR EN EL STREAM: $error', style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => setState(() {}),
            child: const Text('REINICIAR MONITOR'),
          ),
        ],
      ),
    );
  }
}
