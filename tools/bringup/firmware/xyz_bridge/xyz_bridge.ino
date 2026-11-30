#include <FabBench.h>
// Host J1 UART0. Use only with the matching XYZ daughterboard build.
void setup() {
  releaseHostSPI();
  Serial.begin(921600);
  Serial1.setTX(0); Serial1.setRX(1); Serial1.setFIFOSize(256); Serial1.begin(921600);
}
void loop() {
  while (Serial.available() && Serial1.availableForWrite()) Serial1.write(Serial.read());
  while (Serial1.available() && Serial.availableForWrite()) Serial.write(Serial1.read());
}
