#pragma once
#include <Arduino.h>
#include <Wire.h>
#include <hardware/gpio.h>
#if !defined(PICO_RP2350) || !PICO_RP2350 || !defined(PICO_RP2350A) || PICO_RP2350A
#error Select the 48-pin-GPIO RP2350B build variant
#endif

inline void releaseHostSPI() {
  for (unsigned p = 16; p <= 21; ++p) {
    gpio_init(p);
    gpio_set_dir(p, GPIO_IN);
    gpio_disable_pulls(p);
  }
}

inline void hostBus() {
  Wire.setSDA(4);
  Wire.setSCL(5);
  Wire.begin();
  Wire.setClock(100000);
  Wire.setTimeout(30);
}

// Discard a whole oversized or non-ASCII frame, including its tail.
class LineReader {
  char data[192]{};
  size_t used = 0;
  bool bad = false;
public:
  using Handler = void (*)(const char*, Stream&);
  void pump(Stream& io, Handler handler) {
    while (io.available()) {
      int c = io.read();
      if (c == '\n' || c == '\r') {
        if (bad) io.println("ERR line");
        else if (used) {
          data[used] = 0;
          handler(data, io);
        }
        used = 0;
        bad = false;
      } else if (c >= 32 && c <= 126 && used < sizeof(data)-1) {
        data[used++] = char(c);
      } else bad = true;
    }
  }
};

inline void drainInput(Stream& port) {
  for (int count = 0; count < 256 && port.available(); ++count) port.read();
}

inline bool readFrame(Stream& port, char* dst, size_t capacity, uint32_t limitMs,
                      char terminator) {
  size_t n = 0;
  uint32_t start = millis();
  while (millis() - start < limitMs) {
    if (!port.available()) { delayMicroseconds(50); continue; }
    int c = port.read();
    if ((c == '\r' || c == '\n') && !n) continue;
    if (c == terminator && n) { dst[n] = 0; return true; }
    if (c < 32 || c > 126 || n+1 >= capacity) return false;
    dst[n++] = char(c);
  }
  return false;
}

inline bool readReg(uint8_t address, uint8_t reg, uint8_t* data, size_t n) {
  Wire.beginTransmission(address);
  Wire.write(reg);
  if (Wire.endTransmission(false) || Wire.requestFrom(address, n) != n) return false;
  for (size_t i=0; i<n; ++i) data[i] = uint8_t(Wire.read());
  return true;
}
