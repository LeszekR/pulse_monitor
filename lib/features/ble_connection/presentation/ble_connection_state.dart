import 'package:equatable/equatable.dart';
import 'package:pulse_monitor/core/navigation/navigation_command.dart';

class BleConnectionState extends Equatable {
  final bool isConnected;
  final Map<String, String> discoveredSensors;
  final String? connectedSensor;
  final NavigationCommand? navCommand;

  const BleConnectionState({
    this.isConnected = false,
    this.connectedSensor,
    this.discoveredSensors = const {},
    this.navCommand,
  });

  BleConnectionState copyWith({
    bool? isConnected,
    Map<String, String>? discoveredSensors,
    String? connectedSensor,
    NavigationCommand? navCommand,
  }) {
    return BleConnectionState(
      isConnected: isConnected ?? this.isConnected,
      discoveredSensors: discoveredSensors ?? this.discoveredSensors,
      connectedSensor: connectedSensor ?? this.connectedSensor,
      navCommand: navCommand ?? this.navCommand,
    );
  }

  @override
  List<Object?> get props => [
    isConnected,
    discoveredSensors,
    connectedSensor,
    navCommand,
  ];
}