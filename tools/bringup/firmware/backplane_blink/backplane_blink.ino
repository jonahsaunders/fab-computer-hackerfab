#include <FabBench.h>

// Rev 1 backplane: GPIO34 drives D9 through R53. HIGH lights the LED.
constexpr uint8_t ledPin = 34;

void setup() {
  releaseHostSPI();
  pinMode(ledPin, OUTPUT);
}

void loop() {
  digitalWrite(ledPin, HIGH);
  delay(500);
  digitalWrite(ledPin, LOW);
  delay(500);
}
