import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import '../firebase_options.dart';

class DataService {
  final DatabaseReference _iotRef;

  DataService._(this._iotRef);

  factory DataService() {
    final db = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL,
    );
    return DataService._(db.ref('iot/t2-chv'));
  }

  Stream<DatabaseEvent> get iotStream => _iotRef.onValue;

  /// true = HOLD-OPEN (tutup dibuka paksa dari jauh)
  /// false = AUTO (kembali ke mode sensor otomatis)
  Future<void> setKontrolBuka(bool buka) =>
      _iotRef.child('kontrol/buka').set(buka);
}