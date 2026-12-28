# Quick Start: Create Firebase Account aldi@gmail.com

## 30-Second Setup

### Step 1: Create User di Firebase (2 menit)

1. Go to: https://console.firebase.google.com
2. Click project **alstoreid1**
3. Left sidebar → **Authentication**
4. Click tab **Users**
5. Click **Create user** button (top-right)
6. Fill form:
   - Email: `aldi@gmail.com`
   - Password: `admin123`
7. Click **Create user**
8. Wait message "User created successfully"

### Step 2: Update Database Rules (1 menit)

1. Left sidebar → **Realtime Database**
2. Click tab **Rules**
3. Delete all, paste:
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
4. Click **Publish** button
5. Wait message "Rules updated"

### Step 3: Upload Firmware (2 menit)

1. Open Arduino IDE
2. Open `main.cpp` (already has email/password configured)
3. Select Board: **ESP32 Dev Module**
4. Select Port: Your ESP32 COM port
5. Click **Upload** (Ctrl+U)
6. Wait "Leaving... Hard resetting..."

### Step 4: Check Serial Monitor (1 menit)

1. Tools → Serial Monitor
2. Baud rate: 115200
3. Should see:
   ```
   [WiFi] ✓ Terhubung!
   [Firebase] ✓ Signup/Login berhasil!
   ✓ Suhu dikirim
   ✓ Kelembaban dikirim
   ✓ LDR dikirim
   ```

### Step 5: Test from Flutter (2 menit)

```bash
flutter run
```

1. Login page → Email: `aldi@gmail.com`, Password: `admin123`
2. Click **Sign In**
3. Should see Dashboard with real-time sensor data
4. Toggle LED control → LED should turn on/off

---

## Done! ✓

Sistem sudah terintegrasi:
- ✓ ESP32 kirim sensor data ke Firebase
- ✓ Flutter app tampilkan data real-time
- ✓ LED bisa diontrol dari app

---

## If Something Goes Wrong

See `FIREBASE_ACCOUNT_SETUP.md` for troubleshooting.

Or check:
1. Email `aldi@gmail.com` ada di Firebase Authentication?
2. Database Rules published?
3. WiFi connected di ESP32?
4. Serial output shows login success?
