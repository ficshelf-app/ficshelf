import 'package:material_ui/material_ui.dart';

double _windowWidth(BuildContext context) => MediaQuery.sizeOf(context).width;

bool showsRail(BuildContext context) => _windowWidth(context) >= 600;

bool isWide(BuildContext context) => _windowWidth(context) >= 840;

bool railExpanded(BuildContext context) => _windowWidth(context) >= 1200;
