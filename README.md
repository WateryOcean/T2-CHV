# T2-CHV Smartbin (Chaviten)

Sistem tempat sampah otomatis berbasis **ESP32** dengan pemantauan keterisian secara *real-time*, kontrol jarak jauh (`AUTO` / `HOLD-OPEN`), dan notifikasi melalui **Firebase Realtime Database** serta **Aplikasi Web Flutter**.

> **Identitas Tim:** Chaviten (`T2-CHV`)  
> **Board:** ESP32 DevKit  
> **Cloud & UI:** Firebase (Authentication & Realtime Database) + Flutter Web

---

## Struktur Folder

```text
smartbin/                      # Root repositori Git
├── smartbin/                  # Aplikasi Web Flutter (dashboard & kontrol)
├── UAS_Chaviten_Wokwi/        # Simulasi Wokwi (MicroPython)
│   ├── diagram.json           # Skema rangkaian & wiring Wokwi
│   ├── main.py                # Firmware MicroPython untuk simulasi
│   └── wokwi-project.txt      # Metadata / referensi proyek Wokwi
├── t2_chv_smartbin/           # (Akan ditambahkan) Firmware fisik Arduino IDE
│   └── t2_chv_smartbin.ino    # Kode C/C++ ESP32 untuk alat fisik
├── README.md                  # Dokumentasi proyek
└── .gitignore                 # Mengabaikan file sementara / kredensial lokal
```

*(Sesuaikan nama folder `t2_chv_smartbin/` dengan nama file `.ino` yang nanti kamu unggah.)*

---

## Spesifikasi & Parameter Kendali

- **Deteksi tangan (HC-SR04 #1):** Buka tutup saat jarak ≤ 15 cm; tutup kembali 4 detik setelah tangan tidak terdeteksi (*non-blocking*).
- **Pengukuran isi bak (HC-SR04 #2):** Menggunakan *freeze rule* — keterisian hanya dihitung saat tutup tertutup rapat (0°) dengan jeda *settle* 500 ms.
- **Ambang status (tanpa histeresis):**
  - `< 50%` → `KOSONG` (LED Hijau)
  - `50–79%` → `HAMPIR PENUH` (LED Kuning)
  - `>= 80%` → `PENUH` (LED Merah + Buzzer 3× *non-blocking*)
  - Gagal baca / *timeout* → `SENSOR ERROR` (`keterisian: -1`, LED Merah berkedip)
- **Servo SG90:** `0°` = tertutup, `100°` = terbuka.
- **Kontrol manual:** Push button lokal (mode `HOLD-OPEN`) dan tombol/switch jarak jauh via Firebase (`kontrol/buka`).
- **Tampilan lokal:** LCD 16×2 I2C (menampilkan kode tim `T2-CHV`).

---

## Pemetaan Pin ESP32

| Komponen | Pin ESP32 (GPIO) | Catatan |
| --- | --- | --- |
| HC-SR04 #1 (Tangan) `TRIG` / `ECHO` | `GPIO 5` / `GPIO 18` | `ECHO` lewat pembagi tegangan 1 kΩ + 2 kΩ |
| HC-SR04 #2 (Isi Bak) `TRIG` / `ECHO` | `GPIO 19` / `GPIO 23` | `ECHO` lewat pembagi tegangan 1 kΩ + 2 kΩ |
| Servo SG90 (`SIG`) | `GPIO 13` | Catu daya 5V terpisah + *common GND* |
| LED RGB (`R` / `G` / `B`) | `GPIO 25` / `26` / `27` | Tambahkan resistor pembatas arus |
| Buzzer | `GPIO 14` | Alarm 3× saat status berubah ke `PENUH` |
| Push Button (`HOLD-OPEN`) | `GPIO 33` | `INPUT_PULLUP` dengan *debounce* 250 ms |
| LCD 16×2 I2C (`SDA` / `SCL`) | `GPIO 21` / `GPIO 22` | Alamat default `0x27` (atau `0x3F`) |

---

## Kontrak Data Firebase Realtime Database

Path dasar: **`/iot/t2-chv`** (*case-sensitive*)

| Field | Tipe | Arah | Keterangan |
| --- | --- | --- | --- |
| `kode_tim` | `string` | ESP32 → Cloud | Nilai tetap `"T2-CHV"` |
| `keterisian` | `number` | ESP32 → Cloud | `0–100` (%) atau `-1` (`SENSOR ERROR`) |
| `status` | `string` | ESP32 → Cloud | `"KOSONG"`, `"HAMPIR PENUH"`, `"PENUH"`, `"SENSOR ERROR"` |
| `jumlah_buka` | `number` | ESP32 → Cloud | Penghitung kumulatif pembukaan tutup |
| `mode` | `string` | ESP32 → Cloud | `"AUTO"` atau `"HOLD-OPEN"` |
| `timestamp` | `number` | ESP32 → Cloud | *Epoch* ms via server timestamp `{".sv": "timestamp"}` |
| `kontrol/buka` | `boolean` | App ↔ Cloud ↔ ESP32 | `true` = `HOLD-OPEN`, `false` = `AUTO` |

---

## Cara Menjalankan

### 1. Simulasi Wokwi (`UAS_Chaviten_Wokwi/`)
1. Buka proyek di [Wokwi](https://wokwi.com/) menggunakan template **ESP32 MicroPython**.
2. Salin isi `diagram.json` dan `main.py` ke proyek Wokwi.
3. Ganti *placeholder* `API_KEY`, `EMAIL`, dan `PASSWORD_AUTH` di `main.py` dengan kredensial akun uji tim secara lokal.
4. Jalankan simulasi dan pantau keluaran di Serial Monitor serta tab **Data** Firebase Console.

### 2. Perangkat Fisik — Arduino IDE (`t2_chv_smartbin.ino`)
1. Instal library berikut melalui **Library Manager** di Arduino IDE:
   - `Firebase Arduino Client Library for ESP8266 and ESP32` (Mobizt)
   - `ESP32Servo` (Kevin Harrington)
   - `LiquidCrystal I2C` (Frank de Brabander)
2. Buka berkas `t2_chv_smartbin.ino`, pilih board **ESP32 Dev Module** dan port COM yang sesuai.
3. Isi *placeholder* `WIFI_SSID`, `WIFI_PASSWORD` (Wi-Fi 2,4 GHz), `API_KEY`, `USER_EMAIL`, dan `USER_PASSWORD` secara lokal sebelum *upload*.
4. Buka Serial Monitor pada baud rate **115200** untuk memverifikasi koneksi Wi-Fi, autentikasi Firebase, dan pengiriman data.

### 3. Aplikasi Web Flutter (`smartbin/`)
1. Dari root repositori, masuk ke folder proyek Flutter lalu unduh dependensi:
   ```bash
   cd smartbin
   flutter pub get
   ```
2. Pastikan konfigurasi Firebase (`lib/firebase_options.dart`) sudah mengarah ke proyek Firebase yang sama dengan ESP32 (dapat dibuat ulang dengan `flutterfire configure` atau diisi secara lokal menggunakan nilai dari **Firebase Console → Project settings**).
3. Jalankan aplikasi di browser Chrome:
   ```bash
   flutter run -d chrome
   ```
4. *Login* menggunakan akun **Email/Password** tim yang terdaftar di Firebase Authentication (bukan *Anonymous*).
5. Pastikan *dashboard* menampilkan identitas **`T2-CHV`**, persentase keterisian, status, jumlah buka, mode, waktu pembaruan (`Update:`), serta *switch* **`HOLD-OPEN` / `AUTO`** yang mengubah `/iot/t2-chv/kontrol/buka`.
6. *(Opsional — Build produksi)* Untuk menghasilkan berkas web statis di folder `build/web`:
   ```bash
   flutter build web
   ```
   *(Catatan Windows: jika muncul error gagal menghapus `build\flutter_assets`, hapus folder `build` terlebih dahulu lalu jalankan ulang `flutter pub get` dan `flutter run -d chrome`.)*

---

## Catatan Keamanan

- **Jangan pernah mengunggah** `API_KEY`, *email/password* akun Firebase, maupun *password* Wi-Fi asli ke repositori publik.
- Gunakan *placeholder* di kode yang di-*commit* dan simpan kredensial asli hanya di lingkungan lokal.
- Aktifkan autentikasi **Email/Password** (nonaktifkan *Anonymous auth*) serta batasi akses baca/tulis pada **Security Rules** Realtime Database sesuai UID akun tim.