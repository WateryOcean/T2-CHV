# ESP32 Smart Monitoring Firmware

Firmware Arduino untuk ESP32 yang terintegrasi dengan Realtime Database Firebase untuk membaca sensor DHT22, LDR, dan mengontrol LED.

## Hardware Requirements

- **Microcontroller**: ESP32 Dev Board
- **Sensor Suhu/Kelembaban**: DHT22 (AM2302)
- **Sensor Cahaya**: LDR (Light Dependent Resistor) dengan resistor pull-down
- **Aktor**: LED 3mm dengan resistor 220Ω
- **Kabel**: Jumper wires
- **Power**: USB 5V (untuk ESP32) dan power supply untuk sensor/LED

## Wiring Diagram

```
ESP32 Board Layout (menggunakan pin):
┌─────────────────────────────────┐
│ ESP32 Dev Board                 │
├─────────────────────────────────┤
│ Pin 4   (GPIO4)   → DHT22 DATA  │
│ Pin 34  (GPIO34)  → LDR AIN     │
│ Pin 2   (GPIO2)   → LED +       │
│ GND     → DHT22 GND, LDR GND, LED GND
│ 5V/3.3V → DHT22 VCC, LDR VCC   │
└─────────────────────────────────┘

Sensor wiring:
- DHT22: VCC → 5V, GND → GND, DATA → GPIO4 (gunakan resistor pull-up 4.7kΩ)
- LDR: VCC → 5V, GND → GND via pull-down resistor 10kΩ, output → GPIO34
- LED: + → GPIO2 via 220Ω, - → GND
```

## Library Requirements

Install di Arduino IDE (Sketch → Include Library → Manage Libraries):
1. **ESP32 Board Support**: Search "esp32" by Espressif Systems
2. **Firebase ESP32 Client**: Search "Firebase ESP32 Client" by mobizt
3. **DHT Sensor Library**: Search "DHT sensor library" by Adafruit
4. **Adafruit Unified Sensor**: Search "Adafruit Unified Sensor" (dependency DHT)

### Installation Steps:

```bash
# Arduino IDE:
1. File → Preferences → Additional Boards Manager URLs
   Tambahkan: https://raw.githubusercontent.com/espressif/arduino-esp32/gh-pages/package_esp32_index.json
2. Tools → Board → Boards Manager → Search "esp32" → Install by Espressif Systems
3. Select Board: Tools → Board → ESP32 → "ESP32 Dev Module" (atau sesuai tipe board)
4. Sketch → Include Library → Manage Libraries:
   - Search "Firebase ESP32 Client" → Install by mobizt
   - Search "DHT sensor library" → Install by Adafruit
   - Search "Adafruit Unified Sensor" → Install by Adafruit
```

## Configuration

Edit `main.cpp` untuk menyesuaikan dengan environment:

```cpp
// WiFi
#define WIFI_SSID "Telkom"           // SSID WiFi Anda
#define WIFI_PASSWORD "mulyani123"   // Password WiFi

// Firebase
#define API_KEY "AIzaSyBu0HDrGSsmrUe7E8bY-_udKtFmrDlAL3c"
#define DATABASE_URL "https://alstoreid1-default-rtdb.firebaseio.com"

// Hardware Pins
#define DHTPIN 4          // GPIO4 untuk DHT22
#define DHTTYPE DHT22     // Tipe sensor
#define LDR_PIN 34        // GPIO34 untuk LDR
#define LED_PIN 2         // GPIO2 untuk LED

// Interval pembacaan
const unsigned long sensorReadInterval = 5000;  // 5 detik
const unsigned long ledCheckInterval = 2000;    // 2 detik
```

## Upload Instructions

1. Hubungkan ESP32 ke komputer via USB
2. Di Arduino IDE:
   - Tools → Port → Pilih COM port ESP32
   - Tools → Upload Speed → 921600 (atau 115200 jika error)
   - Sketch → Upload (atau Ctrl+U)
3. Tunggu upload selesai (pesan: "Leaving... Hard resetting via RTS pin...")
4. Buka Serial Monitor (Tools → Serial Monitor) → Set Baud Rate 115200
5. Lihat output: firmware harus terkoneksi WiFi → Firebase

## Fitur Firmware

### 1. Pembacaan Sensor (5 detik interval)
- **Suhu (°C)**: DHT22 → Database `/iot/suhu`
- **Kelembaban (%)**: DHT22 → Database `/iot/kelembaban`
- **Cahaya (LDR Value)**: ADC → Database `/iot/ldr`

### 2. Kontrol LED (2 detik interval)
- Membaca nilai `/iot/led` dari database
- Jika nilai = "ON": LED menyala (GPIO2 HIGH)
- Jika nilai = "OFF": LED mati (GPIO2 LOW)

### 3. Error Handling
- Retry WiFi jika terputus
- Retry Firebase jika timeout
- Validasi pembacaan DHT (deteksi NaN)

## Serial Output Example

```
=================================
  IoT Smart Monitoring System
=================================

[INIT] Menginisialisasi sensor DHT...
[INIT] Menginisialisasi LED...

[WiFi] Menghubungkan ke WiFi...
[WiFi] SSID: Telkom
.................
[WiFi] ✓ Terhubung!
[WiFi] IP Address: 192.168.1.100
[WiFi] Signal Strength: -45 dBm

[Firebase] Menginisialisasi Firebase...
[Firebase] Melakukan autentikasi...
[Firebase] ✓ Inisialisasi selesai!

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

[LED] Status berubah!
  Sebelum: UNKNOWN
  Sesudah: ON
  ✓ LED dinyalakan
```

## Firebase Database Rules

Pastikan rules di Firebase Console mengizinkan akses anonymous (untuk ESP32):

```json
{
  "rules": {
    "iot": {
      ".read": "auth != null",
      ".write": "auth != null"
    },
    ".read": false,
    ".write": false
  }
}
```

Atau untuk testing cepat (jangan gunakan di production):

```json
{
  "rules": {
    ".read": true,
    ".write": true
  }
}
```

## Troubleshooting

### WiFi Connection Failed
- Periksa SSID dan password
- Pastikan WiFi 2.4GHz (ESP32 tidak support 5GHz)
- Cek signal strength (-90 dBm = lemah, -30 dBm = kuat)

### Firebase Connection Failed
- Periksa API_KEY dan DATABASE_URL di `main.cpp`
- Pastikan project Firebase aktif dan database mode "Realtime Database"
- Verifikasi rules sudah mengizinkan "auth != null" atau ".read": true

### Sensor Not Reading
- DHT22: Periksa resistor pull-up 4.7kΩ pada pin DATA
- LDR: Pastikan pull-down resistor 10kΩ dan value 0-4095 di Serial Monitor
- Gunakan multimeter untuk cek voltage pada pin

### LED Not Responding
- Cek GPIO2 output dengan multimeter (HIGH = 3.3V, LOW = 0V)
- Pastikan LED polarity benar (+ ke GPIO, - ke GND)
- Ganti LED jika tidak menyala

## Integration dengan Flutter App

Flutter app akan menampilkan:
- Suhu, kelembaban, LDR dari `/iot/suhu`, `/iot/kelembaban`, `/iot/ldr`
- Tombol LED Control untuk menulis "ON" atau "OFF" ke `/iot/led`

ESP32 firmware akan:
- Baca `/iot/led` setiap 2 detik
- Kontrol GPIO2 (LED fisik) berdasarkan value

**Alur Interaksi:**
```
Flutter UI (tombol LED)
    ↓
Database `/iot/led` = "ON" atau "OFF"
    ↓
ESP32 baca `/iot/led`
    ↓
ESP32 tulis ke GPIO2 (LED fisik nyala/mati)
```

## Contoh Debug

Jika firmware tidak membaca/menulis database:

1. **Cek koneksi Firebase:**
   - Buka Serial Monitor
   - Lihat message "[Firebase] ✓ Koneksi siap!" atau error

2. **Cek rules:**
   - Firebase Console → Realtime Database → Rules
   - Set ke ".read": true, ".write": true untuk debug

3. **Cek database path:**
   - Firebase Console → Realtime Database → Data
   - Pastikan path `/iot/` ada dan punya sub-keys: `suhu`, `kelembaban`, `ldr`, `led`

## Support & Dokumentasi

- [Firebase ESP32 Client GitHub](https://github.com/mobizt/Firebase-ESP32)
- [Adafruit DHT Sensor Library](https://github.com/adafruit/DHT-sensor-library)
- [ESP32 Official Documentation](https://docs.espressif.com/projects/esp-idf/en/latest/esp32/index.html)
