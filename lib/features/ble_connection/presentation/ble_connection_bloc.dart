import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pulse_monitor/core/navigation/app_nav_commands.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service.dart';
import 'package:pulse_monitor/features/ble_connection/domain/ble_connection_service_exception.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_event.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_state.dart';

class BleConnectionBloc extends Bloc<BleConnectionEvent, BleConnectionState> {
  final BleConnectionService bleConnectionService;
  StreamIterator<String>? _scanResults;
  bool _isStartingScan = false;
  bool _isStoppingScan = false;

  BleConnectionBloc(this.bleConnectionService) : super(const BleConnectionState()) {
    on<StartScanningForSensorsEvent>(_startDiscoverHeartRateSensors);
    on<StopScanningForSensorsEvent>(_stopDiscoveringHeartRateSensors);
    on<ConnectSensorEvent>(_connectHeartRateSensor);
    on<ShowLimitsViewEvent>(_showLimitsView);
  }

  Future<void> _startDiscoverHeartRateSensors(
    StartScanningForSensorsEvent event,
    Emitter<BleConnectionState> emit,
  ) async {
    if (_isStartingScan || _isStoppingScan || state.isScanning) return;
    _isStartingScan = true;

    emit(state.copyWith(isScanning: true));

    try {
      bool isScanStarted = await bleConnectionService.startDiscoveringHeartRateSensors();
      if (!isScanStarted) return;
      //
    } on BleConnectionServiceException catch (e) {
      emit(state.copyWith(isScanning: false, navCommand: NavErrorDialog(e)));
      return;
    } on Exception catch (e) {
      emit(state.copyWith(isScanning: false, navCommand: NavErrorDialog(e)));
      return;
      //
    } finally {
      _isStartingScan = false;
    }

    if (emit.isDone || isClosed) return;

    final results = StreamIterator(bleConnectionService.discoveredSensors!);
    _scanResults = results;

    try {
      while (await results.moveNext()) {
        final result = results.current;
        if (result == 'SCAN_STOPPED' || result == 'SCAN_FINISHED') {
          emit(state.copyWith(isScanning: false));
          break;
        }

        final fields = result.split('|');
        if (fields.length < 4 || fields.first != 'DEVICE_FOUND') continue;

        emit(state.copyWith(discoveredSensors: {...state.discoveredSensors, fields[2]: fields[3]}));
      }
    } catch (e) {
      if (!emit.isDone) {
        emit(state.copyWith(navCommand: NavErrorDialog(BleConnectionServiceException(e.toString()))));
      }
    } finally {
      await results.cancel();
      if (identical(_scanResults, results)) {
        _scanResults = null;
        if (!emit.isDone) emit(state.copyWith(isScanning: false));
      }
    }
  }

  Future<void> _stopDiscoveringHeartRateSensors(
    StopScanningForSensorsEvent event,
    Emitter<BleConnectionState> emit,
  ) async {
    if (!state.isScanning || _isStoppingScan) return;
    _isStoppingScan = true;

    try {
      await bleConnectionService.stopDiscoveringHeartRateSensors();
      final results = _scanResults;
      _scanResults = null;
      await results?.cancel();
    } on BleConnectionServiceException catch (e) {
      emit(state.copyWith(navCommand: NavErrorDialog(e)));
    } finally {
      _isStoppingScan = false;
      emit(state.copyWith(isScanning: false));
    }
  }

  @override
  Future<void> close() async {
    await _scanResults?.cancel();
    await super.close();
  }

  Future<void> _connectHeartRateSensor(ConnectSensorEvent event, Emitter<BleConnectionState> emit) async {
    // final String deviceName = await bleConnectionService.startDiscoveringHeartRateSensors();
    // String deviceNameToShow = '';
    // if (deviceName.contains(bleConnectionServiceImpl.platformException)) {
    //   deviceNameToShow = 'Platform exception';
    // } else if (deviceName.contains(bleConnectionServiceImpl.otherException)) {
    //   deviceNameToShow = 'Other exception';
    // }
    // emit(state.copyWith(connectedBleSensor: deviceNameToShow));
  }

  void _disconnectHeartRateSensor(DisconnectSensorEvent event, Emitter<BleConnectionState> emit) {}

  void _showLimitsView(ShowLimitsViewEvent event, Emitter<BleConnectionState> emit) {
    // TODO stop scanning for ble devices here
    emit(state.copyWith(navCommand: NavLimits()));
  }
}
