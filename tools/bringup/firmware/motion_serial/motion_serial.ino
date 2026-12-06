#include <Arduino.h>

// Serial is the USB data connection on J18.
unsigned long heartbeat = 0;

void setup() {
  Serial.begin(115200);
}

void loop() {
  if (Serial) {
    Serial.print("FAB motion J18 | heartbeat ");
    Serial.println(++heartbeat);
  }
  delay(1000);
}
