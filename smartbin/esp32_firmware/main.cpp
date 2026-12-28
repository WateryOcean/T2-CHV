#include <WiFi.h>
#include <Firebase_ESP_Client.h>
#include <DHT.h>

#include "addons/RTDBHelper.h"

#define WIFI_SSID "SSIDWIFI"
#define WIFI_PASSWORD "PASSWORDWIFI"

#define API_KEY "API_FIREBASE"
#define DATABASE_URL "https://yourproject-default-rtdb.firebaseio.com"

#define FIREBASE_USER "userauth"
#define FIREBASE_PASSWORD "passwordauth"

#define DHTPIN 4
#define DHTTYPE DHT22

DHT dht(DHTPIN, DHTTYPE);

#define LDR_PIN 34
#define LED_PIN 2

FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;

bool firebaseAuthenticated = false;
String currentLedState = "UNKNOWN";

unsigned long lastSensorReadTime = 0;
const unsigned long SENSOR_READ_INTERVAL_MS = 5000;

unsigned long lastLedCheckTime = 0;
const unsigned long LED_CHECK_INTERVAL_MS = 2000;

void setup()
{
    Serial.begin(115200);
    delay(100);

    Serial.println("\n=================================");
    Serial.println("  IoT Smart Monitoring System");
    Serial.println("=================================\n");

    Serial.println("[INIT] Menginisialisasi sensor DHT...");
    dht.begin();

    Serial.println("[INIT] Menginisialisasi LED...");
    pinMode(LED_PIN, OUTPUT);
    digitalWrite(LED_PIN, LOW);

    Serial.println("\n[WiFi] Menghubungkan ke WiFi...");
    Serial.print("[WiFi] SSID: ");
    Serial.println(WIFI_SSID);

    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

    int wifiAttempts = 0;
    while (WiFi.status() != WL_CONNECTED && wifiAttempts < 40)
    {
        delay(500);
        Serial.print(".");
        wifiAttempts++;
    }

    if (WiFi.status() == WL_CONNECTED)
    {
        Serial.println("\n[WiFi] ✓ Terhubung!");
        Serial.print("[WiFi] IP Address: ");
        Serial.println(WiFi.localIP());
        Serial.print("[WiFi] Signal Strength: ");
        Serial.print(WiFi.RSSI());
        Serial.println(" dBm");
    }
    else
    {
        Serial.println("\n[WiFi] ✗ Gagal terhubung!");
        Serial.println("[WiFi] Restart dalam 5 detik...");
        delay(5000);
        ESP.restart();
    }
    Serial.println("\n[Firebase] Menginisialisasi konfigurasi...");

    config.api_key = API_KEY;
    config.database_url = DATABASE_URL;
    config.timeout.serverResponse = 15 * 1000;
    config.timeout.socketConnection = 10 * 1000;
    auth.user.email = FIREBASE_USER;
    auth.user.password = FIREBASE_PASSWORD;

    Firebase.begin(&config, &auth);
    Firebase.reconnectWiFi(true);

    fbdo.setBSSLBufferSize(4096, 1024);

    Serial.println("[Firebase] ✓ Konfigurasi selesai");
    Serial.println("[Firebase] Menunggu autentikasi...");

    int fbAttempts = 0;
    while (!Firebase.ready() && fbAttempts < 30)
    {
        Serial.print(".");
        delay(1000);
        fbAttempts++;
    }

    if (Firebase.ready())
    {
        Serial.println("\n[Firebase] ✓ Autentikasi berhasil!");
        firebaseAuthenticated = true;
    }
    else
    {
        Serial.println("\n[Firebase] ✗ Autentikasi gagal!");
        Serial.println("[Firebase] Periksa email/password atau Firebase Rules");
    }

    Serial.println("\n=================================");
    Serial.println("  Sistem Siap Beroperasi");
    Serial.println("=================================\n");

    delay(1000);
}

void loop()
{

    if (WiFi.status() != WL_CONNECTED)
    {
        Serial.println("\n[ERROR] WiFi terputus! Reconnecting...");
        WiFi.reconnect();
        delay(5000);
        return;
    }

    if (!Firebase.ready())
    {
        if (firebaseAuthenticated)
        {
            Serial.println("[Firebase] Koneksi terputus, menunggu...");
            firebaseAuthenticated = false;
        }
        delay(1000);
        return;
    }
    else
    {
        if (!firebaseAuthenticated)
        {
            Serial.println("[Firebase] ✓ Koneksi kembali!");
            firebaseAuthenticated = true;
        }
    }

    if (millis() - lastSensorReadTime >= SENSOR_READ_INTERVAL_MS)
    {
        lastSensorReadTime = millis();

        Serial.println("\n--- Membaca Sensor ---");

        float suhu = dht.readTemperature();
        float hum = dht.readHumidity();
        int ldr = analogRead(LDR_PIN);

        if (isnan(suhu) || isnan(hum))
        {
            Serial.println("[ERROR] Gagal membaca DHT22!");
        }
        else
        {
            Serial.print("  Suhu       : ");
            Serial.print(suhu, 1);
            Serial.println("°C");

            Serial.print("  Kelembaban : ");
            Serial.print(hum, 0);
            Serial.println("%");

            // Kirim Suhu
            if (Firebase.RTDB.setFloat(&fbdo, "/iot/suhu", suhu))
            {
                Serial.println("  ✓ Suhu dikirim");
            }
            else
            {
                Serial.print("  ✗ Suhu gagal: ");
                Serial.println(fbdo.errorReason().c_str());
            }
            if (Firebase.RTDB.setFloat(&fbdo, "/iot/kelembaban", hum))
            {
                Serial.println("  ✓ Kelembaban dikirim");
            }
            else
            {
                Serial.print("  ✗ Kelembaban gagal: ");
                Serial.println(fbdo.errorReason().c_str());
            }
        }

        Serial.print("  LDR        : ");
        Serial.println(ldr);

        if (Firebase.RTDB.setInt(&fbdo, "/iot/ldr", ldr))
        {
            Serial.println("  ✓ LDR dikirim");
        }
        else
        {
            Serial.print("  ✗ LDR gagal: ");
            Serial.println(fbdo.errorReason().c_str());
        }
    }
    if (millis() - lastLedCheckTime >= LED_CHECK_INTERVAL_MS)
    {
        lastLedCheckTime = millis();

        if (Firebase.RTDB.getString(&fbdo, "/iot/led"))
        {
            String newLedState = fbdo.stringData();
            newLedState.toUpperCase();

            if (newLedState != currentLedState)
            {
                Serial.println("\n[LED] Status berubah!");
                Serial.print("  Dari: ");
                Serial.println(currentLedState);
                Serial.print("  Ke  : ");
                Serial.println(newLedState);

                if (newLedState == "ON")
                {
                    digitalWrite(LED_PIN, HIGH);
                    Serial.println("  ✓ LED dinyalakan");
                }
                else if (newLedState == "OFF")
                {
                    digitalWrite(LED_PIN, LOW);
                    Serial.println("  ✓ LED dimatikan");
                }
                else
                {
                    Serial.print("  ✗ Status tidak valid: ");
                    Serial.println(newLedState);
                }

                currentLedState = newLedState;
            }
        }
        else
        {
            Serial.print("\n[ERROR] Gagal baca LED: ");
            Serial.println(fbdo.errorReason().c_str());
        }
    }

    delay(10);
}