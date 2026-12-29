import 'package:drift/drift.dart';
import 'package:drift/web.dart';

QueryExecutor openAppConnection() {
  return WebDatabase('cricpulse_offline_db');
}
