class FundDataException implements Exception {
  FundDataException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// 兼容旧命名
typedef FundApiException = FundDataException;
