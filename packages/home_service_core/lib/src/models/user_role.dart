/// Platform role matching SRS Section 10 & 12.
enum UserRole {
  customer('customer', 'Customer'),
  worker('worker', 'Worker'),
  admin('admin', 'Admin');

  const UserRole(this.wireName, this.displayLabel);

  final String wireName;
  final String displayLabel;

  static UserRole fromWireName(String raw) {
    return UserRole.values.firstWhere(
      (role) => role.wireName == raw,
      orElse: () => UserRole.customer,
    );
  }
}
