# Chaviten (`T2-CHV`) — Smart Bin IoT

Sistem **Tempat Sampah Otomatis** berbasis **ESP32**, **Firebase Authentication**, **Firebase Realtime Database**, dan **Flutter Web Dashboard**. Sistem memantau data dari perangkat IoT secara real-time, mengirim status dan data sensor ke Firebase, serta menampilkan informasi pada dashboard.

## 1. Tim Pengembang — Chaviten (`T2-CHV`)

| No | Nama | Peran Utama |
| 1 | **Willsen** *(Ketua)* | Integrasi Firebase, aplikasi Flutter, pengujian, dan submitter Teams |
| 2 | **Aury** | Lead hardware, maket fisik, dan kalibrasi sensor |
| 3 | **Bintang** | Firmware utama, flowchart, dan pengujian |
| 4 | **Chatrine** | Dokumentasi laporan, diagram arsitektur, dan analitik data |
| 5 | **Valencia** | Dokumentasi laporan, diagram arsitektur, dan administrasi lampiran |
| 6 | **Nicolas** | Presentasi, format pesan/keamanan, dan video demo |
| 7 | **Revaldo** | Presentasi, koreografi demo, dan video demo |

## 2. Arsitektur Sistem

1. **Perangkat (Perception & Edge)** — ESP32 membaca sensor dan mengendalikan aktuator/indikator secara lokal.
2. **Jaringan (Network)** — ESP32 terhubung ke Wi-Fi 2,4 GHz dan berkomunikasi menggunakan HTTPS/TLS melalui Firebase REST API atau Firebase ESP Client.
3. **Cloud (Processing & Storage)** — Firebase Authentication mengelola akun tim dan Firebase Realtime Database menyimpan data perangkat.
4. **Aplikasi (Application)** — Flutter Web Dashboard menampilkan data real-time, status perangkat, dan kontrol jarak jauh.

## 3. Struktur Repositori

```text
T2-CHV/
├── README.md
├── main.py                    # Firmware utama ESP32
└── smartbin/                  # Sumber aplikasi Flutter
    ├── lib/
    ├── web/
    ├── test/
    └── pubspec.yaml
```

> Nama berkas firmware dapat disesuaikan dengan lingkungan pengembangan. Jika menggunakan Arduino IDE/C++, letakkan kode sebagai `main.cpp`; jika menggunakan MicroPython/Thonny, gunakan `main.py`.

## 4. Komponen dan Fungsi

| Komponen | Fungsi |
| --- | --- |
| ESP32 DevKit | Mikrokontroler dan konektivitas Wi-Fi |
| Sensor lingkungan/ultrasonik | Mengukur kondisi atau keterisian sesuai konfigurasi rakitan |
| Servo atau aktuator | Membuka dan menutup tutup tempat sampah |
| LED | Menunjukkan status perangkat atau bak |
| Buzzer | Memberikan peringatan status penuh atau error |
| Push button | Memicu mode buka manual |
| LCD I2C 16x2 | Menampilkan identitas dan status lokal |
| Flutter Web | Dashboard monitoring dan kontrol |
| Firebase | Autentikasi, penyimpanan real-time, dan sinkronisasi |

Sesuaikan komponen dan pemetaan GPIO pada firmware dengan rakitan fisik final.

## 5. Pemetaan dan Parameter Umum

- Gunakan **Wi-Fi 2,4 GHz**.
- Jangan gunakan GPIO 6–11 pada ESP32 karena digunakan oleh memori flash internal.
- Hindari GPIO 12 saat boot.
- Pasang resistor pembagi tegangan pada sinyal ECHO sensor 5V agar ESP32 menerima tegangan aman sekitar 3,3V.
- Berikan daya servo dari catu daya 5V terpisah; sambungkan semua GND sebagai common ground.
- Servo menggunakan sudut tertutup dan terbuka sesuai kalibrasi rakitan.
- Pemakaian sensor, pin, serta batas ambang status harus dicatat pada laporan sesuai perangkat final.

## 6. Kontrak Data Realtime Database

Gunakan path utama `/iot/t2-chv` dan pertahankan nama field yang konsisten:

| Field | Tipe | Arah | Nilai |
| --- | --- | --- | --- |
| `kode_tim` | string | ESP32 → Cloud | `T2-CHV` |
| `keterisian` | number | ESP32 → Cloud | `0–100` atau `-1` untuk sensor error |
| `status` | string | ESP32 → Cloud | `KOSONG`, `HAMPIR PENUH`, `PENUH`, atau `SENSOR ERROR` |
| `jumlah_buka` | number | ESP32 → Cloud | `>= 0` |
| `mode` | string | ESP32 → Cloud | `AUTO` atau `HOLD-OPEN` |
| `timestamp` | number | ESP32 → Cloud | Epoch waktu dalam milidetik |
| `kontrol/buka` | boolean | Cloud → ESP32 | `true` = HOLD-OPEN, `false` = AUTO |

### Struktur Firebase

```text
/iot/t2-chv/
├── kode_tim
├── keterisian
├── status
├── jumlah_buka
├── mode
├── timestamp
└── kontrol/
    └── buka
```

Contoh path lama atau prototipe dapat dilihat pada aplikasi; prototipe final disarankan mengikuti kontrak di atas agar dashboard dan firmware sinkron.

## 7. Keamanan dan Kredensial

Repositori **tidak boleh** menyimpan:

- API key proyek secara terikat ke perangkat produksi
- Service account atau private key
- Email dan password akun Firebase
- Password atau SSID Wi-Fi
- Database URL beserta kredensial rahasia

Simpan konfigurasi lokal pada variabel firmware dan berkas konfigurasi Flutter, lalu gunakan `.gitignore` agar berkas sensitif tidak masuk ke Git.

Aktifkan Firebase Authentication Email/Password untuk dashboard dan konfigurasikan Realtime Database Rules agar:

- pengguna harus login (`auth != null`);
- ESP32 dan dashboard menggunakan akun yang telah disetujui;
- tipe serta nilai setiap field divalidasi;
- field asing ditolak;
- path yang tidak diperlukan tidak dapat dibaca atau ditulis.

Contoh kerangka Rules:

```json
{
  "rules": {
    "iot": {
      "t2-chv": {
        ".read": "auth != null",
        ".write": "auth != null",
        "$field": {
          ".validate": "newData.exists()"
        }
      }
    },
    "$other": {
      ".read": false,
      ".write": false
    }
  }
}
```

Kerangka di atas adalah contoh, bukan aturan akhir. Sesuaikan Rules dengan UID tim dan validasi field yang benar sebelum menerapkan ke proyek Firebase.

## 8. Cara Menjalankan

### A. Konfigurasi Firebase

1. Buat proyek Firebase.
2. Aktifkan **Authentication → Email/Password**.
3. Buat satu akun tim dan catat UID-nya.
4. Aktifkan **Realtime Database**.
5. Terapkan Database Rules yang membatasi akses pada `auth.uid` pengguna tim.
6. Catat API key, project ID, dan database URL tanpa menuliskannya ke README atau source code publik.

### B. Firmware ESP32

1. Buka `main.py` menggunakan Thonny untuk MicroPython atau kode Arduino yang setara dengan Arduino IDE.
2. Isi konfigurasi lokal pada perangkat:

```text
WIFI_SSID=ISI_SSID_WIFI_2_4GHZ
WIFI_PASSWORD=ISI_PASSWORD_WIFI
API_KEY=ISI_WEB_API_KEY_ANDA
DATABASE_URL=ISI_DATABASE_URL_ANDA
EMAIL=ISI_EMAIL_AKUN_TIM
PASSWORD_AUTH=ISI_PASSWORD_AKUN_TIM
```

3. Pilih board ESP32 yang sesuai dan unggah firmware.
4. Pantau Serial Monitor pada `115200` bps.
5. Pastikan Wi-Fi dan autentikasi Firebase berhasil.

### C. Dashboard Flutter

```bash
cd smartbin
flutter pub get
flutter run -d chrome
```

Konfigurasikan Firebase pada `lib/firebase_options.dart` menggunakan nilai proyek tim. Jangan commit credential atau password.

## 9. Pengujian

### Dashboard

- [ ] Login Email/Password berhasil.
- [ ] Dashboard menerima pembaruan data secara real-time.
- [ ] Nilai keterisian dan status tampil dengan benar.
- [ ] Peringatan PENUH/SENSOR ERROR tampil saat kondisi berubah.
- [ ] Kontrol buka mengubah nilai Firebase.

### Firmware

- [ ] ESP32 berhasil terhubung ke Wi-Fi.
- [ ] Autentikasi Firebase berhasil.
- [ ] Sensor dapat dibaca tanpa timeout.
- [ ] Data diperbarui pada interval yang ditentukan.
- [ ] LED, buzzer, servo, LCD, dan push button berfungsi.
- [ ] Koneksi terputus dapat dipulihkan.

### Cek Sebelum Commit

- [ ] Tidak ada email, password, SSID, password Wi-Fi, API key produksi, atau private key.
- [ ] Nama field Firebase cocok dengan firmware dan dashboard.
- [ ] Database Rules sudah dipublikasikan.
- [ ] Nomor GPIO, sudut servo, dan jenis komponen sesuai rakitan final.
- [ ] Buka repositori di Incognito dan pastikan README serta berkas publik tidak memuat kredensial.

## 10. Lisensi

Proyek ini dibuat untuk Tugas-2 mata kuliah Internet of Things oleh tim Chaviten (`T2-CHV`).
