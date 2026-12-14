// Testbench Verilator del Oric65 (Hito 5): arranca el Atmos, "monta" una imagen EDSK en la
// unidad A como lo haria el firmware de M2M (vdrives) y deja que el Microdisc arranque.
// El lado QNICE se modela aqui: con sd_rd, sube sd_ack, escribe los 512 bytes del bloque
// sd_lba con sd_buff_addr/dout/wr y baja sd_ack. Mismo reloj para los dos lados; sd_ack
// y sd_block llegan con unos ciclos de retraso, como tras los cdc_stable de main.vhd.
#include "Voric_core.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <string>
#include <deque>
static std::vector<unsigned char> load(const char*f,size_t max){FILE*h=fopen(f,"rb");if(!h){perror(f);exit(1);}std::vector<unsigned char>v(max,0);size_t n=fread(v.data(),1,max,h);fclose(h);v.resize(n);return v;}
int main(int argc,char**argv){
  if(argc<6){fprintf(stderr,"uso: tb atmos.rom microdis.rom imagen.dsk frame_montaje frames [snap_cada] [prefijo] [teclas_frame teclas]\n");return 1;}
  auto rom=load(argv[1],16384); auto md=load(argv[2],8192); auto img=load(argv[3],2<<20);
  int mount_at=atoi(argv[4]); int frames=atoi(argv[5]);
  int snap_every=argc>6?atoi(argv[6]):50; std::string pfx=argc>7?argv[7]:"d";
  Voric_core*m=new Voric_core;
  m->reset_hard_i=1; m->reset_soft_i=1; m->rom_sel_i=0; m->rom_oric1_i=0xFF;
  m->tape_mode_i=0; m->autoload_en_i=0; m->named_rewind_en_i=1; m->tape_end_i=0;
  m->tape_loaded_i=0; m->tap_load_pulse_i=0; m->tape_rewind_i=0;
  m->img_mounted_i=0; m->img_readonly_i=0; m->img_size_i=0; m->disk_wp_i=getenv("DISKWP")?atoi(getenv("DISKWP")):3; m->fdd_mode_i=0; m->auto_boot_i=1; m->rom_alt_i=0xFF; m->joy_adapter_i=0;
  m->sd_ack_i=0; m->sd_ack_sys_i=0; m->sd_blk_sd_i=0; m->sd_buff_addr_i=0; m->sd_buff_dout_i=0; m->sd_buff_wr_i=0;
  static unsigned char fb[224][240]; int x=0,y=0,frame=0; int pvs=0,phb=0; bool line_has=false;
  unsigned rq=0,mq=0; long cyc=0;
  // modelo QNICE
  int st=0; int drv=0; unsigned lba=0; int k=0; int sub=0; long nreq=0, nwr=0; int pled=0;
  std::deque<unsigned> ackq(4,0), blkq(4,0);
  long mount_cyc=-1;
  while(frame<=frames){
    m->rom_atmos_i=rq; m->rom_md_i=mq;
    m->clk_i=1; m->clk_sd_i=1; m->eval();
    rq=rom[m->rom_addr_o & 0x3FFF]; mq=md[m->rom_addr_o & 0x1FFF];
    m->clk_i=0; m->clk_sd_i=0; m->eval();
    cyc++;
    if(cyc==48){m->reset_hard_i=0;m->reset_soft_i=0;}
    // retrasos "CDC"
    ackq.push_back(m->sd_ack_i); m->sd_ack_sys_i=ackq.front(); ackq.pop_front();
    blkq.push_back(m->sd_blk_o); m->sd_blk_sd_i=blkq.front(); blkq.pop_front();
    // montaje
    if(frame==mount_at && mount_cyc<0){mount_cyc=cyc; m->img_size_i=img.size(); fprintf(stderr,"frame %d: montada %s (%zu bytes) en A\n",frame,argv[3],img.size());}
    m->img_mounted_i = (mount_cyc>=0 && cyc>=mount_cyc+4 && cyc<mount_cyc+10) ? 1 : 0;
    // protocolo SD
    unsigned rd=m->sd_rd_o, wr=m->sd_wr_o;
    switch(st){
      case 0:
        for(int d=0;d<2;d++) if((rd|wr)&(1<<d)){
          drv=d; lba= d? m->sd_lba1_o : m->sd_lba0_o; st=(rd&(1<<d))?1:10; m->sd_ack_i=1<<d; k=0; sub=0; nreq++;
          if(nreq<=3 || nreq%200==0) fprintf(stderr,"cyc %ld: %s unidad %d lba %u (peticion %ld)\n",cyc,st==1?"lectura":"ESCRITURA",d,lba,nreq);
          break;
        }
        break;
      case 1: // lectura: 512 bytes, 3 ciclos por byte
        if(sub==0){ unsigned a=lba*512+k; m->sd_buff_addr_i=k; m->sd_buff_dout_i= a<img.size()?img[a]:0; m->sd_buff_wr_i=1; }
        if(sub==2){ m->sd_buff_wr_i=0; k++; if(k==512){ st=2; sub=-1; } }
        sub=(sub+1)%3; break;
      case 2: if(++sub>20){ m->sd_ack_i=0; st=3; sub=0;} break;
      case 3: if(++sub>40){ st=0; sub=0;} break;   // el firmware tarda en volver a mirar
      case 10: // escritura: leer sd_buff_din
        if(sub==0) m->sd_buff_addr_i=k;
        if(sub==2){ unsigned a=lba*512+k; unsigned v= drv? m->sd_din1_o : m->sd_din0_o; if(a<img.size()) img[a]=v; k++; if(k==512){ st=2; sub=-1; nwr++; } }
        sub=(sub+1)%3; break;
    }
    if(m->fdd_led_o!=pled){pled=m->fdd_led_o;}
    if(m->video_ce_o){
      int vs=m->video_vs_o, hb=m->video_hblank_o, vb=m->video_vblank_o;
      if(vs&&!pvs){
        if(frame%snap_every==0||frame==frames){
          char n[256]; snprintf(n,sizeof n,"%s_f%04d.ppm",pfx.c_str(),frame); FILE*f=fopen(n,"wb");
          fprintf(f,"P6 240 224 255\n"); for(int yy=0;yy<224;yy++)for(int xx=0;xx<240;xx++){unsigned c=fb[yy][xx];unsigned char p[3]={(unsigned char)(c&4?255:0),(unsigned char)(c&2?255:0),(unsigned char)(c&1?255:0)};fwrite(p,1,3,f);} fclose(f);
        }
        if(frame%25==0) fprintf(stderr,"frame %d peticiones=%ld escrituras=%ld led=%d\n",frame,nreq,nwr,m->fdd_led_o);
        frame++; y=0;
      }
      if(hb&&!phb&&line_has){y++;line_has=false;}
      if(!hb&&!vb){ if(phb) x=0; if(x<240&&y<224) fb[y][x]=((m->video_red_o&1)<<2)|((m->video_green_o&1)<<1)|(m->video_blue_o&1); x++; line_has=true; }
      pvs=vs; phb=hb;
    }
  }
  fprintf(stderr,"fin: %ld ciclos, %ld peticiones, %ld escrituras\n",cyc,nreq,nwr);
  delete m; return 0;}
