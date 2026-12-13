/// Core service categories defined in the FYP proposal.
enum ServiceCategory {
  plumber('plumber', 'Plumber'),
  electrician('electrician', 'Electrician'),
  acTechnician('ac', 'AC'),
  cleaning('cleaning', 'Cleaning'),
  carpenter('carpenter', 'Carpenter');

  const ServiceCategory(this.wireName, this.displayLabel);

  final String wireName;
  final String displayLabel;

  static ServiceCategory fromWireName(String raw) {
    return ServiceCategory.values.firstWhere(
      (category) => category.wireName == raw,
      orElse: () => ServiceCategory.plumber,
    );
  }
}
