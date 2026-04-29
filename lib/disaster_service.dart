import 'dart:async';
import 'dart:math';

enum SensorType { seismic, weather, riverLevel }

enum AlertLevel { normal, monitoring, warning, danger, critical }

class SensorReading {
  final String id;
  final SensorType type;
  final double value;
  final String unit;
  final String zone;
  final DateTime timestamp;

  SensorReading({
    required this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.zone,
    required this.timestamp,
  });
}

class AlertNotification {
  final String title;
  final String message;
  final AlertLevel level;
  final List<String> recipients;
  final DateTime timestamp;

  AlertNotification({
    required this.title,
    required this.message,
    required this.level,
    required this.recipients,
    required this.timestamp,
  });
}

class DisasterSystemState {
  final Map<SensorType, List<SensorReading>> sensorData;
  final List<AlertNotification> activeAlerts;
  final AlertLevel globalRiskLevel;

  DisasterSystemState({
    required this.sensorData,
    required this.activeAlerts,
    required this.globalRiskLevel,
  });
}

class DisasterMonitoringService {
  final StreamController<DisasterSystemState> _monitoringController = 
      StreamController<DisasterSystemState>.broadcast();

  Timer? _simulationTimer;
  final Random _random = Random();

  final Map<SensorType, List<SensorReading>> _currentReadings = {
    SensorType.seismic: [],
    SensorType.weather: [],
    SensorType.riverLevel: [],
  };
  final List<AlertNotification> _notifications = [];
  AlertLevel _globalLevel = AlertLevel.normal;

  Stream<DisasterSystemState> get monitoringStream => _monitoringController.stream;

  void startMonitoring() {
    _simulationTimer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      _simulateSensorNetwork();
      _analyzePatterns();
      _emitUpdate();
    });
  }

  void _simulateSensorNetwork() {
    final zones = ['Norte', 'Sur', 'Centro', 'Costera'];
    
    for (var zone in zones) {
      _updateSensor(SensorType.seismic, 'S-${zone[0]}', zone, 0.5 + _random.nextDouble() * 2.0, 'Mw');
      _updateSensor(SensorType.weather, 'W-${zone[0]}', zone, 10 + _random.nextDouble() * 40, 'km/h');
      _updateSensor(SensorType.riverLevel, 'R-${zone[0]}', zone, 1 + _random.nextDouble() * 3, 'm');
    }
  }

  void _updateSensor(SensorType type, String id, String zone, double baseValue, String unit) {
    final list = _currentReadings[type]!;
    final index = list.indexWhere((s) => s.id == id);
    
    double newValue = baseValue;
    if (index != -1) {
      newValue = list[index].value + (_random.nextDouble() - 0.45) * 1.5;
    }

    final reading = SensorReading(
      id: id,
      type: type,
      value: newValue.clamp(0.0, 300.0),
      unit: unit,
      zone: zone,
      timestamp: DateTime.now(),
    );

    if (index != -1) {
      list[index] = reading;
    } else {
      list.add(reading);
    }
  }

  void _analyzePatterns() {
    final maxSeismic = _currentReadings[SensorType.seismic]!.map((e) => e.value).reduce(max);
    final maxWind = _currentReadings[SensorType.weather]!.map((e) => e.value).reduce(max);
    final maxRiver = _currentReadings[SensorType.riverLevel]!.map((e) => e.value).reduce(max);

    AlertLevel newLevel = AlertLevel.normal;
    if (maxSeismic > 7.0 || maxWind > 180 || maxRiver > 10) {
      newLevel = AlertLevel.critical;
    } else if (maxSeismic > 5.5 || maxWind > 120 || maxRiver > 7) {
      newLevel = AlertLevel.danger;
    } else if (maxSeismic > 4.0 || maxWind > 80 || maxRiver > 5) {
      newLevel = AlertLevel.warning;
    } else if (maxSeismic > 2.5 || maxWind > 50) {
      newLevel = AlertLevel.monitoring;
    }

    if (newLevel != _globalLevel) {
      _globalLevel = newLevel;
      _triggerPipeline(newLevel);
    }
  }

  void _triggerPipeline(AlertLevel level) {
    if (level == AlertLevel.normal) return;

    List<String> recipients = ['Centro de Monitoreo'];
    String title = "Escalada de Alerta: ${level.name.toUpperCase()}";
    String message = "";

    switch (level) {
      case AlertLevel.monitoring:
        message = "Patrones inusuales detectados. Iniciando vigilancia 24/7.";
        recipients.add('Autoridades Locales');
        break;
      case AlertLevel.warning:
        message = "Riesgo moderado. Preparar protocolos de evacuación preventiva.";
        recipients.addAll(['Autoridades Locales', 'Defensa Civil']);
        break;
      case AlertLevel.danger:
        message = "Riesgo alto. Notificando a medios de comunicación masivos.";
        recipients.addAll(['Defensa Civil', 'Medios de Comunicación']);
        break;
      case AlertLevel.critical:
        message = "PELIGRO INMINENTE. Alerta enviada a todos los ciudadanos vía SMS y Sirenas.";
        recipients.addAll(['Medios de Comunicación', 'Ciudadanos (Zonas Afectadas)']);
        break;
      default: break;
    }

    final alert = AlertNotification(
      title: title,
      message: message,
      level: level,
      recipients: recipients,
      timestamp: DateTime.now(),
    );

    _notifications.insert(0, alert);
    if (_notifications.length > 15) _notifications.removeLast();
  }

  void _emitUpdate() {
    if (!_monitoringController.isClosed) {
      _monitoringController.add(DisasterSystemState(
        sensorData: Map.from(_currentReadings),
        activeAlerts: List.from(_notifications),
        globalRiskLevel: _globalLevel,
      ));
    }
  }

  void triggerManualEmergency() {
    for (var list in _currentReadings.values) {
      for (int i = 0; i < list.length; i++) {
        final s = list[i];
        list[i] = SensorReading(
          id: s.id, type: s.type, zone: s.zone, unit: s.unit, timestamp: DateTime.now(),
          value: s.value * 2.5,
        );
      }
    }
  }

  void stopMonitoring() {
    _simulationTimer?.cancel();
    _monitoringController.close();
  }
}
