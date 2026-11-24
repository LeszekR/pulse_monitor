import 'package:flutter/material.dart';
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

  // button: toggle start discovering devices / stop discovering
  // ListView: available devices
  // device sliver _onTap() => toggle connect / disconnect device

  @override
  Widget build(BuildContext context) {
    final BleConnectionBloc bloc = context.read<BleConnectionBloc>();

    // TODO add scroll controller and save the offset in state

    return BlocConsumer<BleConnectionBloc, BleConnectionState>(
      listenWhen: (previous, current) => previous.navCommand != current.navCommand,
      listener: (context, state) => navigator.go(context, state.navCommand),

      builder: (BuildContext context, Object? state) {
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
                    text: txt.get.button_discover_sensors,
                    onPressed: () => _discoverSensors(bloc),
                  ),
                  SizedBox(height: 40),
                  Expanded(
                    child: ListView.builder(
                      itemCount: 3,
                      padding: EdgeInsets.all(10),
                      itemBuilder: _deviceSliverBuilder,
                      // TU PRZERWAŁEM - finish building the view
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

  Widget _deviceSliverBuilder(BuildContext context, int index) {
    return Container(
      height: 100,
      decoration: BoxDecoration(color: Colors.green),
      margin: EdgeInsets.only(left: 0.0, top: 0.0, right: 0.0, bottom: 10.0),
    );
  }

  void _showLimits(BleConnectionBloc bloc) {
    bloc.add(ShowLimitsViewEvent());
  }

  void _discoverSensors(BleConnectionBloc bloc) {
    bloc.add(DiscoverSensorsEvent());
  }
}
