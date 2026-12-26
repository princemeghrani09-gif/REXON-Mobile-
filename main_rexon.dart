import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'rexon_dashboard.dart';
import 'rexon_dialog.dart';

final dialogs = RexonDialogController(
  config: const RexonDialogConfig(brand: 'REXON MOBILE'),
);

final vehicle = RexonVehicleController();

void main() => runApp(const RexonOverlayApp());

class RexonOverlayApp extends StatelessWidget {
  const RexonOverlayApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        color: Colors.transparent, // the game shows through
        theme: ThemeData(fontFamily: 'RexonSans', brightness: Brightness.dark, scaffoldBackgroundColor: Colors.transparent),
        home: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          body: Stack(children: [
            // Test panel: only in debug builds on a normal phone, never shipped in the game.
            if (kDebugMode && const bool.fromEnvironment('REXON_DEMO')) const _DemoBar(),
            RexonDashboardHost(controller: vehicle), // scale: 1.3 = bigger touch targets
            RexonDialogHost(controller: dialogs), // keep last: dialogs sit above the dashboard
          ]),
        ),
      );
}

class _DemoBar extends StatelessWidget {
  const _DemoBar();

  static const _samples = <String, RexonDialogData>{
    'msgbox': RexonDialogData(
        id: 1, style: DialogStyle.msgbox, title: 'Welcome', btn1: 'OK', btn2: 'Cancel',
        text: '{FFC62E}REXON{FFFFFF} MOBILE\nHello player! This is a {FF0000}red{FFFFFF} and {0000FF}dark blue{FFFFFF} text.'),
    'error': RexonDialogData(
        id: 2, style: DialogStyle.msgbox, title: 'Error', btn1: 'Close', text: 'You do not have enough money.'),
    'danger': RexonDialogData(
        id: 3, style: DialogStyle.msgbox, title: 'Delete character', btn1: 'Delete', btn2: 'Cancel',
        text: 'This cannot be undone.'),
    'input': RexonDialogData(id: 4, style: DialogStyle.input, title: 'Transfer', btn1: 'Send', btn2: 'Cancel', text: 'Enter the amount:'),
    'password': RexonDialogData(id: 5, style: DialogStyle.password, title: 'Login', btn1: 'Login', btn2: 'Quit', text: 'Enter your password:'),
    'list': RexonDialogData(
        id: 6, style: DialogStyle.list, title: 'Choose skin', btn1: 'Select', btn2: 'Cancel',
        text: 'Police officer\n{3DDC97}Doctor\nTaxi driver\nBuilder'),
    'tablist': RexonDialogData(
        id: 7, style: DialogStyle.tablistHeaders, title: 'Players', btn1: 'Select', btn2: 'Close',
        text: 'Name\tLevel\tPing\nAlex_Stone\t24\t58\n{FF5D63}Jon_Reed\t3\t120\nMaria_Lopez\t17\t45'),
  };

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Wrap(spacing: 6, children: [
          for (final e in _samples.entries)
            ElevatedButton(onPressed: () => dialogs.show(e.value), child: Text(e.key)),
          ElevatedButton(
              onPressed: () {
                vehicle.apply({'speed': 0, 'fuel': 40, 'health': 100, 'mileage': 0});
                vehicle.setVisible(true);
              },
              child: const Text('car')),
          ElevatedButton(
              onPressed: () => vehicle.apply({'speed': (vehicle.speed + 35) % 260, 'engine': true}),
              child: const Text('speed+')),
          ElevatedButton(
              onPressed: () => vehicle.apply({'leftSignal': !vehicle.leftSignal}), child: const Text('left')),
          ElevatedButton(
              onPressed: () => vehicle.apply({'lights': !vehicle.lights, 'locked': !vehicle.locked}),
              child: const Text('lights+lock')),
        ]),
      );
}
