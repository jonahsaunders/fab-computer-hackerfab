#include <Arduino.h>

// Rev 1 motion: GPIO25 drives D3 through R9. HIGH lights the LED.
constexpr uint8_t ledPin = 25;

void setup() {
  pinMode(ledPin, OUTPUT);
}

void loop() {
  digitalWrite(ledPin, HIGH);
  delay(500);
  digitalWrite(ledPin, LOW);
  delay(500);
}
