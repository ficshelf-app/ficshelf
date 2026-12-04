DateTime dateTimeFromJson(String value) => DateTime.parse(value).toLocal();

String dateTimeToJson(DateTime value) => value.toUtc().toIso8601String();
