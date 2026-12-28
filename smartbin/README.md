# IoT Smart Monitoring System - Complete Setup Guide

Sistem monitoring real-time untuk ESP32, Firebase Realtime Database, dan Flutter App.

**Status**: ✅ Production Ready

---

## 📁 Project Structure

```
smartmonitoring/
├── lib/
│   ├── main.dart                      # Flutter app (dengan login & dashboard)
│   └── firebase_options.dart          # Firebase config
├── esp32_firmware/
│   ├── main.cpp                       # ESP32 firmware (membaca sensor, kontrol LED)
│   ├── README.md                      # Setup hardware & library
│   └── FIREBASE_TROUBLESHOOTING.md   # Debug Firebase issues
├── QUICK_START.md                     # ⭐ Mulai dari sini! (30 min setup)
├── FIREBASE_ACCOUNT_SETUP.md          # Create akun Firebase
├── FIREBASE_SETUP.md                  # Database rules & structure
├── HARDWARE_SETUP.md                  # Wiring diagram & BOM
└── README.md                          # File ini
```

---

## 🚀 Quick Start (30 minutes)

### Read First: `QUICK_START.md`
Contains step-by-step untuk:
1. Create akun Firebase (`aldi@gmail.com` / `admin123`)
2. Update database rules
3. Upload firmware ke ESP32
4. Test dari Flutter app

---

## 📋 Detailed Guides

| File | Tujuan |
|------|--------|
| `QUICK_START.md` | 30-min setup untuk mulai |
| `FIREBASE_ACCOUNT_SETUP.md` | Create akun & test koneksi |
| `FIREBASE_SETUP.md` | Database rules, structure, testing |
| `HARDWARE_SETUP.md` | Wiring diagram, BOM, troubleshooting |
| `esp32_firmware/README.md` | Library setup & upload instructions |
| `esp32_firmware/FIREBASE_TROUBLESHOOTING.md` | Debug Firebase timeout issues |

---

## 🔧 System Components

### Hardware
- **ESP32 Dev Board**: Microcontroller utama
- **DHT22**: Sensor suhu & kelembaban
- **LDR**: Sensor cahaya
- **LED 3mm**: Indikator/aktor

### Software
- **Flutter App**: UI untuk monitoring & kontrol
- **ESP32 Firmware**: Pembacaan sensor & transmisi data
- **Firebase Realtime Database**: Backend data storage
- **Firebase Authentication**: User login management

### Integration Flow
```
[Sensor] → [ESP32] → [Firebase RTDB] ← [Flutter App]
                           ↓
                      [Firebase Rules]
                      [User Auth]
```

---

## 📱 Features

### Flutter App
- ✅ Email/Password login + Anonymous (guest) mode
- ✅ Real-time sensor monitoring (suhu, kelembaban, LDR)
- ✅ LED control via toggle button
- ✅ Debug panel untuk test koneksi Firebase
- ✅ Error handling & database connection diagnostics
- ✅ Sign-out functionality

### ESP32 Firmware
- ✅ WiFi auto-connect dengan retry
- ✅ Firebase authentication (email/password)
- ✅ Pembacaan sensor berkala (5 detik)
- ✅ Transmisi data real-time ke `/iot/*`
- ✅ Listen LED control command dari `/iot/led`
- ✅ Serial logging untuk debugging
- ✅ Error handling & graceful recovery

### Firebase Database
- ✅ `/iot/suhu`: Float, suhu dalam °C
- ✅ `/iot/kelembaban`: Float, kelembaban dalam %
- ✅ `/iot/ldr`: Integer, nilai cahaya (0-4095)
- ✅ `/iot/led`: String ("ON" atau "OFF")
- ✅ `/debug/test`: Testing node
- ✅ Auth-based access control

---

## 🔐 Security

### Authentication
- ESP32: Email/Password login (`aldi@gmail.com` / `admin123`)
- Flutter: Email/Password + Anonymous sign-in
- Firebase: Auth token-based access

### Database Rules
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

**Note**: Hanya authenticated users yang bisa read/write data

---

## 📊 Data Flow Example

### Sensor → Database → App

1. **ESP32 membaca sensor** (setiap 5 detik):
   ```
   Suhu: 28.5°C, Kelembaban: 65%, LDR: 2048
   ```

2. **Send ke Firebase RTDB**:
   ```
   /iot/suhu = 28.5
   /iot/kelembaban = 65.0
   /iot/ldr = 2048
   ```

3. **Flutter app stream listen** `/iot/*`:
   ```
   StreamBuilder<DatabaseEvent> → update UI real-time
   ```

4. **User toggle LED di app**:
   ```
   LED Control button → /iot/led = "ON"
   ```

5. **ESP32 read `/iot/led`** (setiap 2 detik):
   ```
   if (/iot/led == "ON") → digitalWrite(LED_PIN, HIGH)
   ```

6. **LED fisik menyala**

---

## 🛠️ Setup Checklist

- [ ] Read `QUICK_START.md`
- [ ] Create akun Firebase (aldi@gmail.com / admin123)
- [ ] Update Realtime Database Rules
- [ ] Verify Libraries installed di Arduino IDE:
  - [ ] Firebase ESP32 Client
  - [ ] DHT Sensor Library
  - [ ] Adafruit Unified Sensor
- [ ] Setup Hardware (wiring DHT22, LDR, LED)
- [ ] Upload Firmware ESP32
- [ ] Verify Serial Monitor output (login success)
- [ ] Run Flutter app: `flutter run`
- [ ] Test login dengan akun Firebase
- [ ] Test sensor data tampil di Dashboard
- [ ] Test LED control dari app
- [ ] Verify data di Firebase Console

---

## 📝 Credentials

| Item | Value |
|------|-------|
| Firebase Email | aldi@gmail.com |
| Firebase Password | admin123 |
| WiFi SSID | Telkom |
| WiFi Password | mulyani123 |
| Project ID | alstoreid1 |

⚠️ **Jangan share password! Untuk production, gunakan environment variables atau secure storage.**

---

## 🐛 Troubleshooting

### Problem: ESP32 stuck "Firebase Waiting"
→ See: `esp32_firmware/FIREBASE_TROUBLESHOOTING.md`

### Problem: "Permission denied" error
→ See: `FIREBASE_SETUP.md` → Database Rules section

### Problem: Hardware sensor not reading
→ See: `HARDWARE_SETUP.md` → Troubleshooting section

### Problem: Flutter app crash on login
→ Check Firebase Console → Authentication → Users (aldi@gmail.com ada?)

---

## 📚 Resources

- [Firebase ESP32 Client](https://github.com/mobizt/Firebase-ESP32)
- [DHT Sensor Library](https://github.com/adafruit/DHT-sensor-library)
- [Firebase Console](https://console.firebase.google.com)
- [Flutter Documentation](https://flutter.dev)
- [ESP32 Official Docs](https://docs.espressif.com/projects/esp-idf/en/latest/esp32/)

---

## 🎯 Next Steps

1. **Immediate**: Follow `QUICK_START.md` (30 min)
2. **Detailed**: Read respective setup guides for each component
3. **Advanced**: Customize Firebase rules, add more sensors, implement OTA updates
4. **Production**: Implement proper authentication, encryption, and logging

---

## 📞 Support

If you encounter issues:
1. Check relevant troubleshooting guide (see list above)
2. Verify credentials (email, password, WiFi SSID)
3. Check Serial Monitor / App logs
4. Refer to resource links above

---

## 📄 License & Credits

Project: IoT Smart Monitoring System
Created: December 2025
Status: ✅ Working & Tested

---

**Ready to start? → Open `QUICK_START.md`**
