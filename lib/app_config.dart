import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static Duration get listenerReadyTimeout => Duration(
    milliseconds: dotenv.getInt('LISTENER_READY_TIMEOUT_MS'),
  );

  static Duration get scanTimeout => Duration(
    milliseconds: dotenv.getInt('SCAN_TIMEOUT_MS'),
  );}