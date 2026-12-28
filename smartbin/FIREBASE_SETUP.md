# Firebase Realtime Database Rules & Structure

## Database Structure Rekomendasi

Struktur database yang ideal untuk aplikasi Smart Monitoring:

```json
{
  "iot": {
    "suhu": 28.5,
    "kelembaban": 65.0,
    "ldr": 2048,
    "led": "ON",
    "timestamp": 1702041600000
  },
  "debug": {
    "test": {
      "time": "2025-12-08T12:00:00Z",
      "uid": "Oyn4YUqfApSQd4UkMkB6YLomLj53"
    }
  }
}
```

### Penjelasan Setiap Field:

- **`/iot/suhu`** (float): Nilai suhu dalam °C dari DHT22
- **`/iot/kelembaban`** (float): Nilai kelembaban relatif (%) dari DHT22
- **`/iot/ldr`** (integer): Nilai sensor cahaya (0-4095) dari ADC
- **`/iot/led`** (string): Status LED "ON" atau "OFF"
- **`/iot/timestamp`** (integer): Unix timestamp terakhir update
- **`/debug/test`** (object): Path untuk testing koneksi database

---

## Firebase Realtime Database Rules

### Setup Instructions di Firebase Console:

1. Buka: [Firebase Console](https://console.firebase.google.com)
2. Pilih project: `alstoreid1`
3. Realtime Database → Pilih database
4. Tab: **Rules**
5. Replace semua dengan rule di bawah
6. Klik: **Publish**

### Rule untuk Development (Recommended untuk sekarang):

```json
{
  "rules": {
    "iot": {
      ".read": "auth != null",
      ".write": "auth != null",
      "suhu": { ".read": true, ".write": true },
      "kelembaban": { ".read": true, ".write": true },
      "ldr": { ".read": true, ".write": true },
      "led": { ".read": true, ".write": true },
      "timestamp": { ".read": true, ".write": true }
    },
    "debug": {
      ".read": "auth != null",
      ".write": "auth != null"
    },
    ".read": false,
    ".write": false
  }
}
```

**Penjelasan:**
- `/iot/*`: Readable & writable jika user authenticated (`auth != null`)
  - Ini mengizinkan **ESP32** (anonymous auth) dan **Flutter app** (email/password) untuk read/write
- `/debug/*`: Hanya untuk debugging, accessible untuk authenticated users
- Root `.read` & `.write`: false = mencegah akses path lain

### Rule untuk Production (More Secure):

```json
{
  "rules": {
    "iot": {
      ".read": true,
      ".write": "root.child('iot').child('led').validate(newData.isString())",
      "suhu": { ".read": true, ".write": "root.child('iot').child('suhu').validate(newData.isNumber())" },
      "kelembaban": { ".read": true, ".write": "root.child('iot').child('kelembaban').validate(newData.isNumber())" },
      "ldr": { ".read": true, ".write": "root.child('iot').child('ldr').validate(newData.isNumber())" },
      "led": { 
        ".read": true, 
        ".write": "newData.val() === 'ON' || newData.val() === 'OFF'"
      }
    },
    ".read": false,
    ".write": false
  }
}
```

**Penjelasan:**
- Siapa saja bisa membaca `/iot`
- Hanya allow write nilai spesifik:
  - `suhu`, `kelembaban`, `ldr`: harus number
  - `led`: hanya "ON" atau "OFF" yang valid
- Mencegah XSS dan data invalid

---

## Setup Anonymous Sign-In di Firebase

Untuk ESP32 dapat terkoneksi, enable anonymous auth:

1. Firebase Console → Authentication
2. Sign-in method tab
3. **Anonymous** → Enable → Save
4. Sekarang ESP32 bisa `signInAnonymously()`

---

## Testing Database Connection

### Dari Flutter App:

1. Jalankan app: `flutter run`
2. Login (atau "Continue as Guest")
3. Di Dashboard, scroll ke bawah → lihat "Debug Info"
4. Tekan "Write DB Test" → akan menulis ke `/debug/test`
5. Buka Firebase Console → Realtime Database → Data
6. Cek apakah `/debug/test` sudah ada dengan UID dan timestamp

### Dari ESP32:

1. Buka Arduino IDE → Serial Monitor (baud rate 115200)
2. Lihat output:
   ```
   [Firebase] ✓ Koneksi siap!
   [Firebase] Mengirim data...
     ✓ Suhu dikirim
     ✓ Kelembaban dikirim
     ✓ LDR dikirim
   ```
3. Jika ada error (e.g., "Permission denied"), berarti rules belum benar

### Dari Firebase Console:

1. Realtime Database → Data
2. Harusnya terlihat struktur:
   ```
   iot/
     ├─ suhu: 28.5
     ├─ kelembaban: 65.0
     ├─ ldr: 2048
     └─ led: "OFF"
   ```
3. Manual test: klik pada field `led` → edit value menjadi "ON" → cek apakah LED fisik nyala
   - Jika nyala: ESP32 firmware working correctly ✓
   - Jika tidak: cek pin GPIO2, power supply, resistor

---

## Troubleshooting Database Access

### Error: "Permission denied"

**Penyebab:**
- Rules belum di-publish
- Rules `".write": false` pada root path
- User tidak authenticated
- Database project berbeda

**Solusi:**
1. Firebase Console → Realtime Database → Rules
2. Pastikan publish rule di atas (tekan Publish button)
3. Cek rule sudah berisi `.write: "auth != null"` atau `.write: true`
4. Cek `databaseURL` di `firebase_options.dart` sama dengan Firebase Console

### Error: "Cannot read property 'snapshot' of undefined"

**Penyebab:**
- Path `/iot` tidak ada di database
- Database URL salah

**Solusi:**
1. Firebase Console → Realtime Database → Data
2. Manual buat `/iot` path:
   - Click **+** → Create new node → Name: "iot"
   - Tambah child: "led" → value: "OFF"
3. Atau biarkan ESP32 create path otomatis dengan write pertama

### Data tidak update di UI

**Penyebab:**
- StreamBuilder belum listen perubahan
- Rules read: false

**Solusi:**
1. Pastikan Rules `.read: true` atau `.read: "auth != null"`
2. Di Flutter, restart app atau hot reload
3. Cek Firebase Console → apakah nilai benar-benar berubah

---

## Database Structure Alternatif

Jika Anda ingin multi-device atau multi-sensor:

```json
{
  "devices": {
    "device_1": {
      "name": "Smart Monitoring Room 1",
      "location": "Ruang Tamu",
      "sensors": {
        "suhu": 28.5,
        "kelembaban": 65.0,
        "ldr": 2048
      },
      "actuators": {
        "led": "ON"
      },
      "lastUpdate": 1702041600000
    }
  },
  "users": {
    "uid_of_user": {
      "email": "aldi@gmail.com",
      "role": "admin",
      "devices": ["device_1"]
    }
  }
}
```

Untuk struktur ini, rules lebih complex:

```json
{
  "rules": {
    "devices": {
      "$device_id": {
        ".read": "root.child('users').child(auth.uid).child('devices').hasChild($device_id)",
        ".write": "root.child('users').child(auth.uid).child('devices').hasChild($device_id)"
      }
    },
    "users": {
      "$uid": {
        ".read": "$uid === auth.uid",
        ".write": "$uid === auth.uid"
      }
    }
  }
}
```

---

## Monitoring & Analytics

### Cek Database Usage:

Firebase Console → Realtime Database → Usage tab
- Lihat read/write operations per hari
- Detect anomali atau excessive traffic

### Backup Database:

Firebase Console → Realtime Database → Backups
- Manual backup atau schedule backup
- Restore jika ada data corruption

---

## Quick Checklist Sebelum Production:

- [ ] Rules sudah di-test (tidak permission denied)
- [ ] Anonymous sign-in enabled di Firebase
- [ ] Database structure match dengan kode ESP32 & Flutter
- [ ] All sensors tested (suhu, kelembaban, LDR)
- [ ] LED control tested (ON/OFF dari app)
- [ ] Serial output (ESP32) menunjukkan successful connections
- [ ] Flutter app debug info menunjukkan correct UID
- [ ] Backup database jika sudah ada data penting
