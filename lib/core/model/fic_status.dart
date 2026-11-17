enum FicStatus {
  ongoing('ongoing', 'Ongoing'),
  complete('complete', 'Complete');

  new(this.value, this.label);

  final String value;
  final String label;

  static FicStatus fromValue(String? value) {
    return FicStatus.values.firstWhere((e) => e.value == value, orElse: () => .complete);
  }

  @override
  String toString() => value;
}
