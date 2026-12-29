import network
import ujson
import urequests
from machine import Pin, PWM, I2C, time_pulse_us
from time import sleep_ms, sleep_us, ticks_ms, ticks_diff

# Konfig WiFi
WIFI_SSID = "Wokwi-GUEST"
WIFI_PASSWORD = ""

# Konfig Firebase (ganti API_KEY, EMAIL, PASSWORD_AUTH dengan milik tim saat uji)
API_KEY = "ISI_WEB_API_KEY_ANDA"
DATABASE_URL = "https://t2-chv-iot-uas-7588f-default-rtdb.asia-southeast1.firebasedatabase.app/"
EMAIL = "EMAIL_AKUN_TIM"
PASSWORD_AUTH = "PASSWORD_AKUN_TIM"
FIREBASE_PATH = "iot/t2-chv"

# Konfig Pin ESP32
PIN_TRIG_TANGAN = 5
PIN_ECHO_TANGAN = 18
PIN_TRIG_ISI = 19
PIN_ECHO_ISI = 23
PIN_SERVO = 13
PIN_LED_R = 25
PIN_LED_G = 26
PIN_LED_B = 27
PIN_BUZZER = 14
PIN_BUTTON = 33
PIN_SDA = 21
PIN_SCL = 22

# Konfig Parameter Sistem
T_MAX = 30.0
T_MIN = 3.0
JARAK_DETEKSI_TANGAN = 15.0
BATAS_HAMPIR_PENUH = 50
BATAS_PENUH = 80
SUDUT_TUTUP = 0
SUDUT_BUKA = 100
WAKTU_TUTUP_MS = 4000
JEDA_SETTLE_TUTUP_MS = 500
INTERVAL_KIRIM_MS = 5000
INTERVAL_PERINTAH_MS = 2000
INTERVAL_RECONNECT_MS = 10000

# Konfig Sensor Ultrasonik
trig_tangan = Pin(PIN_TRIG_TANGAN, Pin.OUT)
echo_tangan = Pin(PIN_ECHO_TANGAN, Pin.IN)
trig_isi = Pin(PIN_TRIG_ISI, Pin.OUT)
echo_isi = Pin(PIN_ECHO_ISI, Pin.IN)
trig_tangan.value(0)
trig_isi.value(0)

# Konfig LED RGB
led_r = Pin(PIN_LED_R, Pin.OUT)
led_g = Pin(PIN_LED_G, Pin.OUT)
led_b = Pin(PIN_LED_B, Pin.OUT)


def atur_led(merah, hijau, biru):
    led_r.value(merah)
    led_g.value(hijau)
    led_b.value(biru)


# Konfig Servo SG90
servo = PWM(Pin(PIN_SERVO), freq=50)


def atur_servo(sudut):
    pulsa = 500 + (sudut / 180) * 1900
    duty = int((pulsa / 20000) * 65535)
    servo.duty_u16(duty)


# Konfig Buzzer (non-blocking)
buzzer = PWM(Pin(PIN_BUZZER), freq=2000)
buzzer.duty_u16(0)
buzzer_langkah = 0
buzzer_waktu = 0


def mulai_buzzer():
    global buzzer_langkah, buzzer_waktu
    buzzer_langkah = 6  # 3x ON + 3x OFF
    buzzer_waktu = ticks_ms()
    buzzer.duty_u16(32768)


def update_buzzer(sekarang):
    global buzzer_langkah, buzzer_waktu
    if buzzer_langkah <= 0:
        return
    if ticks_diff(sekarang, buzzer_waktu) >= 150:
        buzzer_langkah -= 1
        buzzer_waktu = sekarang
        if buzzer_langkah > 0 and buzzer_langkah % 2 == 0:
            buzzer.duty_u16(32768)
        else:
            buzzer.duty_u16(0)


# Konfig Pushbutton
button = Pin(PIN_BUTTON, Pin.IN, Pin.PULL_UP)


# Konfig Driver LCD 1602 I2C
class LCD1602:
    def __init__(self, i2c, address):
        self.i2c = i2c
        self.address = address
        self.backlight = 0x08
        sleep_ms(50)
        self.write4(0x30)
        sleep_ms(5)
        self.write4(0x30)
        sleep_us(150)
        self.write4(0x30)
        sleep_us(150)
        self.write4(0x20)
        sleep_us(150)
        self.command(0x28)
        self.command(0x0C)
        self.command(0x06)
        self.clear()

    def expander(self, data):
        self.i2c.writeto(self.address, bytes([data | self.backlight]))

    def pulse(self, data):
        self.expander(data | 0x04)
        sleep_us(1)
        self.expander(data & ~0x04)
        sleep_us(50)

    def write4(self, data):
        data = data & 0xF0
        self.expander(data)
        self.pulse(data)

    def send(self, value, mode):
        high = value & 0xF0
        low = (value << 4) & 0xF0
        data = high | mode | self.backlight
        self.expander(data)
        self.pulse(data)
        data = low | mode | self.backlight
        self.expander(data)
        self.pulse(data)

    def command(self, value):
        self.send(value, 0)

    def character(self, value):
        self.send(ord(value), 1)

    def clear(self):
        self.command(0x01)
        sleep_ms(2)

    def text(self, message, row):
        self.command(0x80 if row == 0 else 0xC0)
        message = str(message)[:16]
        message = message + (" " * (16 - len(message)))
        for char in message:
            self.character(char)


# Konfig Koneksi I2C & LCD
i2c = I2C(0, sda=Pin(PIN_SDA), scl=Pin(PIN_SCL), freq=100000)
lcd = None

try:
    devices = i2c.scan()
    print("[T2-CHV] Perangkat I2C:", devices)
    if 0x27 in devices:
        lcd_address = 0x27
    elif 0x3F in devices:
        lcd_address = 0x3F
    elif len(devices) > 0:
        lcd_address = devices[0]
    else:
        lcd_address = None

    if lcd_address is not None:
        lcd = LCD1602(i2c, lcd_address)
        lcd.text("T2-CHV Chaviten", 0)
        lcd.text("Menghubungkan...", 1)
except Exception as error:
    lcd = None
    print("[T2-CHV] Kesalahan LCD:", error)


# Konfig Fungsi WiFi
sta = network.WLAN(network.STA_IF)
sta.active(True)


def konek_wifi(timeout_percobaan=20):
    if sta.isconnected():
        return True
    print("[T2-CHV] Menghubungkan WiFi", end="")
    try:
        sta.connect(WIFI_SSID, WIFI_PASSWORD)
        percobaan = 0
        while not sta.isconnected() and percobaan < timeout_percobaan:
            print(".", end="")
            sleep_ms(250)
            percobaan += 1
        print()
    except OSError as e:
        print("\n[T2-CHV] WiFi connect error:", e)
        return False

    if sta.isconnected():
        print("[T2-CHV] WiFi terhubung:", sta.ifconfig()[0])
        return True
    print("[T2-CHV] WiFi gagal (mode lokal)")
    return False


# Konfig Fungsi Firebase
def firebase_login():
    if not sta.isconnected():
        return None
    url = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + API_KEY
    payload = {
        "email": EMAIL,
        "password": PASSWORD_AUTH,
        "returnSecureToken": True
    }
    r = None
    try:
        r = urequests.post(
            url,
            data=ujson.dumps(payload),
            headers={"Content-Type": "application/json"}
        )
        data = r.json()
        if r.status_code == 200 and "idToken" in data:
            print("[T2-CHV] Login Firebase berhasil")
            return data["idToken"]
        print("[T2-CHV] Login gagal:", r.status_code, data)
        return None
    except Exception as e:
        print("[T2-CHV] Login error:", e)
        return None
    finally:
        if r is not None:
            r.close()


def fb_patch(path, data, token):
    if token is None or not sta.isconnected():
        return False, None
    url = DATABASE_URL.rstrip("/") + "/" + path + ".json?auth=" + str(token)
    r = None
    try:
        r = urequests.patch(
            url,
            data=ujson.dumps(data),
            headers={"Content-Type": "application/json"}
        )
        status_code = r.status_code
        if status_code == 200:
            return True, status_code
        print("[T2-CHV] PATCH gagal HTTP:", status_code)
        return False, status_code
    except Exception as e:
        print("[T2-CHV] Gagal kirim Firebase:", e)
        return False, None
    finally:
        if r is not None:
            r.close()


def fb_get(path, token):
    if token is None or not sta.isconnected():
        return False, None, None
    url = DATABASE_URL.rstrip("/") + "/" + path + ".json?auth=" + str(token)
    r = None
    try:
        r = urequests.get(url)
        status_code = r.status_code
        if status_code == 200:
            return True, r.json(), status_code
        print("[T2-CHV] GET gagal HTTP:", status_code)
        return False, None, status_code
    except Exception as e:
        print("[T2-CHV] Gagal baca Firebase:", e)
        return False, None, None
    finally:
        if r is not None:
            r.close()


# Konfig Fungsi Sensor & Keterisian
def baca_jarak(trig, echo):
    trig.value(0)
    sleep_us(2)
    trig.value(1)
    sleep_us(10)
    trig.value(0)
    try:
        durasi = time_pulse_us(echo, 1, 30000)
        if durasi <= 0:
            return None
        jarak = (durasi * 0.0343) / 2
        if jarak < 2 or jarak > 400:
            return None
        return jarak
    except OSError:
        return None


def hitung_keterisian(jarak):
    if jarak is None:
        return None
    persen = ((T_MAX - jarak) / (T_MAX - T_MIN)) * 100
    persen = max(0, min(100, persen))
    return int(persen)


# Konfig Fungsi Tampilan LCD (dengan cache anti-kedip)
lcd_baris1_lama = ""
lcd_baris2_lama = ""


def tampilkan_lcd(persen, tutup_terbuka, hold_open):
    global lcd, lcd_baris1_lama, lcd_baris2_lama
    if lcd is None:
        return
    try:
        if hold_open:
            baris1 = "T2-CHV HOLD-OPEN"
            baris2 = "Tutup Manual..."
        else:
            if persen is None:
                baris1 = "T2-CHV Isi: ERR"
            else:
                baris1 = "T2-CHV Isi: {}%".format(persen)

            if persen is None:
                baris2 = "SENSOR ERROR"
            elif persen >= BATAS_PENUH:
                baris2 = "TEMPAT PENUH!"
            elif tutup_terbuka:
                baris2 = "Tutup: TERBUKA"
            elif persen >= BATAS_HAMPIR_PENUH:
                baris2 = "Hampir penuh"
            else:
                baris2 = "Status: KOSONG"

        if baris1 != lcd_baris1_lama:
            lcd.text(baris1, 0)
            lcd_baris1_lama = baris1
        if baris2 != lcd_baris2_lama:
            lcd.text(baris2, 1)
            lcd_baris2_lama = baris2
    except Exception as error:
        print("[T2-CHV] Error LCD:", error)
        lcd = None


# Konfig Variabel Sistem
hold_open = False
tutup_terbuka = False
jumlah_buka = 0
status_tombol_sebelumnya = 1
waktu_tekan_terakhir = 0
waktu_terakhir_tangan = 0
waktu_tutup_selesai = 0
status_penuh_sebelumnya = False
waktu_kirim_terakhir = 0
waktu_cek_perintah_terakhir = 0
waktu_reconnect_terakhir = 0
jarak_isi = None
persen = None

# Variabel Kedip LED Error Non-Blocking
waktu_kedip_terakhir = 0
interval_kedip_error_ms = 500
status_kedip_error = False

# Konfig Kondisi Awal & Koneksi
atur_led(0, 0, 0)
atur_servo(SUDUT_TUTUP)
print("[T2-CHV] Sistem Tempat Sampah Otomatis Dimulai")

wifi_ok = konek_wifi()
ID_TOKEN = firebase_login() if wifi_ok else None

if ID_TOKEN is not None:
    # Baca nilai awal jumlah_buka agar tidak ter-reset ke 0 saat reboot
    ok, data_awal, _ = fb_get(FIREBASE_PATH, ID_TOKEN)
    if ok:
        if isinstance(data_awal, dict):
            jb_awal = data_awal.get("jumlah_buka")
            if isinstance(jb_awal, int) and jb_awal >= 0:
                jumlah_buka = jb_awal
                print("[T2-CHV] Sinkron jumlah_buka awal:", jumlah_buka)
            kontrol_awal = data_awal.get("kontrol")
            if not isinstance(kontrol_awal, dict) or "buka" not in kontrol_awal:
                fb_patch(FIREBASE_PATH, {"kode_tim": "T2-CHV", "kontrol": {"buka": False}}, ID_TOKEN)
        elif data_awal is None:
            fb_patch(FIREBASE_PATH, {"kode_tim": "T2-CHV", "kontrol": {"buka": False}}, ID_TOKEN)

# Konfig Program Utama
while True:
    sekarang = ticks_ms()

    # Auto-reconnect WiFi & refresh token Firebase jika putus
    if (not sta.isconnected() or ID_TOKEN is None) and ticks_diff(sekarang, waktu_reconnect_terakhir) >= INTERVAL_RECONNECT_MS:
        waktu_reconnect_terakhir = sekarang
        if not sta.isconnected():
            konek_wifi(timeout_percobaan=6)
        if sta.isconnected() and ID_TOKEN is None:
            ID_TOKEN = firebase_login()

    # Update buzzer non-blocking
    update_buzzer(sekarang)

    # Konfig Tombol Lokal HOLD-OPEN
    status_tombol = button.value()
    if (
        status_tombol_sebelumnya == 1
        and status_tombol == 0
        and ticks_diff(sekarang, waktu_tekan_terakhir) > 250
    ):
        hold_open = not hold_open
        waktu_tekan_terakhir = sekarang
        print("[T2-CHV] Mode:", "HOLD-OPEN" if hold_open else "AUTO")
        if ID_TOKEN is not None:
            ok, kode = fb_patch(FIREBASE_PATH + "/kontrol", {"buka": hold_open}, ID_TOKEN)
            if kode == 401:
                ID_TOKEN = firebase_login()
    status_tombol_sebelumnya = status_tombol

    # Konfig Baca Sensor Isi (Freeze Rule + jeda settle 500 ms setelah tutup)
    sudah_settle = ticks_diff(sekarang, waktu_tutup_selesai) >= JEDA_SETTLE_TUTUP_MS
    if not hold_open and not tutup_terbuka and sudah_settle:
        jarak_isi = baca_jarak(trig_isi, echo_isi)
        persen = hitung_keterisian(jarak_isi)
        sleep_ms(60)

    # Konfig Baca Sensor Tangan
    jarak_tangan = baca_jarak(trig_tangan, echo_tangan)
    if jarak_tangan is not None and jarak_tangan <= JARAK_DETEKSI_TANGAN:
        waktu_terakhir_tangan = ticks_ms()

    # Konfig Logika Buka Tutup Servo
    if hold_open:
        perintah_buka = True
    elif (
        waktu_terakhir_tangan != 0
        and ticks_diff(ticks_ms(), waktu_terakhir_tangan) < WAKTU_TUTUP_MS
    ):
        perintah_buka = True
    else:
        perintah_buka = False

    if perintah_buka != tutup_terbuka:
        tutup_terbuka = perintah_buka
        if tutup_terbuka:
            atur_servo(SUDUT_BUKA)
            jumlah_buka += 1
            print("[T2-CHV] Tutup TERBUKA (total:", jumlah_buka, ")")
        else:
            atur_servo(SUDUT_TUTUP)
            waktu_tutup_selesai = ticks_ms()
            print("[T2-CHV] Tutup TERTUTUP")

    # Konfig Indikator LED RGB
    if persen is None:
        if ticks_diff(sekarang, waktu_kedip_terakhir) >= interval_kedip_error_ms:
            waktu_kedip_terakhir = sekarang
            status_kedip_error = not status_kedip_error
        atur_led(1 if status_kedip_error else 0, 0, 0)  # Merah berkedip: Sensor Error
    elif persen >= BATAS_PENUH:
        atur_led(1, 0, 0)  # Merah solid: Penuh
    elif persen >= BATAS_HAMPIR_PENUH:
        atur_led(1, 1, 0)  # Kuning: Hampir Penuh
    else:
        atur_led(0, 1, 0)  # Hijau: Kosong

    # Konfig Alarm Buzzer Penuh (non-blocking)
    if persen is not None and not hold_open:
        status_penuh = persen >= BATAS_PENUH
        if status_penuh and not status_penuh_sebelumnya:
            print("[T2-CHV] PERINGATAN: TEMPAT PENUH")
            mulai_buzzer()
        status_penuh_sebelumnya = status_penuh

    # Konfig Update LCD
    tampilkan_lcd(persen, tutup_terbuka, hold_open)

    # Konfig Kirim Data ke Firebase (Tiap 5 Detik)
    if ID_TOKEN is not None and ticks_diff(ticks_ms(), waktu_kirim_terakhir) >= INTERVAL_KIRIM_MS:
        waktu_kirim_terakhir = ticks_ms()
        if persen is None:
            status_teks = "SENSOR ERROR"
        elif persen >= BATAS_PENUH:
            status_teks = "PENUH"
        elif persen >= BATAS_HAMPIR_PENUH:
            status_teks = "HAMPIR PENUH"
        else:
            status_teks = "KOSONG"

        payload = {
            "kode_tim": "T2-CHV",
            "keterisian": persen if persen is not None else -1,
            "status": status_teks,
            "jumlah_buka": jumlah_buka,
            "mode": "HOLD-OPEN" if hold_open else "AUTO",
            "timestamp": {".sv": "timestamp"}
        }
        ok, kode = fb_patch(FIREBASE_PATH, payload, ID_TOKEN)
        if ok:
            print("[T2-CHV] Kirim Firebase:", payload)
        elif kode == 401:
            ID_TOKEN = firebase_login()

    # Konfig Baca Perintah dari Firebase (Tiap 2 Detik)
    if ID_TOKEN is not None and ticks_diff(ticks_ms(), waktu_cek_perintah_terakhir) >= INTERVAL_PERINTAH_MS:
        waktu_cek_perintah_terakhir = ticks_ms()
        ok, perintah_remote, kode = fb_get(FIREBASE_PATH + "/kontrol/buka", ID_TOKEN)
        if kode == 401:
            ID_TOKEN = firebase_login()
        elif ok:
            if perintah_remote is True and not hold_open:
                hold_open = True
                print("[T2-CHV] Perintah Firebase: HOLD-OPEN")
            elif perintah_remote is False and hold_open:
                hold_open = False
                print("[T2-CHV] Perintah Firebase: AUTO")
            elif perintah_remote not in (True, False, None):
                print("[T2-CHV] Perintah tidak valid ditolak:", perintah_remote)

    sleep_ms(100)