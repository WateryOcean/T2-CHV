# Firebase Account Setup Guide

## Akun yang Sudah Dikonfigurasi

```
Email: aldi@gmail.com
Password: admin123
```

Akun ini sudah di-hardcode di firmware ESP32. Sekarang perlu:
1. Create akun di Firebase Console
2. Update Realtime Database Rules
3. Test koneksi

---

## Step 1: Create Akun di Firebase Console

### A. Buat User di Firebase Authentication

1. Firebase Console → Project "alstoreid1"
2. **Authentication** tab (bagian kiri)
3. Click **Users** tab
4. Klik button **Create user** (atau **Add user**)
5. Isi form:
   - **Email**: `aldi@gmail.com`
   - **Password**: `admin123`
6. Klik **Create user**
7. Tunggu confirmation message "User created successfully"

### B. Verifikasi User Sudah Ada

1. Authentication → Users tab
2. Harus melihat `aldi@gmail.com` di list
3. Copy **UID** (user ID) untuk reference nanti

---

## Step 2: Update Realtime Database Rules

Setelah akun dibuat, update rules agar user "aldi@gmail.com" bisa read/write:

1. Realtime Database → **Rules** tab
2. Replace semua dengan:

```json
{
  "rules": {
    "iot": {
      ".read": "auth != null",
      ".write": "auth != null",
      "suhu": { ".read": true, ".write": true },
      "kelembaban": { ".read": true, ".write": true },
      "ldr": { ".read": true, ".write": true },
      "led": { ".read": true, ".write": true }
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

3. Klik **Publish**
4. Tunggu confirmation "Rules updated"

**Penjelasan:**
- `auth != null` = user harus login (tidak anonymous)
- `/iot/*` = ESP32 dan Flutter app bisa read/write
- `/debug/*` = untuk testing

---

## Step 3: Upload Firmware ke ESP32

Firmware sudah dikonfigurasi dengan:
```cpp
#define FIREBASE_USER "aldi@gmail.com"
#define FIREBASE_PASSWORD "admin123"
```

### Upload Steps:

1. Arduino IDE → Buka `main.cpp`
2. Pastikan:
   - Board: "ESP32 Dev Module"
   - Port: Sesuai COM port ESP32
3. Click **Upload** (Ctrl+U)
4. Tunggu: "Leaving... Hard resetting via RTS pin..."

### Serial Monitor Output (Expected):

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
[Firebase] Mode: Email/Password Authentication
[Firebase] ✓ Konfigurasi selesai, login dengan email/password...
[Firebase] Login attempt 1/5...
[Firebase] ✓ Signup/Login berhasil!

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
  Sesudah: OFF
  ✓ LED dimatikan
```

---

## Step 4: Test dari Flutter App

Sekarang Flutter app juga bisa login dengan akun yang sama.

### Option A: Login dengan Email
1. Jalankan Flutter app: `flutter run`
2. Di LoginPage:
   - Email: `aldi@gmail.com`
   - Password: `admin123`
   - Klik **Sign In**
3. Harusnya navigate ke Dashboard

### Option B: Register Akun Baru
1. Di LoginPage:
   - Email: `user2@gmail.com` (atau email baru)
   - Password: `password123` (atau password pilihan)
   - Klik **Register**
2. Akun baru akan tercreate di Firebase

### Option C: Continue as Guest (Anonymous)
1. Klik **Continue as Guest**
2. Akan login anonymous (jika rules allow `"auth != null"` atau buka akses anonymous juga)

---

## Step 5: Test Integrasi Penuh

### Test dari Flutter App:

1. Login dengan `aldi@gmail.com` / `admin123`
2. Di Dashboard:
   - Scroll ke bawah → Debug Info panel
   - Lihat UID, DB URL, current user
   - Klik **Write DB Test** → harusnya "Wrote debug value to /debug/test"
3. Klik LED Control toggle → LED fisik harus nyala/mati

### Test dari Firebase Console:

1. Realtime Database → **Data** tab
2. Harusnya terlihat:
   ```
   iot/
     ├─ suhu: 28.5
     ├─ kelembaban: 65.0
     ├─ ldr: 2048
     └─ led: "OFF"
   debug/
     └─ test: { time: "...", uid: "..." }
   ```
3. Manual toggle LED:
   - Click `/iot/led` → edit → ubah ke "ON"
   - Lihat Serial Monitor ESP32 → harusnya ada message "✓ LED dinyalakan"
   - LED fisik harusnya nyala

---

## Troubleshooting

### Problem: "[Firebase] ✗ Login gagal"

**Possible causes:**
- Akun belum di-create di Firebase Console
- Email/password typo
- WiFi tidak stabil
- API_KEY salah

**Fix:**
1. Verifikasi akun ada di Firebase Authentication → Users
2. Cek email/password benar (case-sensitive!)
3. Cek API_KEY di main.cpp cocok dengan Firebase Console
4. Restart ESP32 (press reset button)

### Problem: "Permission denied" saat kirim data

**Possible causes:**
- Rules belum di-Publish
- Rules belum benar (tidak mengizinkan `auth != null`)

**Fix:**
1. Firebase Console → Realtime Database → Rules
2. Pastikan berisi:
   ```json
   {
     "rules": {
       "iot": {
         ".read": "auth != null",
         ".write": "auth != null"
       }
     }
   }
   ```
3. Klik **Publish**

### Problem: Firebase.signUp() always fails

**Possible causes:**
- WiFi terputus
- Firebase tidak respond
- Email sudah create tapi belum propagate

**Fix:**
```cpp
// Add debug logging di loop():
Serial.printf("[DEBUG] WiFi status: %d\n", WiFi.status());
Serial.printf("[DEBUG] Firebase.ready(): %d\n", Firebase.ready());
Serial.printf("[DEBUG] Token: %s\n", auth.token.uid.c_str());

// Jika semua 1 dan token ada, berarti sudah login
```

---

## Account Management

### Change Password

1. Firebase Console → Authentication → Users
2. Click user `aldi@gmail.com`
3. Click **Edit** (atau icon pencil)
4. Ubah password
5. Save

### Reset Password Email

1. Firebase Console → Authentication → Users
2. Click user `aldi@gmail.com`
3. Click **Send password reset email**
4. User akan terima email untuk reset (gunakan di app)

### Delete Account

1. Firebase Console → Authentication → Users
2. Click user `aldi@gmail.com`
3. Click **Delete user**
4. Confirm

⚠️ **Jangan delete sampai testing selesai!**

---

## Security Notes

### Development (Current Setup)
```cpp
#define FIREBASE_USER "aldi@gmail.com"
#define FIREBASE_PASSWORD "admin123"
```
**Ini hardcoded!** Jika kode bocor, akun juga bocor.

### Production (Recommended)
1. **Jangan hardcode password** di firmware
2. Gunakan **Anonymous Auth** + **UID-based rules**:
   ```json
   {
     "rules": {
       "devices": {
         "$device_id": {
           ".write": "$device_id === auth.uid || root.child('admins').hasChild(auth.uid)"
         }
       }
     }
   }
   ```
3. Atau gunakan **Service Account** + **JWT token**

### Best Practice untuk IoT
- Enable **Email Verification** (Authentication → Settings)
- Use **API keys restriction** (Project Settings → API keys)
- Set **Database Rules** ketat (hanya allow tertentu)
- Monitor **Authentication Logs** (Activity → Authentication)

---

## Next Steps

1. ✓ Create akun di Firebase Console
2. ✓ Update Database Rules
3. ✓ Upload firmware ke ESP32
4. ✓ Test dari Serial Monitor (harusnya login berhasil)
5. ✓ Test dari Flutter app (login, write data, LED control)
6. ✓ Verify di Firebase Console (lihat data muncul)

Setelah semua hijau ✓, sistem siap production!

---

## Quick Reference

| Component | Credential |
|-----------|-----------|
| Firebase Email | aldi@gmail.com |
| Firebase Password | admin123 |
| WiFi SSID | Telkom |
| WiFi Password | mulyani123 |
| API Key | AIzaSyBu0HDrGSsmrUe7E8bY-_udKtFmrDlAL3c |
| Database URL | https://alstoreid1-default-rtdb.firebaseio.com |
| ESP32 Firmware | Email/Password Auth |
| Flutter App | Support Email/Password + Anonymous |

---

## Support

Jika ada error setelah step-step di atas:
1. Capture Serial Monitor output (full log)
2. Screenshot Firebase Console (Authentication users list)
3. Share ke log, saya bantu debug
