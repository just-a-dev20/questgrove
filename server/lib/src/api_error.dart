class ApiError implements Exception {
  const ApiError(this.status, this.code);
  final int status;
  final String code;
}
