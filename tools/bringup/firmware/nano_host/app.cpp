#include <FabBench.h>

constexpr bool MOTION_IN_J2 = false;
static auto& stageLink = MOTION_IN_J2 ? Serial2 : Serial1;
LineReader console;

static void handle(const char* s, Stream& out) {
  if (!strcmp(s,"ID")) { out.println("FAB1 NANO_HOST"); return; }
  if (!strcmp(s,"TOOL")) {
    uint8_t data[2];
    if (!readReg(0x10, 0, data, 2)) { out.println("ERR I2C tool"); return; }
    out.print("TOOL "); out.print(data[0]); out.print(' '); out.println(data[1]); return;
  }
  // These exact commands only query the bench card. No arbitrary G-code forwarding.
  const char* allowed[] = {"CARD","ENC 1","ENC 2","ENC 3","ENC 4","INPUTS","OFF"};
  for (auto cmd : allowed) {
    if (strcmp(s,cmd)) continue;
    char reply[128];
    drainInput(stageLink); stageLink.println(cmd);
    if (!readFrame(stageLink,reply,sizeof(reply),250,'\r')) out.println("ERR card timeout/frame");
    else out.println(reply);
    return;
  }
  out.println("ERR command");
}
void setup() {
  releaseHostSPI();
  Serial.begin(115200);
  stageLink.setTX(MOTION_IN_J2 ? 36 : 0); stageLink.setRX(MOTION_IN_J2 ? 37 : 1);
  stageLink.begin(921600);
  hostBus();
}
void loop() { console.pump(Serial,handle); }
