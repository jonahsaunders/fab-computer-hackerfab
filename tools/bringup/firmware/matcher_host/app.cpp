#include <FabBench.h>
#include <Adafruit_TinyUSB.h>
#include <pio_usb.h>

Adafruit_USBH_Host host;
Adafruit_USBH_CDC matcher;
static LineReader console;
void setup1() {
  pio_usb_configuration_t cfg = PIO_USB_DEFAULT_CONFIG;
  cfg.pin_dp = 22;  // D- immediately follows. AP22652 enable is hard-wired.
  host.configure_pio_usb(1, &cfg);
  host.begin(1);
  matcher.begin(500000);
}
void loop1() { host.task(); }
extern "C" void tuh_cdc_mount_cb(uint8_t idx) { matcher.mount(idx); }
extern "C" void tuh_cdc_umount_cb(uint8_t idx) { matcher.umount(idx); }

static void handle(const char* s, Stream& out) {
  if (!strcmp(s,"ID")) { out.println("FAB1 MATCHER"); return; }
  if (strcmp(s,"MATCHER")) { out.println("ERR command"); return; }
  if (!matcher.connected()) { out.println("ERR USB CDC disconnected"); return; }
  char line[160];
  // Resynchronize at an actual newline before accepting a fresh tagged frame.
  uint32_t start = millis(); bool synced=false; size_t used=0;
  while (millis()-start < 1800) {
    if (!matcher.available()) { delay(1); continue; }
    int c = matcher.read();
    if (c=='\n') {
      line[used]=0;
      if (synced && !strncmp(line,"VSWR_CSV,",9)) { out.println(line); return; }
      used=0; synced=true;
    } else if (c!='\r') {
      if (c<32 || c>126 || used+1 >= sizeof(line)) { synced=false; used=0; }
      else if (synced) line[used++]=char(c);
    }
  }
  out.println("ERR USB stream timeout");
}
void setup() { releaseHostSPI(); Serial.begin(115200); }
void loop() { console.pump(Serial,handle); }
