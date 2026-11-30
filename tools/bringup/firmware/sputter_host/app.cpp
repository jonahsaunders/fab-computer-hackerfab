#include <FabBench.h>
#include <SerialPIO.h>
#include <hardware/uart.h>

// Both flow controllers use independent lines. Match their front-panel settings.
constexpr unsigned ARGON_BAUD = 19200, OXYGEN_BAUD = 19200;
constexpr unsigned PUMP_BAUD = 9600, PUMP_ID = 1;
constexpr char ARGON_ID = 'A', OXYGEN_ID = 'A';
constexpr unsigned DE = 40;
SerialPIO oxygen(25, 24, 256); // TX, RX
LineReader console;

static uint8_t checksum(const char* text) {
  uint8_t sum = 0;
  while (*text) sum += uint8_t(*text++);
  return sum;
}

static void pumpSpeed(Stream& out) {
  char body[24], telegram[32], reply[80];
  snprintf(body, sizeof(body), "%03u0030902=?", PUMP_ID);
  snprintf(telegram, sizeof(telegram), "%s%03u\r", body, unsigned(checksum(body)));
  drainInput(Serial1);
  digitalWrite(DE, HIGH);
  delayMicroseconds(3);
  Serial1.print(telegram);
  Serial1.flush();
  uart_tx_wait_blocking(uart0); // Last stop bit must leave the shifter.
  digitalWrite(DE, LOW);
  if (!readFrame(Serial1, reply, sizeof(reply), 500, '\r')) {
    out.println("ERR pump timeout/frame"); return;
  }
  out.print("PUMP "); out.println(reply); // PC validates reply fields and checksum.
}

static void flow(Stream& port, char id, Stream& out) {
  char reply[160];
  drainInput(port);
  port.write(id); port.write('\r');
  if (!readFrame(port, reply, sizeof(reply), 500, '\r')) {
    out.println("ERR MFC timeout/frame"); return;
  }
  out.print("MFC "); out.println(reply);
}

static void gauge(Stream& out) {
  constexpr uint8_t address = 0x48;
  // OS=1, AIN0-AIN1, +/-4.096 V, single shot, 128 SPS, comparator disabled.
  Wire.beginTransmission(address);
  const uint8_t cmd[] = {1, 0x83, 0x83};
  Wire.write(cmd, sizeof(cmd));
  if (Wire.endTransmission()) { out.println("ERR ADC write"); return; }
  uint8_t data[2]; uint32_t start = millis();
  do {
    delay(2);
    if (!readReg(address, 1, data, 2)) { out.println("ERR ADC config"); return; }
    if ((data[0] & 0x7f) != 3 || data[1] != 0x83) { out.println("ERR ADC mode"); return; }
    if (data[0] & 0x80) {
      if (!readReg(address, 0, data, 2)) { out.println("ERR ADC read"); return; }
      int16_t count = int16_t(uint16_t(data[0]) << 8 | data[1]);
      out.print("ADC "); out.println(count); return;
    }
  } while (millis()-start < 50);
  out.println("ERR ADC timeout");
}

static void handle(const char* s, Stream& out) {
  if (!strcmp(s,"ID")) out.println("FAB1 SPUTTER");
  else if (!strcmp(s,"PUMP")) pumpSpeed(out);
  else if (!strcmp(s,"ADC")) gauge(out);
  else if (!strcmp(s,"AR")) flow(Serial2, ARGON_ID, out);
  else if (!strcmp(s,"O2")) flow(oxygen, OXYGEN_ID, out);
  else out.println("ERR command");
}

void setup() {
  releaseHostSPI();
  gpio_init(DE); gpio_put(DE, false); gpio_set_dir(DE, GPIO_OUT);
  Serial.begin(115200);
  Serial1.setTX(0); Serial1.setRX(1); Serial1.begin(PUMP_BAUD);
  Serial2.setTX(36); Serial2.setRX(37); Serial2.begin(ARGON_BAUD);
  oxygen.begin(OXYGEN_BAUD);
  hostBus();
}
void loop() { console.pump(Serial, handle); }
