import 'package:material_ui/material_ui.dart';

Widget testPopScope() {
  return PopScope(
    canPop: false,
    onPopInvokedWithResult: (bool didPop, dynamic result) {},
    child: const SizedBox(),
  );
}

