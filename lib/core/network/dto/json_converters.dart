DateTime dateTimeFromJson(String value) => DateTime.parse(value).toLocal();

DateTime? nullableDateTimeFromJson(String? value) =>
    value == null ? null : DateTime.parse(value).toLocal();

String dateTimeToJson(DateTime value) => value.toUtc().toIso8601String();

String? nullableDateTimeToJson(DateTime? value) => value?.toUtc().toIso8601String();
