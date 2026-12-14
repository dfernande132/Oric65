// Testbench Verilator del Oric65 (Hito 4): arranca el Atmos y carga un TAP con Autoload.
#include "Voric_core.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <string>
static std::vector<unsigned char> load(const char*f,size_t max){FILE*h=fopen(f,"rb");if(!h){perror(f);exit(1);}std::vector<unsigned char>v(max,0);size_t n=fread(v.data(),1,max,h);fclose(h);v.resize(n);return v;}
int main(int argc,char**argv){
  if(argc<6){fprintf(stderr,"uso: tb rom tap modo(0F/1U/2O) frame_carga frames [snap_cada] [prefijo]\n");return 1;}
  auto rom=load(argv[1],16384); auto tap=load(argv[2],163840);
  int mode=atoi(argv[3]); int load_at=atoi(argv[4]); int frames=atoi(argv[5]);
  int snap_every=argc>6?atoi(argv[6]):50; std::string pfx=argc>7?argv[7]:"v";
  Voric_core*m=new Voric_core;
  m->reset_hard_i=1; m->reset_soft_i=1; m->rom_sel_i=getenv("ROMSEL")?atoi(getenv("ROMSEL")):0; m->rom_oric1_i=0xFF; m->rom_md_i=0xFF; // Hito 6: ROMSEL=1 Oric-1, 3 alternativa (misma ROM en las tres entradas)
  m->rom_alt_i=0xFF; m->fdd_mode_i=0; m->auto_boot_i=1; m->disk_wp_i=3; m->joy_adapter_i=0;
  m->tape_mode_i=mode; m->autoload_en_i=1; m->named_rewind_en_i=1; m->tape_end_i=tap.size()-1;
  m->tape_loaded_i=0; m->tap_load_pulse_i=0; m->tape_rewind_i=0;
  static unsigned char fb[224][240]; int x=0,y=0,frame=0; int pvs=0,phb=0; bool line_has=false;
  unsigned rq=0,tq=0; long cyc=0; int snd_edges=0, psnd=0; int motor_on_frames=0;
  while(frame<=frames){
    m->rom_atmos_i=rq; m->rom_oric1_i=rq; m->rom_alt_i=rq; m->tape_cache_q_i=tq;
    m->clk_i=1; m->eval();
    rq=rom[m->rom_addr_o & 0x3FFF]; unsigned ta=m->tape_cache_addr_o; tq= ta<tap.size()?tap[ta]:0;
    m->clk_i=0; m->eval();
    cyc++;
    static long hold=getenv("RSTHOLD")?atol(getenv("RSTHOLD")):48; // H6003: reset largo (bienvenida de M2M)
    if(cyc==hold){m->reset_hard_i=0;m->reset_soft_i=0;fprintf(stderr,"fin del reset en el fotograma %d\n",frame);}
    m->tap_load_pulse_i=0;
    if(frame==load_at && !m->tape_loaded_i){m->tape_loaded_i=1; m->tap_load_pulse_i=1; fprintf(stderr,"frame %d: TAP cargado (%zu bytes), modo %d\n",frame,tap.size(),mode);}
    if(m->tape_snd_o!=psnd){psnd=m->tape_snd_o;snd_edges++;}
    if(m->video_ce_o){
      int vs=m->video_vs_o, hb=m->video_hblank_o, vb=m->video_vblank_o;
      if(vs&&!pvs){
        if(frame%snap_every==0||frame==frames){
          char n[256]; snprintf(n,sizeof n,"%s_f%04d.ppm",pfx.c_str(),frame); FILE*f=fopen(n,"wb");
          fprintf(f,"P6 240 224 255\n"); for(int yy=0;yy<224;yy++)for(int xx=0;xx<240;xx++){unsigned c=fb[yy][xx];unsigned char p[3]={(unsigned char)(c&4?255:0),(unsigned char)(c&2?255:0),(unsigned char)(c&1?255:0)};fwrite(p,1,3,f);} fclose(f);
        }
        if(m->tape_motor_o) motor_on_frames++;
        if(frame%50==0) fprintf(stderr,"frame %d motor=%d flancos_cinta=%d tape_addr=%u\n",frame,m->tape_motor_o,snd_edges,m->tape_cache_addr_o);
        frame++; y=0;
      }
      if(hb&&!phb&&line_has){y++;line_has=false;}
      if(!hb&&!vb){ if(phb) x=0; if(x<240&&y<224) fb[y][x]=((m->video_red_o&1)<<2)|((m->video_green_o&1)<<1)|(m->video_blue_o&1); x++; line_has=true; }
      pvs=vs; phb=hb;
    }
  }
  fprintf(stderr,"fin: %ld ciclos, flancos de cinta %d, fotogramas con motor %d\n",cyc,snd_edges,motor_on_frames);
  delete m; return 0;}
