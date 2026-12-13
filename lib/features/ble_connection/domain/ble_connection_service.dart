abstract interface class BleConnectionService {
  Stream<String>? discoveredSensors;

  Future<bool> startDiscoveringHeartRateSensors();

  Future<String> stopDiscoveringHeartRateSensors();

  bool connect();

  bool disconnect();
}
