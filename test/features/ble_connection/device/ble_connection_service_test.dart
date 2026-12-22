import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_monitor/features/ble_connection/device/ble_connection_service_impl.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service_exception.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_bloc.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_event.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var deviceString = 'DEVICE_FOUND|NOT_PAIRED|Polar H10|AA:BB:CC:DD:EE:FF';
  final startScanMethodName = BleConnectionServiceImpl.startScanMethodName;
  final stopScanMethodName = BleConnectionServiceImpl.stopScanMethodName;

  final methodChannel = MethodChannel(BleConnectionServiceImpl.methodChannelId);
  final eventChannel = EventChannel(BleConnectionServiceImpl.eventChannelId);
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late BleConnectionServiceImpl service;

  setUp(() async {
    await dotenv.load(fileName: 'dotenv.test');
    service = BleConnectionServiceImpl();
  });

  test('receives new device', () async {
    // with
    late MockStreamHandlerEventSink eventSink;

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          eventSink = events;
          eventSink.success({'type': 'ready'});
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        eventSink.success(deviceString);
        return true;
      }
      throw MissingPluginException();
    });

    // when
    await service.startDiscoveringHeartRateSensors();

    // then
    expect(await service.discoveredSensors!.first, deviceString);
  });

  test('scan starts only after the event listener signals readiness', () async {
    // with
    bool startScanCalled = false;
    Completer<void> listenerReady = Completer();
    late MockStreamHandlerEventSink eventSink;

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          eventSink = events;
          listenerReady.complete();
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        startScanCalled = true;
        return true;
      }
      throw MissingPluginException();
    });

    // when
    final discoveryFuture = service.startDiscoveringHeartRateSensors();
    await listenerReady.future;

    // then
    expect(startScanCalled, false);

    // when
    eventSink.success({'type': 'ready'});

    // then
    await discoveryFuture;
    expect(startScanCalled, true);
  });

  test('missing readiness times out without starting a scan', () async {
    // with
    bool startScanCalled = false;

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          // intentionally NOT sending listener-attached confirmation = map{'type': 'ready'}
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        startScanCalled = true;
        return true;
      }
      throw MissingPluginException();
    });

    // when then
    await expectLater(service.startDiscoveringHeartRateSensors(), throwsA(isA<BleConnectionServiceException>()));
    expect(startScanCalled, false);
  });

  test('rejected scan startup clears the scanning state', () async {
    // with
    Completer<void> callMethod = Completer();

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          events.success({'type': 'ready'});
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        await callMethod.future;
        return false;
      }
      throw MissingPluginException();
    });

    var bloc = BleConnectionBloc(service);
    addTearDown(bloc.close);

    // then
    expect(bloc.state.isScanning, false);

    // when
    final scanningStarted = bloc.stream.firstWhere((state) => state.isScanning);
    bloc.add(StartScanningForSensorsEvent());
    await scanningStarted;
    // then
    expect(bloc.state.isScanning, true);

    // when
    final scanningStopped = bloc.stream.firstWhere((state) => !state.isScanning);
    callMethod.complete();
    await scanningStopped;
    // then
    expect(bloc.state.isScanning, false);
  });

  test('Immediate onScanFailed reaches Flutter and clears scan state and timeout', () async {
    // with
    Completer<void> ready = Completer();
    late MockStreamHandlerEventSink eventSink;

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) async {
          eventSink = events;
          events.success({'type': 'ready'});
          ready.complete();
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      expect(call.method, startScanMethodName);
      eventSink.error(code: 'SCAN_FAILED', message: 'BLE scan failed');
      return true;
    });

    // when
    await service.startDiscoveringHeartRateSensors();

    // then
    final received = expectLater(
      service.discoveredSensors!,
      emitsInOrder([
        emitsError(isA<PlatformException>().having((error) => error.code, 'code', 'SCAN_FAILED')),
        emitsDone,
      ]),
    );
    eventSink.endOfStream();
    await received;
  });

  test('device events reach the UI during an active scan', () async {
    // with
    late MockStreamHandlerEventSink eventSink;

    final deviceName1 = 'device_1';
    final deviceName2 = 'device_2';
    final deviceAddress1 = 'AA:BB:AA:BB:EE:FF';
    final deviceAddress2 = 'CC:DD:CC:DD:EE:FF';

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          eventSink = events;
          eventSink.success({'type': 'ready'});
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        return true;
      }
      throw MissingPluginException();
    });

    var bloc = BleConnectionBloc(service);
    addTearDown(bloc.close);
    final scanningStarted = bloc.stream.firstWhere((state) => state.isScanning);
    bloc.add(StartScanningForSensorsEvent());
    await scanningStarted;

    // when, then
    final event1 = expectLater(
      bloc.stream,
      emits(
        isA<BleConnectionState>().having((state) => state.discoveredSensors, 'discoveredSensors', {
          deviceName1: deviceAddress1,
        }),
      ),
    );
    eventSink.success('DEVICE_FOUND|UNPAIRED|$deviceName1|$deviceAddress1');
    await event1;

    // when, then
    final event2 = expectLater(
      bloc.stream,
      emits(
        isA<BleConnectionState>().having((state) => state.discoveredSensors, 'discoveredSensors', {
          deviceName1: deviceAddress1,
          deviceName2: deviceAddress2,
        }),
      ),
    );
    eventSink.success('DEVICE_FOUND|UNPAIRED|$deviceName2|$deviceAddress2');
    await event2;
  });

  test('stop during startup prevents a later scan from starting', () async {
    // with
    late MockStreamHandlerEventSink eventSink;
    Completer<void> listenerAttached = Completer();
    bool isScanStarted = false;

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          eventSink = events;
          listenerAttached.complete();
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        isScanStarted = true;
        return true;
      }
      if (call.method == stopScanMethodName) {
        return true;
      }
      throw MissingPluginException();
    });

    // when
    final scanStart = service.startDiscoveringHeartRateSensors();
    await listenerAttached.future;
    expect(isScanStarted, false);
    final scanStop = service.stopDiscoveringHeartRateSensors();
    eventSink.success({'type': 'ready'});

    await scanStart;
    await scanStop;

    // then
    expect(isScanStarted, false);
  });

  test('flutter scan timeout clears the scanning state', () async {
    // with
    final listenerAttached = Completer<void>();
    bool isScanStarted = false;

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          listenerAttached.complete();
          // intentionally NOT sending event({'type': 'ready'}) to trigger start scanning timeout
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        isScanStarted = true;
        return true;
      }
      throw MissingPluginException();
    });

    var bloc = BleConnectionBloc(service);
    addTearDown(bloc.close);

    // when
    final states = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<BleConnectionState>()
              .having((state) => state.isScanning, 'isScanning', true),
          isA<BleConnectionState>()
              .having((state) => state.isScanning, 'isScanning', false)
              .having((state) => state.navCommand, 'navCommand', isNotNull)
        ])
    );

    bloc.add(StartScanningForSensorsEvent());

    // then
    await listenerAttached.future;
    await states;
    expect(isScanStarted, false);
  });

  test('android scan timeout clears the scanning state', () async {
    // with
    late MockStreamHandlerEventSink eventSink;
    final listenerAttached = Completer<void>();
    final scanStarted = Completer<void>();

    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          eventSink = events;
          eventSink.success({'type': 'ready'});
          listenerAttached.complete();
        },
      ),
    );

    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        scanStarted.complete();
        return true;
      }
      throw MissingPluginException();
    });

    var bloc = BleConnectionBloc(service);
    addTearDown(bloc.close);

    // when
    bloc.add(StartScanningForSensorsEvent());
    await scanStarted.future;
    // then
    expect(bloc.state.isScanning, true);

    // when
    eventSink.success("SCAN_STOPPED");
    await Future.delayed(Duration(seconds: 0));
    // then
    expect(bloc.state.isScanning, false);
  });

  test('manual stop clears the scanning state', () async {
    // with
    final isScanStarted = Completer<void>();
    final isScanStopped = Completer<void>();

    messenger.setMockStreamHandler(
        eventChannel,
        MockStreamHandler.inline(onListen: (arguments, events) {
          events.success({'type': 'ready'});
        }));

    messenger.setMockMethodCallHandler(
        methodChannel, (call) async {
      if (call.method == startScanMethodName) {
        isScanStarted.complete();
        return true;
      }
      if (call.method == stopScanMethodName) {
        isScanStopped.complete();
        return true;
      }
      throw MissingPluginException();
    });

    var bloc = BleConnectionBloc(service);
    addTearDown(bloc.close);

    // when
    bloc.add(StartScanningForSensorsEvent());
    await isScanStarted.future;
    // then
    await Future.delayed(Duration(seconds: 0));
    expect(bloc.state.isScanning, true);

    // when
    bloc.add(StopScanningForSensorsEvent());
    await isScanStopped.future;
    //then
    await Future.delayed(Duration(seconds: 0));
    expect(bloc.state.isScanning, false);
  });
}
