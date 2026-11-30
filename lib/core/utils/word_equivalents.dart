import 'package:intl/intl.dart';

enum WordUnit {
  words('Words read', null),
  readingTime('Reading time', null),
  novels('Novels (~80k)', 80000),
  lotr('Lord of the Rings', 481000),
  harryPotter('Harry Potter series', 1084170);

  new(this.dashboardTitle, this._benchmarkWords);

  final String dashboardTitle;
  final int? _benchmarkWords;

  static final _decimalFormat = NumberFormat.decimalPattern();
  static final _compactFormat = NumberFormat.compact();

  WordUnit get next => WordUnit.values[(index + 1) % WordUnit.values.length];

  String formatStatValue(int wordCount) => switch (this) {
    words => _decimalFormat.format(wordCount),
    readingTime => _formatDuration(wordCount),
    novels => _formatMultiple(wordCount / _benchmarkWords!),
    lotr || harryPotter => '${_formatMultiple(wordCount / _benchmarkWords!)}×',
  };

  String formatStatDelta(int deltaWords) => switch (this) {
    words => _decimalFormat.format(deltaWords),
    readingTime => _formatDuration(deltaWords),
    novels => '${_formatMultiple(deltaWords / _benchmarkWords!)} novels',
    lotr || harryPotter => '${_formatMultiple(deltaWords / _benchmarkWords!)}×',
  };

  String formatCompactInline(int wordCount) => switch (this) {
    words => '${_compactFormat.format(wordCount)} words',
    readingTime => '${_formatDuration(wordCount)} read',
    novels => _formatNovelsInline(wordCount),
    lotr => '${_formatMultiple(wordCount / _benchmarkWords!)}× LotR',
    harryPotter => '${_formatMultiple(wordCount / _benchmarkWords!)}× Harry Potter',
  };

  static String _formatNovelsInline(int wordCount) {
    final count = _formatMultiple(wordCount / novels._benchmarkWords!);
    return count == '1' ? '1 novel' : '$count novels';
  }

  static String _formatDuration(int wordCount) {
    if (wordCount <= 0) return '0m';
    final minutes = (wordCount / 250).round();
    if (minutes < 1) return '<1m';
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    if (hours >= 100 || remaining == 0) return '${_decimalFormat.format(hours)}h';
    return '${hours}h ${remaining}m';
  }

  static String _formatMultiple(double ratio) {
    if (ratio <= 0) return '0';
    if (ratio < 0.005) return '<0.01';
    if (ratio < 0.1) return ratio.toStringAsFixed(2);
    if (ratio < 100) {
      final formatted = ratio.toStringAsFixed(1);
      return formatted.endsWith('.0') ? formatted.substring(0, formatted.length - 2) : formatted;
    }
    return _decimalFormat.format(ratio.round());
  }
}
