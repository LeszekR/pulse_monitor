import 'dart:async';

import 'package:flutter/services.dart';
import 'package:pulse_monitor/app_config.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service_exception.dart';

class BleConnectionServiceImpl implements BleConnectionService {
  static const platformException = 'platform exception';
  static const otherException = 'other exception';
  static const startScanningOk = 'Started scanning for BLE sensors';
  static const startScanningFailed = 'Failed to start scanning for BLE sensors';
  static const stopScanningOk = 'Stopped scanning for BLE sensors';
  static const stopScanningFailed = 'Failed to stop scanning for BLE sensors';
  static const scanEventChannelClosed = 'Scan event channel closed';
  static const startScanningTimedOut = 'Start scanning timed out';
  static const unknownEventType = 'Unknown BLE scan event type';

  static const startScanMethodName = 'startScan';
  static const stopScanMethodName = 'stopScan';
  static const methodChannelId = 'zarzur.pulsemonitor.ble_method_channel';
  static const eventChannelId = 'zarzur.pulsemonitor.ble_scan_event_channel';

  final MethodChannel bleMethodChannel = MethodChannel(methodChannelId);
  final EventChannel bleScanEventChannel = EventChannel(eventChannelId);
  Completer<void>? _abortScan;

  @override
  Stream<String>? discoveredSensors;

  @override
  Future<bool> startDiscoveringHeartRateSensors() async {
    if (_abortScan != null) return false;
    _abortScan = Completer<void>();

    final pluginListenerAttached = Completer<void>();
    late final StreamSubscription<dynamic> subscription;
    final results = StreamController<String>(onCancel: () => subscription.cancel());

    subscription = bleScanEventChannel.receiveBroadcastStream().listen(
      (event) {
        //
        if (event is Map && event['type'] == 'ready') {
          if (!pluginListenerAttached.isCompleted) {
            pluginListenerAttached.complete();
          }
        }
        //
        else if (event is String) {
          results.add(event);
        }
        //
        else {
          final error = const BleConnectionServiceException(unknownEventType);
          if (!pluginListenerAttached.isCompleted) {
            pluginListenerAttached.completeError(error);
          } else {
            results.addError(error);
          }
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!pluginListenerAttached.isCompleted) {
          pluginListenerAttached.completeError(error, stack);
        } else {
          results.addError(error, stack);
        }
      },
      onDone: () {
        if (!pluginListenerAttached.isCompleted) {
          pluginListenerAttached.completeError(const BleConnectionServiceException(scanEventChannelClosed));
        }
        unawaited(results.close());
      },
    );

    bool isStarted = false;
    try {
      await Future.any([
        _abortScan!.future,
        pluginListenerAttached.future
      ]).timeout(AppConfig.listenerReadyTimeout);

      if (_abortScan!.isCompleted) return false;

      bool? accepted = await bleMethodChannel.invokeMethod<bool>(startScanMethodName);

      if (_abortScan!.isCompleted) return false;
      if (accepted != true) {
        throw const BleConnectionServiceException(startScanningFailed);
      }
      discoveredSensors = results.stream;
      isStarted = true;

    } on PlatformException catch (e) {
      throw BleConnectionServiceException('Start scanning $platformException: ${e.toString()}');
    } on BleConnectionServiceException {
      rethrow;
    } on TimeoutException {
      throw BleConnectionServiceException(startScanningTimedOut);
    } catch (e) {
      throw BleConnectionServiceException('Start scanning $otherException: ${e.toString()}');
    } finally {
      _abortScan = null;
      if (!isStarted) {
        await subscription.cancel();
        unawaited(results.close());
      }
    }
    return true;
  }

  @override
  Future<String> stopDiscoveringHeartRateSensors() async {
    try {
      if (_abortScan != null && !_abortScan!.isCompleted) {
        _abortScan!.complete();
      }

      final isStopped = await bleMethodChannel.invokeMethod(stopScanMethodName);

      if (isStopped != true) {
        throw BleConnectionServiceException(stopScanningFailed);
      }
      return stopScanningOk;
    } on PlatformException catch (e) {
      throw BleConnectionServiceException('$stopScanningFailed - $platformException: ${e.toString()}');
    } on BleConnectionServiceException {
      rethrow;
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
