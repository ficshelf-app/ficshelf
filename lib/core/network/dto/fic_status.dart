enum FicStatus {
  ongoing('ongoing', 'Ongoing'),
  complete('complete', 'Complete');

  final String value;
  final String label;
  const FicStatus(this.value, this.label);

  static FicStatus fromValue(String? value) {
    return FicStatus.values.firstWhere((e) => e.value == value, orElse: () => .complete);
  }

  @override
  String toString() => value;
}
