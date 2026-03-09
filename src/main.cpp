#include <Arduino.h>
#include <WiFi.h>
#include <WiFiUdp.h>
#include <ArduinoOTA.h>
#include <FastLED.h>
#include <OSCMessage.h>
#include <OSCBundle.h>

#include "config.h"

CRGB leds[NUM_LEDS];
WiFiUDP udp;
WiFiUDP logUdp;
uint32_t frameCount = 0;
IPAddress logDest;

void udpLog(const char* fmt, ...) {
    char buf[256];
    va_list args;
    va_start(args, fmt);
    vsnprintf(buf, sizeof(buf), fmt, args);
    va_end(args);

    Serial.print(buf);

    if (logDest) {
        logUdp.beginPacket(logDest, LOG_PORT);
        logUdp.print(buf);
        logUdp.endPacket();
    }
}

void onLeds(OSCMessage &msg) {
    if (msg.size() < 1 || !msg.isBlob(0)) return;

    int blobLen = msg.getBlobLength(0);
    if (blobLen != NUM_LEDS * 3) {
        udpLog("Bad blob size: %d (expected %d)\n", blobLen, NUM_LEDS * 3);
        return;
    }

    uint8_t buf[NUM_LEDS * 3];
    msg.getBlob(0, buf, blobLen);

    for (int i = 0; i < NUM_LEDS; i++) {
        leds[i].r = buf[i * 3];
        leds[i].g = buf[i * 3 + 1];
        leds[i].b = buf[i * 3 + 2];
    }

    FastLED.show();
    frameCount++;
}

void onSolidRgb(OSCMessage &msg) {
    if (msg.size() < 3) return;
    CRGB color(
        constrain(msg.getInt(0), 0, 255),
        constrain(msg.getInt(1), 0, 255),
        constrain(msg.getInt(2), 0, 255)
    );
    fill_solid(leds, NUM_LEDS, color);
    FastLED.show();
    udpLog("Solid RGB: %d,%d,%d\n", color.r, color.g, color.b);
}

void onSolidHsv(OSCMessage &msg) {
    if (msg.size() < 3) return;
    CHSV hsv(
        constrain(msg.getInt(0), 0, 255),
        constrain(msg.getInt(1), 0, 255),
        constrain(msg.getInt(2), 0, 255)
    );
    fill_solid(leds, NUM_LEDS, CRGB(hsv));
    FastLED.show();
    udpLog("Solid HSV: %d,%d,%d\n", hsv.h, hsv.s, hsv.v);
}

void onBrightness(OSCMessage &msg) {
    if (msg.size() < 1 || !msg.isInt(0)) return;
    int val = msg.getInt(0);
    FastLED.setBrightness(constrain(val, 0, 255));
    FastLED.show();
    udpLog("Brightness: %d\n", val);
}

void setup() {
    Serial.begin(115200);
    delay(500);

    // FastLED
    FastLED.addLeds<APA102HD, DATA_PIN, CLOCK_PIN, BGR>(leds, NUM_LEDS);
    FastLED.setBrightness(BRIGHTNESS);
    FastLED.clear(true);

    // WiFi
    udpLog("Connecting to %s", WIFI_SSID);
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");  // no WiFi yet, serial only
    }
    udpLog("\nConnected! IP: %s\n", WiFi.localIP().toString().c_str());

    // OTA
    ArduinoOTA.setHostname("esp32");
    ArduinoOTA.onStart([]() {
        FastLED.clear(true);
        udpLog("OTA update starting...\n");
    });
    ArduinoOTA.onEnd([]() {
        udpLog("OTA done!\n");
    });
    ArduinoOTA.onError([](ota_error_t error) {
        udpLog("OTA error [%u]\n", error);
    });
    ArduinoOTA.begin();

    // UDP / OSC
    udp.begin(OSC_PORT);
    udpLog("OSC listening on port %d\n", OSC_PORT);
}


uint32_t packetCount = 0;
uint32_t errorCount = 0;
unsigned long lastStatsTime = 0;

void loop() {
    ArduinoOTA.handle();

    int packetSize = udp.parsePacket();
    if (packetSize > 0) {
        packetCount++;

        if (!logDest) {
            logDest = udp.remoteIP();
            udpLog("Log target: %s:%d\n", logDest.toString().c_str(), LOG_PORT);
        }

        OSCMessage msg;
        while (packetSize--) {
            msg.fill(udp.read());
        }

        if (!msg.hasError()) {
            msg.dispatch("/leds", onLeds);
            msg.dispatch("/solid/rgb", onSolidRgb);
            msg.dispatch("/solid/hsv", onSolidHsv);
            msg.dispatch("/brightness", onBrightness);
        } else {
            errorCount++;
        }
    }

    unsigned long now = millis();
    if (now - lastStatsTime >= 10000) {
        udpLog("[stats] packets=%u frames=%u errors=%u (10s)\n",
                      packetCount, frameCount, errorCount);
        packetCount = 0;
        frameCount = 0;
        errorCount = 0;
        lastStatsTime = now;
    }
}

// Test pattern: single LED bouncing back and forth
// int pos = 0;
// int dir = 1;
//
// void loop() {
//     FastLED.clear();
//     leds[pos] = CRGB::White;
//     FastLED.show();
//
//     pos += dir;
//     if (pos >= NUM_LEDS - 1 || pos <= 0) dir = -dir;
//
//     delay(20);
// }

