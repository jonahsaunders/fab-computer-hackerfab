#include <FabBench.h>

// Serial is the USB data connection on J7.
unsigned long heartbeat = 0;

void setup() {
  releaseHostSPI();
  Serial.begin(115200);
}

void loop() {
  if (Serial) {
    Serial.print("FAB backplane J7 | heartbeat ");
    Serial.println(++heartbeat);
  }
  delay(1000);
}
