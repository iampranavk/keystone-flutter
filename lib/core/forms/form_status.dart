enum FormStatus {
  initial,
  submitting,
  success,
  failure;

  bool get isSubmitting => this == submitting;
}
