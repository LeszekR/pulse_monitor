import 'dart:async';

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

  static const MethodChannel bleConnectionChannel = MethodChannel('zarzur.pulsemonitor.ble_method_channel');
  static const EventChannel bleScanEventChannel = EventChannel('zarzur.pulsemonitor.ble_scan_event_channel');

  @override
  Stream<String>? discoveredSensors;

  // TU PRZERWAŁEM - build platform channels (read, implement with ai)r

  @override
  Future<void> startDiscoveringHeartRateSensors() async {
    final ready = Completer<void>();
    late final StreamSubscription<dynamic> subscription;

    final results = StreamController<String>(onCancel: () => subscription.cancel());

    subscription = bleScanEventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map && event['type'] == 'ready') {
          if (!ready.isCompleted) ready.complete();
        } else if (event is String) {
          results.add(event);
        }
      },
      onError: (Object error, StackTrace stack) {
        if (ready.isCompleted) {
          results.addError(error, stack);
        } else {
          ready.completeError(error, stack);
        }
      },
      onDone: () {
        if (!ready.isCompleted) {
          ready.completeError(const BleConnectionServiceException('Scan event channel closed'));
        }
        unawaited(results.close());
      },
    );

    bool isStarted = false;
    try {
      await ready.future.timeout(const Duration(seconds: 5));

      final accepted = await bleConnectionChannel.invokeMethod<bool>('startScan');
      if (accepted != true) {
        throw const BleConnectionServiceException('Failed to start BLE scan');
      }
      discoveredSensors = results.stream;
      isStarted = true;
    } on PlatformException catch (e) {
      throw BleConnectionServiceException('Start scanning $platformException: ${e.toString()}');
    } on BleConnectionServiceException {
      rethrow;
    } catch (e) {
      throw BleConnectionServiceException('Start scanning $otherException: ${e.toString()}');
    } finally {
      if(!isStarted) {
        await subscription.cancel();
        unawaited(results.close());
      }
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
