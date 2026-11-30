class OfflineSalesCacheStatus {
  const OfflineSalesCacheStatus({
    required this.isReady,
    this.lastUpdatedAt,
  });

  final bool isReady;
  final DateTime? lastUpdatedAt;
}

abstract interface class OfflineSalesCacheStatusProvider {
  Future<OfflineSalesCacheStatus> getOfflineSalesCacheStatus();
}
