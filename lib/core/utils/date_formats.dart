import 'package:intl/intl.dart';

String formatDay(DateTime date) => DateFormat.yMMMd().format(date.toLocal());

String formatDayTime(DateTime date) => DateFormat.yMMMd().add_jm().format(date.toLocal());
