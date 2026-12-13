import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pulse_monitor/core/navigation/app_navigator.dart';
import 'package:pulse_monitor/core/ui_localized_texts/app_localizations/txt.dart';
import 'package:pulse_monitor/features/ble_connection/navigation/ble_connection_navigator.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_bloc.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_event.dart';
import 'package:pulse_monitor/features/ble_connection/presentation/ble_connection_state.dart';

import '../../../ui_components/buttons.dart';

class BleConnectionView extends StatelessWidget {
  final Txt txt;
  final BleConnectionNavigator navigator;
  final AppNavigator appNavigator;

  const BleConnectionView({super.key, required this.txt, required this.appNavigator, required this.navigator});

  // device sliver _onTap() => toggle connect / disconnect device

  @override
  Widget build(BuildContext context) {
    final BleConnectionBloc bloc = context.read<BleConnectionBloc>();

    // TODO start scanning for ble devices on opening this screen - is there some lifecycle hook for this?
    // TODO add scroll controller and save the offset in state

    return BlocConsumer<BleConnectionBloc, BleConnectionState>(
      listenWhen: (previous, current) => previous.navCommand != current.navCommand,
      listener: (context, state) => navigator.go(context, state.navCommand),

      builder: (BuildContext context, BleConnectionState state) {
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(top: 10, bottom: 10, left: 10, right: 10),
              child: Column(
                children: [
                  SizedBox(height: 20),
                  Buttons.rectangleButton(
                    context: context,
                    text: txt.get.button_nav_limits,
                    onPressed: () => _showLimits(bloc),
                  ),
                  SizedBox(height: 20),
                  Buttons.rectangleButton(
                    context: context,
                    text: state.isScanning
                        ? txt.get.button_stop_discovering_sensors
                        : txt.get.button_start_discovering_sensors,
                    onPressed: () =>
                        bloc.add(state.isScanning ? StopScanningForSensorsEvent() : StartScanningForSensorsEvent()),
                  ),
                  SizedBox(height: 40),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.all(10),
                      itemCount: state.discoveredSensors.keys.length,
                      itemBuilder: (context, index) => _sensorSliverBuilder(context, state, index),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sensorSliverBuilder(BuildContext context, BleConnectionState state, int index) {
    return Container(
      height: 70,
      decoration: BoxDecoration(border: BoxBorder.fromBorderSide(BorderSide(color: Colors.black))),
      padding: EdgeInsets.all(10),
      margin: EdgeInsets.only(left: 0.0, top: 0.0, right: 0.0, bottom: 10.0),
      child: Text(state.discoveredSensors.keys.toList()[index], style: TextStyle(fontSize: 20)),
      // TODO onTap - connect the sensor
    );
  }

  void _showLimits(BleConnectionBloc bloc) {
    bloc.add(ShowLimitsViewEvent());
  }
}
