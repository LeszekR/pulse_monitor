import 'package:flutter/services.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service_exception.dart';

class BleConnectionServiceImpl implements BleConnectionService {
  static const platformException = 'platform exception';
  static const otherException = 'other exception';
  static const startScanningOk = 'Started scanning for BLE sensors';
  static const startScanningFailed = 'Failed to start scanning for BLE sensors';
  static const stopScanningOk = 'Stopped scanning for BLE sensors';
  static const stopScanningFailed = 'Failed to stop scanning for BLE sensors';

  static const MethodChannel bleConnectionChannel = MethodChannel('zarzur.pulsemonitor.ble_connection_channel');
  static const EventChannel bleScanEventChannel = EventChannel('zarzur.pulsemonitor.ble_scan_event_channel');

  @override
  Stream<String>? discoveredSensors;

  // TU PRZERWAŁEM - build platform channels (read, implement with ai)r

  @override
  Future<void> startDiscoveringHeartRateSensors() async {
    try {
      await bleConnectionChannel.invokeMethod('startScan');
      discoveredSensors = bleScanEventChannel.receiveBroadcastStream().cast<String>();
    } on PlatformException catch (e) {
      throw BleConnectionServiceException('Start scanning $platformException: ${e.toString()}');
    } catch (e) {
      throw BleConnectionServiceException('Start scanning $otherException: ${e.toString()}');
    }
  }

  @override
  Future<String> stopDiscoveringHeartRateSensors() async {
    try {
      await bleConnectionChannel.invokeMethod('stopScan');
      return stopScanningOk;
    } on PlatformException catch (e) {
      throw BleConnectionServiceException('$stopScanningFailed - $platformException: ${e.toString()}');
    } catch (e) {
      throw BleConnectionServiceException('$stopScanningFailed - $otherException: ${e.toString()}');
    }
  }

  @override
  bool connect() {
    // TODO: implement connect
    throw UnimplementedError();
  }

  @override
  bool disconnect() {
    // TODO: implement disconnect
    throw UnimplementedError();
  }
}
