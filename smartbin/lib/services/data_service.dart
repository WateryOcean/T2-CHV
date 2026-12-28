import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

class DataService {
  final DatabaseReference _iotRef;

  DataService._(this._iotRef);

  factory DataService() {
    final db = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL,
    );
    // P12: setiap akun kelompok membaca/menulis node miliknya sendiri: /iot/<uid>
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return DataService._(db.ref('iot/$uid'));
  }

  Stream<DatabaseEvent> get iotStream => _iotRef.onValue;

  Future<void> setLed(bool on) => _iotRef.child('led').set(on ? 'ON' : 'OFF');
}
