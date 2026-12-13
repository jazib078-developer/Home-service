/// Admin CNIC approval lifecycle for workers.
enum VerificationStatus {
  pending('pending', 'Pending Verification'),
  approved('approved', 'CNIC Verified'),
  rejected('rejected', 'Verification Rejected');

  const VerificationStatus(this.wireName, this.displayLabel);

  final String wireName;
  final String displayLabel;

  static VerificationStatus fromWireName(String raw) {
    return VerificationStatus.values.firstWhere(
      (status) => status.wireName == raw,
      orElse: () => VerificationStatus.pending,
    );
  }
}
