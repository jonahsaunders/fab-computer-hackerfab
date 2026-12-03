#include <FabBench.h>
#include <hardware/spi.h>
#include <hardware/adc.h>
#include <initializer_list>

constexpr uint8_t selects[] = {44,45,46,23};
constexpr uint8_t enables[] = {18,19,37,36,38,16,17};
static volatile uint8_t indexReg = 0;
static LineReader usb, backplane;

static void outputPin(uint8_t p, bool high) {
  gpio_init(p); gpio_put(p, high); gpio_set_dir(p, GPIO_OUT);
}
static void outputsOff() {
  for (auto p : enables) outputPin(p, false);
  for (unsigned p=4; p<=15; ++p) outputPin(p,false);
  for (unsigned p=32; p<=35; ++p) outputPin(p,false);
}
static void setupSPI(spi_inst_t* bus, uint8_t clk, uint8_t tx, uint8_t rx) {
  spi_init(bus, 1000000);
  spi_set_format(bus, 8, SPI_CPOL_1, SPI_CPHA_1, SPI_MSB_FIRST);
  for (auto p : {clk,tx,rx}) gpio_set_function(p, GPIO_FUNC_SPI);
}
static void encoder(unsigned axis, Stream& out) {
  const uint8_t cmd[] = {0xA0,0x03,0,0,0,0};
  uint8_t data[6];
  gpio_put(selects[axis], false); delayMicroseconds(1);
  spi_write_read_blocking(axis == 3 ? spi1 : spi0, cmd, data, 6);
  gpio_put(selects[axis], true);
  char reply[32];
  snprintf(reply,sizeof(reply),"ENC %u %02X%02X%02X%02X",axis+1,
           data[2],data[3],data[4],data[5]);
  out.println(reply);
}
static void receiveReg(int) {
  if (Wire1.available()) indexReg = Wire1.read();
  // Only the pointer write is supported in the bench image.
  while (Wire1.available()) Wire1.read();
}
static void sendRegs() {
  uint8_t values[8] = {};
  for (unsigned i=0; i<8; ++i) {
    uint8_t r = indexReg+i;
    values[i] = r == 0 ? 1 : r == 1 ? 3 : 0; // v1, tools stopped
  }
  Wire1.write(values,sizeof(values));
}
struct FixtureOutput { const char* name; int forward; int reverse; int enable; };
static const FixtureOutput loads[] = {
  {"1A",13,12,18},{"1B",14,15,18},{"2A",9,8,18},{"2B",10,11,18},
  {"3A",5,4,18},{"3B",6,7,18},{"RA",32,33,37},{"RB",34,35,37},
  {"HT",36,-1,-1},{"VC",38,-1,-1},{"T1",16,-1,-1},{"T2",17,-1,-1}
};
static void handle(const char* s, Stream& out) {
  if (!strcmp(s,"CARD")) out.println("FAB1 NANO_CARD");
  else if (!strcmp(s,"OFF")) { outputsOff(); out.println("OFF"); }
  else if (strlen(s)==5 && !strncmp(s,"ENC ",4) && s[4]>='1' && s[4]<='4')
    encoder(s[4]-'1',out);
  else if (!strcmp(s,"INPUTS")) {
    adc_select_input(0); adc_read(); unsigned temp=adc_read();
    adc_select_input(1); adc_read(); unsigned supply=adc_read();
    char line[48]; snprintf(line,sizeof(line),"INPUTS %u %u %u",
                             unsigned(gpio_get(39)), temp, supply);
    out.println(line);
  } else out.println("ERR command");
}
static void service(const char* cmd, Stream& out) {
  if (strncmp(cmd,"FIXTURE ",8)) { handle(cmd,out); return; }
  const char* action=cmd+8;
  if (strlen(action)!=3) { out.println("ERR fixture"); return; }
  for (auto load : loads) {
    if (strncmp(action,load.name,2)) continue;
    bool reverse=action[2]=='-';
    if ((reverse && load.reverse<0) || (!reverse && action[2]!='+')) break;
    outputsOff();
    if (load.enable==18) gpio_put(19,true);
    gpio_put(reverse ? load.reverse : load.forward,true);
    if (load.enable>=0) gpio_put(load.enable,true);
    delay(100);
    outputsOff(); out.println("OFF"); return;
  }
  out.println("ERR fixture");
}
void setup() {
  outputsOff();
  for (auto pin : selects) outputPin(pin,true);
  setupSPI(spi0,2,3,0); setupSPI(spi1,26,27,24);
  gpio_init(39); gpio_set_dir(39,GPIO_IN); gpio_disable_pulls(39);
  adc_init(); adc_gpio_init(40); adc_gpio_init(41);
  Serial.begin(115200);
  Serial1.setTX(28); Serial1.setRX(29); Serial1.begin(921600);
  Wire1.setSDA(30); Wire1.setSCL(31);
  Wire1.onReceive(receiveReg); Wire1.onRequest(sendRegs); Wire1.begin(uint8_t(0x10));
}
void loop() { usb.pump(Serial,service); backplane.pump(Serial1,handle); }
