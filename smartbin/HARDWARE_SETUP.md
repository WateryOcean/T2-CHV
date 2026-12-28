# Hardware Setup Guide - Smart Monitoring System

## Komponen yang Diperlukan

### 1. Microcontroller
- **ESP32 Development Board** (dengan USB-C atau micro-USB)
- Alternatif: ESP32-S3, ESP32-C3 (perlu sesuaikan pin config)
- Voltage: 5V USB atau 3.3V external

### 2. Sensor Suhu & Kelembaban
- **DHT22 (AM2302)** atau DHT11
- Output: 3-pin header (VCC, GND, DATA)
- Spec: Operating range -40~80°C, 0-100% RH
- Accuracy: ±0.5°C, ±2% RH (DHT22)

### 3. Sensor Cahaya
- **LDR (Light Dependent Resistor)** 5mm
- Resistance: ~200Ω (terang) - ~200kΩ (gelap)
- atau: **LDR Module** (sudah ada resistor, output analog)

### 4. Output (LED)
- **LED 3mm** atau 5mm (warna sesuai pilihan)
- Voltage: 2V forward (typical)
- Current: 20mA (típico)

### 5. Komponen Pasif
- **Resistor 220Ω** (untuk LED current limiting) - 2 buah
- **Resistor 10kΩ** (pull-down LDR) - 1 buah
- **Resistor 4.7kΩ** (pull-up DHT DATA) - 1 buah
- **Capacitor 100nF** (decoupling DHT) - optional
- **Breadboard** 830 holes atau lebih
- **Jumper wires** male-to-male dan male-to-female (mix)

### 6. Kabel & Power
- **USB cable** (tipe sesuai ESP32: USB-C atau micro-USB)
- **Power supply** 5V 2A (jika tidak pakai USB)
- **Multimeter** (untuk testing voltage/continuity)

---

## Wiring Diagram & Pinout

### ESP32 Pin Assignments:

```
┌─────────────────────────────────────┐
│   ESP32 DevKit Pinout (30 pin)      │
├─────────────────────────────────────┤
│           Pin Mapping               │
│ GPIO4   = DHT22 DATA (dengan pull-up)
│ GPIO34  = LDR input (analog ADC)
│ GPIO2   = LED control (output)
│ GND     = Common ground (all sensors + LED)
│ 3.3V    = DHT22 VCC
│ 5V      = LDR VCC + LED power (via 220Ω resistor)
└─────────────────────────────────────┘

Detailed pinout (dari top):
┌────────────────────┐
│ ESP32 Dev Board    │
├────────────────────┤
│ 3V3  ─────────────────→ DHT22 VCC
│ GND ─ ─ ─┐
│ 36  │    │
│ 39  │    │
│ 34  ├─→ LDR output (ADC)
│ 35  │    │
│ 32  │    │
│ 33  │    │
│ 25  │    │
│ 26  │    │
│ 27  │    │
│ 14  │    │
│ 12  │    │
│ GND ┼────┴──→ All sensors GND
│ 13  │
│ 9   │
│ 10  │
│ 11  │
│ 6   │
│ 7   │
│ 8   │
│ 19  │
│ 18  │
│ 5   │
│ 17  │
│ 16  │
│ 4   ├─→ DHT22 DATA (+ 4.7kΩ pull-up to 3.3V)
│ 0   │
│ 2   ├─→ LED + (via 220Ω resistor)
│ 15  │
│ 13  │
│ 12  │
│ 14  │
└────────────────────┘
```

---

## Step-by-Step Wiring Instructions

### 1. DHT22 Sensor Connection

**Komponen:**
- DHT22 sensor (3-pin header)
- Resistor 4.7kΩ (pull-up)
- Capacitor 100nF (optional, untuk noise filtering)

**Langkah:**

a) **DHT22 Pinout:**
```
DHT22 (lihat label di belakang):
PIN 1 = VCC    (kiri)
PIN 2 = DATA   (tengah)
PIN 3 = GND    (kanan)
PIN 4 = tidak digunakan
```

b) **Koneksi:**
```
DHT22 PIN 1 (VCC) ──→ ESP32 3V3 (pin atas kiri)
DHT22 PIN 2 (DATA) ──→ ESP32 GPIO4
                       dengan pull-up resistor 4.7kΩ ke 3.3V
DHT22 PIN 3 (GND) ──→ ESP32 GND

Resistor 4.7kΩ:
  3.3V ──[4.7kΩ]──┬──→ GPIO4
                  │
              DHT22 DATA
```

c) **Testing:**
- Gunakan multimeter: cek voltage pada DHT22 PIN 1 = 3.3V
- Cek continuity antara DHT22 PIN 3 dan GND
- Serial Monitor (baud 115200): harusnya baca suhu & kelembaban dalam 2 detik

---

### 2. LDR (Light Sensor) Connection

**Komponen:**
- LDR (Light Dependent Resistor) 5mm
- Resistor 10kΩ (pull-down)

**Langkah:**

a) **LDR wiring:**
```
Breadboard layout:
┌────────────────────┐
│ + (5V rail)        │
├──[LDR]──┬──→ GPIO34 (ADC input)
│         │
│      [10kΩ resistor]
│         │
│        GND rail
└────────────────────┘

Koneksi detail:
5V ──[LDR]──┬──[10kΩ]──→ GND
            │
        GPIO34
```

b) **Testing:**
- Terangi sensor dengan lampu → nilai LDR harus naik (2000-4095)
- Gelap/tutupi sensor → nilai LDR turun (0-1000)
- Serial Monitor: "LDR: 2048" (contoh)

---

### 3. LED Control

**Komponen:**
- LED 3mm (warna pilihan)
- Resistor 220Ω (current limiting)

**Langkah:**

a) **LED polarity (penting!):**
```
LED memiliki 2 kaki:
- PANJANG (anode) = + (positif)
- PENDEK (cathode) = - (negatif)

Jangan terbalik, atau LED akan rusak!
```

b) **Koneksi:**
```
Breadboard:
GPIO2 ──[220Ω resistor]──┬──[LED +]──→ 5V
                         │
                         └──→ LED -  (kaki pendek) ke GND
```

c) **Alternative wiring (jika menggunakan transistor untuk high-power LED):**
```
GPIO2 ──[1kΩ]──┬──→ Base transistor NPN (2N2222 atau BC547)
               │
     Collector → [LED + via 220Ω] ──→ 12V
     Emitter   → GND

Ini digunakan jika LED membutuhkan current > 40mA
```

d) **Testing:**
- Upload firmware
- Serial Monitor: "✓ LED dinyalakan" = GPIO2 HIGH (LED nyala)
- Tekan tombol di Flutter app → LED harus nyala/mati
- Gunakan multimeter: cek GPIO2 voltage (HIGH=3.3V, LOW=0V)

---

## Complete Breadboard Layout Example

```
        ESP32 Board
         ────────
         │GND │
         │    │
    ┌────┴────┴─────┐
    │ Breadboard    │
    │               │
5V ─┼─[+]───────┐   │
    │           │   │
GND─┼─[-]───┬───┤   │
    │       │   │   │
3.3V┼───────┤   │   │
    │       │   │   │
    │ ┌─────┴─┐ │   │
    │ │[LDR] ││ │   │
    │ │[10kΩ]││ │   │
    │ └──┬────┘ │   │
    │    │┌────┐│   │
    │ ┌──┤[LED]││   │
    │ │[220Ω] ││   │
    │ │┌──────┐│   │
    │ ││DHT22 ││   │
    │ ││[4.7k]││   │
    │ └──────┘│   │
    │         │   │
    └─────────┴───┘
                ↓
           ESP32: GPIO4, GPIO34, GPIO2, GND, 3.3V, 5V
```

---

## Safety Precautions

1. **Cek polarity sebelum power on:**
   - LED: long leg = +, short leg = -
   - DHT22: lihat label PIN 1, PIN 2, PIN 3
   - LDR: tidak polarized, bisa di-reverse

2. **Jangan exceed pin current:**
   - ESP32 GPIO max: 40mA per pin
   - Gunakan resistor 220Ω untuk LED (tidak boleh kurang dari 150Ω)
   - Gunakan transistor jika LED membutuhkan > 40mA

3. **Power supply:**
   - Gunakan USB 5V berkualitas (min 2A)
   - Jangan share power untuk sensor & actuator (bisa cause noise)

4. **Overheating:**
   - Resistor 220Ω tidak akan panas untuk LED 20mA
   - Jika resistor panas, ada short circuit

5. **Before Upload:**
   - Disconnect USB
   - Cek semua wiring
   - Cek no jumper wires melintang (short circuit)
   - Lalu connect USB kembali

---

## Troubleshooting Hardware Issues

### DHT22 not reading (Serial: "ERROR Gagal membaca DHT22")

**Possible causes:**
- Pin DATA tidak terhubung dengan benar
- Pull-up resistor 4.7kΩ tidak ada atau tidak terhubung
- DHT22 rusak (jarang, tapi mungkin)
- Pin GPIO4 sudah digunakan device lain

**Fix:**
```
1. Multimeter: cek voltage pada DHT22 PIN 1 = 3.3V
2. Cek resistor 4.7kΩ terhubung antara GPIO4 dan 3.3V
3. Ganti DHT sensor
4. Coba pin GPIO lain (misal GPIO5) dan update #define DHTPIN 5
```

### LDR always reads 0 atau 4095

**Possible causes:**
- LDR terbalik
- Pull-down resistor missing/broken
- ADC pin tidak terhubung dengan benar

**Fix:**
```
1. Cek resistor 10kΩ terhubung ke GND
2. Cek LDR terhubung antara 5V dan GPIO34
3. Gunakan multimeter: cek voltage pada GPIO34 (harus antara 0-3.3V)
4. Coba sensor berbeda
```

### LED tidak nyala / tidak mati

**Possible causes:**
- LED terbalik
- GPIO2 tidak output
- LED rusak
- Resistor 220Ω terlalu besar (LED terlalu redup)

**Fix:**
```
1. Balik LED (tukar + dan -)
2. Cek multimeter pada GPIO2: HIGH = 3.3V, LOW = 0V
3. Ganti LED dengan yang baru
4. Gunakan resistor 150Ω-220Ω (jangan > 330Ω)
```

### No Serial Output (blank Serial Monitor)

**Possible causes:**
- Board tidak terdeteksi
- USB driver tidak installed
- Baud rate salah (harus 115200)
- Firmware tidak upload dengan benar

**Fix:**
```
1. Arduino IDE → Tools → Port → Pilih COM port
2. Arduino IDE → Tools → Board → Select "ESP32 Dev Module"
3. Upload ulang firmware
4. Buka Serial Monitor → Set baud 115200
```

---

## Bill of Materials (BOM)

| Qty | Component | Spec | Estimate Price |
|-----|-----------|------|-----------------|
| 1 | ESP32 Dev Board | 30-pin, USB-C/micro | $8-12 |
| 1 | DHT22 Sensor | 3-pin header | $5-8 |
| 1 | LDR 5mm | Light sensor | $0.50-1 |
| 1 | LED 3mm | Any color | $0.10-0.50 |
| 1 | Resistor 220Ω | 1/4W | $0.05 |
| 1 | Resistor 10kΩ | 1/4W | $0.05 |
| 1 | Resistor 4.7kΩ | 1/4W | $0.05 |
| 1 | Breadboard 830 | Solderless | $3-5 |
| 1 | Jumper wires set | Mixed lengths | $2-3 |
| 1 | USB cable | Type sesuai ESP32 | $2-3 |
| **Total** | | | **$20-35** |

---

## Next Steps

1. ✓ Gather all components
2. ✓ Solder or breadboard connections
3. ✓ Test each sensor individually:
   - DHT22: multimeter voltage + serial output
   - LDR: multimeter voltage + serial value
   - LED: multimeter GPIO2 voltage
4. ✓ Upload firmware to ESP32
5. ✓ Monitor Serial output for errors
6. ✓ Test integration with Flutter app (LED control)
7. ✓ Deploy to permanent location (if needed)

---

## Support & Resources

- ESP32 Pinout: https://lastminuteengineers.com/esp32-pinout-reference/
- DHT22 Datasheet: https://www.adafruit.com/datasheets/DHT22.pdf
- Firebase ESP32: https://github.com/mobizt/Firebase-ESP32
- Arduino IDE Download: https://www.arduino.cc/en/software
