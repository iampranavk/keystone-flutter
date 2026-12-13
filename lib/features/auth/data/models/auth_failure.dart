class AuthFailure implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'AuthFailure: $message';
}
