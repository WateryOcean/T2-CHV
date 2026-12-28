# Troubleshooting: Firebase "Menunggu koneksi siap" Loop

## Penyebab Umum

Jika ESP32 menampilkan:
```
[Firebase] Menunggu koneksi siap...
[Firebase] Menunggu koneksi siap...
[Firebase] Menunggu koneksi siap...
```

Ini berarti `Firebase.ready()` selalu return false. Beberapa penyebab:

### 1. **Konfigurasi WiFi Salah** (Paling Common)
- SSID tidak benar
- Password WiFi salah
- WiFi 5GHz (ESP32 hanya support 2.4GHz)
- WiFi tidak stable/signal lemah

**Fix:**
```cpp
#define WIFI_SSID "Telkom"
#define WIFI_PASSWORD "mulyani123"

// Test: jalankan firmware, lihat Serial output:
// [WiFi] ✓ Terhubung! → WiFi berhasil
// [WiFi] IP Address: 192.168.1.xxx → WiFi OK

// Jika stuck di WiFi:
// - Periksa SSID/password
// - Cek WiFi di tempat (gunakan smartphone)
// - Pindahkan ESP32 lebih dekat ke router
```

---

### 2. **API Key atau Database URL Salah**
Jika API_KEY atau DATABASE_URL tidak benar, Firebase tidak bisa connect.

**Fix:**
```cpp
#define API_KEY "AIzaSyBu0HDrGSsmrUe7E8bY-_udKtFmrDlAL3c"
#define DATABASE_URL "https://alstoreid1-default-rtdb.firebaseio.com"

// Pastikan:
// - API_KEY dari Firebase Console → Project Settings
// - DATABASE_URL dari Realtime Database console (lihat URL database)
// - Copy-paste dengan benar (jangan ada spasi)

// Jika tidak yakin, cek Firebase Console:
// 1. Firebase Console → Project "alstoreid1"
// 2. Realtime Database → Copy URL dari address bar atau "Database URL" field
// 3. Project Settings → API keys (scroll ke "Web API key")
```

---

### 3. **Firebase Anonymous Auth Tidak Enabled**
ESP32 menggunakan anonymous auth. Jika tidak enabled di Firebase Console, akan timeout.

**Fix:**
```
1. Firebase Console → Authentication
2. Sign-in method tab
3. Cek "Anonymous" — harus berstatus "Enabled"
4. Jika "Disabled" → click → Enable
5. Save
```

---

### 4. **Database URL Menunjuk ke Project yang Salah**
Jika DATABASE_URL cocok dengan project A, tapi API_KEY dari project B, akan error.

**Fix:**
```
1. Pastikan API_KEY dan DATABASE_URL dari PROJECT YANG SAMA
2. Firebase Console → Buka project "alstoreid1"
3. Project Settings → Copy "Web API Key"
4. Realtime Database → Copy full URL (contoh: https://alstoreid1-default-rtdb.firebaseio.com)
5. Paste ke main.cpp
```

---

### 5. **Firewall / Network Issue**
ESP32 mungkin terkoneksi WiFi tapi firewall network memblokir Firebase.

**Fix:**
```
1. Test ping ke Firebase dari computer:
   ping alstoreid1-default-rtdb.firebaseio.com
   
2. Atau test dari ESP32 menggunakan simple HTTPS request:
   // Add ke setup setelah WiFi connect:
   WiFiClientSecure wifiClient;
   wifiClient.setInsecure(); // Dev only!
   HTTPClient https;
   if (https.begin(wifiClient, "https://alstoreid1-default-rtdb.firebaseio.com/.json")) {
     int httpCode = https.GET();
     Serial.printf("HTTPS Status: %d\n", httpCode);
   }

3. Jika response bukan 200, ada network issue
```

---

### 6. **Firebase Client Library Timeout**
Library Firebase ESP32 mungkin terlalu lambat initialize. Cek timeout setting.

**Fix:**
```cpp
// Di setup():
config.timeout.serverResponse = 15 * 1000;  // Increase ini jadi 20 atau 30
config.timeout.socketConnection = 10 * 1000; // Increase jadi 15
```

---

## Diagnostic Steps (Urutan)

Jalankan steps ini satu per satu untuk isolate masalah:

### Step 1: Cek WiFi Connection
Serial output harus menunjukkan:
```
[WiFi] ✓ Terhubung!
[WiFi] IP Address: 192.168.1.xxx
[WiFi] Signal Strength: -45 dBm
```

Jika tidak:
- Periksa SSID/password di kode
- Cek WiFi ada signal di tempat
- Try scan available networks:

```cpp
// Add ke loop() untuk debug:
Serial.println("\nAvailable WiFi networks:");
int networks = WiFi.scanNetworks();
for (int i = 0; i < networks; i++) {
  Serial.printf("%d. %s (RSSI: %d)\n", i + 1, WiFi.SSID(i).c_str(), WiFi.RSSI(i));
}
```

### Step 2: Cek API Key & Database URL
Verify credentials:

```cpp
// Add ke setup() sebelum Firebase.begin():
Serial.println("\n=== Firebase Config ===");
Serial.printf("API Key: %s\n", API_KEY);
Serial.printf("DB URL: %s\n", DATABASE_URL);
Serial.println("======================\n");

// Copy value ini, paste ke Firebase Console dan verify
```

### Step 3: Cek Anonymous Auth Enabled
```
1. Firebase Console → Authentication → Sign-in method
2. Look for "Anonymous" method
3. Status harus "Enabled" (not "Disabled")
```

### Step 4: Cek Firebase Console Project
```
1. Firebase Console → Project "alstoreid1"
2. Realtime Database → Status harus "Operational" (not "Disabled")
3. Database Rules → Harus allow ".read": true atau ".read": "auth != null"
```

### Step 5: Manual Test HTTPS Connection
Add temporary test ke setup():

```cpp
// Add ini sebelum Firebase.begin():
Serial.println("\n[TEST] Testing HTTPS connection to Firebase...");
WiFiClientSecure wifiClient;
wifiClient.setInsecure(); // Dev only, jangan di production!

HTTPClient https;
String url = String(DATABASE_URL) + "/.json";
if (https.begin(wifiClient, url)) {
  int httpCode = https.GET();
  Serial.printf("[TEST] HTTPS Status: %d\n", httpCode);
  String response = https.getString();
  Serial.printf("[TEST] Response: %s\n", response.c_str());
  https.end();
} else {
  Serial.println("[TEST] HTTPS connection failed!");
}
```

If all green, masalah likely adalah anonymous auth atau config Firebase.

---

## Quick Fixes (Fastest Paths)

### Fix #1: Change WiFi
Coba WiFi lain (misal hotspot HP):
```cpp
#define WIFI_SSID "Hotspot_HP"
#define WIFI_PASSWORD "12345678"
```
Upload, lihat apakah Firebase siap.

### Fix #2: Reset Firebase Config
Delete & recreate database di Firebase Console:
```
1. Firebase Console → Realtime Database → Rules
2. Clear semua, paste:
   {
     "rules": {
       ".read": true,
       ".write": true
     }
   }
3. Publish
4. Coba ESP32 lagi
```

### Fix #3: Update Firebase Library
Arduino IDE → Library Manager:
- Search "Firebase ESP32 Client"
- Click → Update to latest version
- Re-compile

### Fix #4: Switch to Testing Mode
Ganti ke hardcoded test values sementara:
```cpp
// Di loop(), comment out Firebase reads, test basic LED control
if (millis() % 5000 < 100) {
  Serial.println("TEST: Suhu: 28.5, Hum: 65, LDR: 2048");
  // Basic LED blink
  digitalWrite(LED_PIN, millis() % 2000 < 1000 ? HIGH : LOW);
}
```

Jika LED blink berhasil, masalah adalah Firebase (bukan hardware).

---

## Serial Monitor Expected Outputs

### Jika berhasil:
```
=================================
  IoT Smart Monitoring System
=================================

[INIT] Menginisialisasi sensor DHT...
[INIT] Menginisialisasi LED...

[WiFi] Menghubungkan ke WiFi...
[WiFi] SSID: Telkom
...............
[WiFi] ✓ Terhubung!
[WiFi] IP Address: 192.168.1.100
[WiFi] Signal Strength: -45 dBm

[Firebase] Menginisialisasi Firebase...
[Firebase] Mode: Anonymous (auth disabled)
[Firebase] ✓ Konfigurasi selesai, menunggu ready...
[Firebase] Waiting 1/20...
[Firebase] Waiting 2/20...
[Firebase] ✓ Siap!

=================================
  Sistem Siap Beroperasi
=================================

--- Membaca Sensor ---
  Suhu       : 28.5°C
  Kelembaban : 65.0%
  LDR        : 2048

[Firebase] Mengirim data...
  ✓ Suhu dikirim
  ✓ Kelembaban dikirim
  ✓ LDR dikirim
[Firebase] ✓ Semua data berhasil dikirim!
```

### Jika stuck (masalah):
```
[WiFi] ✓ Terhubung!
[Firebase] Menginisialisasi Firebase...
[Firebase] Mode: Anonymous (auth disabled)
[Firebase] ✓ Konfigurasi selesai, menunggu ready...
[Firebase] Waiting 1/20...
[Firebase] Waiting 2/20...
[Firebase] Waiting 3/20...
[Firebase] Waiting 4/20...
... (terus sampai 20, lalu lanjut tapi Firebase.ready() still false)
```

Jika ini yang terjadi:
1. Verify API_KEY & DATABASE_URL
2. Cek Anonymous auth enabled
3. Cek firewall/WiFi network

---

## Last Resort: Debug Mode

Add debug logging lebih detail:

```cpp
// Di setup(), after Firebase.begin():
Firebase.setFloatDigits(2);
Firebase.setDoubleDigits(2);

// Di loop(), dalam Firebase.ready() check:
Serial.printf("[DEBUG] Firebase.ready() = %d\n", Firebase.ready());
Serial.printf("[DEBUG] Network ready = %d\n", Firebase.isNetworkConnected());
Serial.printf("[DEBUG] Auth token = %s\n", auth.token.uid.c_str());
```

Hasil ini bantu diagnose lebih jauh.

---

## Contact & Support

Jika masih stuck:
1. Copy full Serial Monitor output (dari [INIT] sampai stuck)
2. Share ke log
3. Saya akan bantu analyze

Atau test dengan hal ini:
- WiFi SSID/password benar? (Cek dengan HP)
- API Key copy-paste exact? (Jangan ada spasi)
- Database URL correct? (From Firebase Console)
- Anonymous auth enabled? (Check Firebase Console)
