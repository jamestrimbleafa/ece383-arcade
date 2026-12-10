library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 


use work.pexport.all;
use work.pDDR3.all;
use work.pSDRAM.all;

entity n64_board_core is 
   port  
   (  
      clk1x                   : in  std_logic;
      clk93                   : in  std_logic;
      clk2x                   : in  std_logic;
      clkvid                  : in  std_logic;
      reset                   : in  std_logic;
      softreset               : in  std_logic;
      pause                   : in  std_logic;
      errorCodesOn            : in  std_logic;
      fpscountOn              : in  std_logic;
      
      REGION                  : in  std_logic_vector(1 downto 0);
      FIXEDBLANKS             : in  std_logic;
      CROPVERTICAL            : in  unsigned(1 downto 0);
      VI_BILINEAROFF          : in  std_logic;
      VI_DEBLUR               : in  std_logic;
      VI_GAMMAOFF             : in  std_logic;
      VI_DEDITHEROFF          : in  std_logic;
      VI_DEDITHERFORCE        : in  std_logic;
      VI_AAOFF                : in  std_logic;
      VI_DIVOTOFF             : in  std_logic;
      VI_NOISEOFF             : in  std_logic;
      VI_7BITPERCOLOR         : in  std_logic;
      VI_DIRECTFBMODE         : in  std_logic;
      
      CICTYPE                 : in  std_logic_vector(3 downto 0);
      RAMSIZE8                : in  std_logic;
      FASTRAM                 : in  std_logic;
      FASTROM                 : in  std_logic;
      INSTRCACHEON            : in  std_logic;
      DATACACHEON             : in  std_logic;
      DATACACHESLOW           : in  std_logic_vector(3 downto 0); 
      DATACACHEFORCEWEB       : in  std_logic; 
      DATACACHETLBON          : in  std_logic; 
      RANDOMMISS              : in  unsigned(3 downto 0);
      DISABLE_BOOTCOUNT       : in  std_logic;
      DISABLE_DTLBMINI        : in  std_logic;
      DDR3SLOW                : in  std_logic_vector(3 downto 0);
      DISABLEFILTER           : in  std_logic;       
      DISABLEDITHER           : in  std_logic;       
      DISABLELOD              : in  std_logic;       
      
      write9                  : in  std_logic;
      read9                   : in  std_logic;
      wait9                   : in  std_logic;
      writeZ                  : in  std_logic;
      readZ                   : in  std_logic;
      
      -- savestates
      increaseSSHeaderCount   : in  std_logic;
      save_state              : in  std_logic;
      load_state              : in  std_logic;
      savestate_number        : in  integer range 0 to 3;
      state_loaded            : out std_logic;
      
      -- PIFROM download port
      pifrom_wraddress        : in std_logic_vector(10 downto 0);
      pifrom_wrdata           : in std_logic_vector(31 downto 0);
      pifrom_wren             : in std_logic;
         
      -- RDRAM 
      ddr3_BUSY               : in  std_logic;                    
      ddr3_DOUT               : in  std_logic_vector(63 downto 0);
      ddr3_DOUT_READY         : in  std_logic;
      ddr3_BURSTCNT           : out std_logic_vector(7 downto 0) := (others => '0'); 
      ddr3_ADDR               : out std_logic_vector(28 downto 0) := (others => '0');                       
      ddr3_DIN                : out std_logic_vector(63 downto 0) := (others => '0');
      ddr3_BE                 : out std_logic_vector(7 downto 0) := (others => '0'); 
      ddr3_WE                 : out std_logic := '0';
      ddr3_RD                 : out std_logic := '0';    
   
      -- ROM+SRAM+FLASH 
      cartAvailable           : in  std_logic;
      romcopy_start           : in  std_logic;
      romcopy_size            : in  unsigned(26 downto 0);
      ddDiskAvailable         : in  std_logic;
      ddIplAvailable          : in  std_logic;
      ddDevMode               : in  std_logic;
      hpsRTC                  : in  std_logic_vector(64 downto 0);
      
      sdram_ena               : out std_logic;
      sdram_rnw               : out std_logic;
      sdram_Adr               : out std_logic_vector(26 downto 0);
      sdram_be                : out std_logic_vector(3 downto 0);
      sdram_dataWrite         : out std_logic_vector(31 downto 0);
      sdram_reqprocessed      : in  std_logic;  
      sdram_done              : in  std_logic;  
      sdram_dataRead          : in  std_logic_vector(31 downto 0);
      
      -- PAD
      PADTYPE0                : in  std_logic_vector(2 downto 0); -- 000 = normal, 001 = empty, 010 = cpak, 011 = rumble, 100 = snac, 101 = transfer pak, 110 = keyboard, 111 = mouse
      PADTYPE1                : in  std_logic_vector(2 downto 0);
      PADTYPE2                : in  std_logic_vector(2 downto 0);
      PADTYPE3                : in  std_logic_vector(2 downto 0);
      MOUSETYPE               : in  std_logic_vector(2 downto 0);
      PADDPADSWAP             : in  std_logic;
      rumble                  : out std_logic_vector(3 downto 0);
      pad_A                   : in  std_logic_vector(3 downto 0);
      pad_B                   : in  std_logic_vector(3 downto 0);
      pad_Z                   : in  std_logic_vector(3 downto 0);
      pad_START               : in  std_logic_vector(3 downto 0);
      pad_DPAD_UP             : in  std_logic_vector(3 downto 0);
      pad_DPAD_DOWN           : in  std_logic_vector(3 downto 0);
      pad_DPAD_LEFT           : in  std_logic_vector(3 downto 0);
      pad_DPAD_RIGHT          : in  std_logic_vector(3 downto 0);
      pad_L                   : in  std_logic_vector(3 downto 0);
      pad_R                   : in  std_logic_vector(3 downto 0);
      pad_C_UP                : in  std_logic_vector(3 downto 0);
      pad_C_DOWN              : in  std_logic_vector(3 downto 0);
      pad_C_LEFT              : in  std_logic_vector(3 downto 0);
      pad_C_RIGHT             : in  std_logic_vector(3 downto 0);
      pad_0_analog_h          : in  std_logic_vector(7 downto 0);
      pad_0_analog_v          : in  std_logic_vector(7 downto 0);      
      pad_1_analog_h          : in  std_logic_vector(7 downto 0);
      pad_1_analog_v          : in  std_logic_vector(7 downto 0);      
      pad_2_analog_h          : in  std_logic_vector(7 downto 0);
      pad_2_analog_v          : in  std_logic_vector(7 downto 0);      
      pad_3_analog_h          : in  std_logic_vector(7 downto 0);
      pad_3_analog_v          : in  std_logic_vector(7 downto 0);
      
      MouseEvent              : in  std_logic;
      MouseLeft               : in  std_logic;
      MouseRight              : in  std_logic;
      MouseMiddle             : in  std_logic;
      MouseX                  : in  signed(8 downto 0);
      MouseY                  : in  signed(8 downto 0);

      KeyboardPS2Key          : in  std_logic_vector(10 downto 0);
      KeyBoardLED             : out std_logic_vector(2 downto 0) := (others => '0');

      --snac
      PIFCOMPARE              : in  std_logic;
      snac                    : out std_logic;
      command_startSNAC       : out std_logic := '0';
      command_padindexSNAC    : out unsigned(1 downto 0) := (others => '0');
      command_sendCntSNAC     : out unsigned(5 downto 0) := (others => '0');
      command_receiveCntSNAC  : out unsigned(5 downto 0) := (others => '0');
      toPad_enaSNAC           : out std_logic := '0';
      toPad_dataSNAC          : out std_logic_vector(7 downto 0) := (others => '0');
      toPad_readySNAC         : in  std_logic;
      toPIF_timeoutSNAC       : in  std_logic;
      toPIF_enaSNAC           : in  std_logic;
      toPIF_dataSNAC          : in  std_logic_vector(7 downto 0);
     
      -- audio
      DISABLE_AI              : in  std_logic;
      DISABLE_AI_IRQ          : in  std_logic;
      sound_out_left          : out std_logic_vector(15 downto 0);
      sound_out_right         : out std_logic_vector(15 downto 0);
      
      -- save
      SAVETYPE                : in  std_logic_vector(2 downto 0); -- 0 -> None, 1 -> EEPROM4, 2 -> EEPROM16, 3 -> SRAM32, 4 -> SRAM96, 5 -> Flash
      CONTROLLERPAK           : in  std_logic;
      TRANSFERPAK             : in  std_logic;
      
      save                    : in  std_logic;
      load                    : in  std_logic;
      mounted                 : in  std_logic; 
      changePending           : out std_logic;
      save_ongoing            : out std_logic;
      save_rd                 : out std_logic;
      save_wr                 : out std_logic;
      save_lba                : out std_logic_vector(8 downto 0);
      save_ack                : in  std_logic;
      save_write              : in  std_logic;
      save_addr               : in  std_logic_vector(7 downto 0);
      save_dataIn             : in  std_logic_vector(15 downto 0);
      save_dataOut            : out std_logic_vector(15 downto 0);
   
      -- video out   
      video_hsync             : out std_logic := '0';
      video_vsync             : out std_logic := '0';
      video_hblank            : out std_logic := '0';
      video_vblank            : out std_logic := '0';
      video_ce                : out std_logic;
      video_interlace         : out std_logic;
      video_r                 : out std_logic_vector(7 downto 0);
      video_g                 : out std_logic_vector(7 downto 0);
      video_b                 : out std_logic_vector(7 downto 0);
      
      video_FB_en             : out std_logic;
      video_FB_base           : out unsigned(31 downto 0);
      video_FB_sizeX          : out unsigned(9 downto 0);
      video_FB_sizeY          : out unsigned(9 downto 0)
   );
end entity;


architecture rtl of n64_board_core is begin
 core: entity work.n64top generic map(use2Xclock=>'1',is_simu=>'0') port map(
 clk1x=>clk1x,
 clk93=>clk93,
 clk2x=>clk2x,
 clkvid=>clkvid,
 reset=>reset,
 softreset=>softreset,
 pause=>pause,
 errorCodesOn=>errorCodesOn,
 fpscountOn=>fpscountOn,
 REGION=>REGION,
 FIXEDBLANKS=>FIXEDBLANKS,
 CROPVERTICAL=>CROPVERTICAL,
 VI_BILINEAROFF=>VI_BILINEAROFF,
 VI_DEBLUR=>VI_DEBLUR,
 VI_GAMMAOFF=>VI_GAMMAOFF,
 VI_DEDITHEROFF=>VI_DEDITHEROFF,
 VI_DEDITHERFORCE=>VI_DEDITHERFORCE,
 VI_AAOFF=>VI_AAOFF,
 VI_DIVOTOFF=>VI_DIVOTOFF,
 VI_NOISEOFF=>VI_NOISEOFF,
 VI_7BITPERCOLOR=>VI_7BITPERCOLOR,
 VI_DIRECTFBMODE=>VI_DIRECTFBMODE,
 CICTYPE=>CICTYPE,
 RAMSIZE8=>RAMSIZE8,
 FASTRAM=>FASTRAM,
 FASTROM=>FASTROM,
 INSTRCACHEON=>INSTRCACHEON,
 DATACACHEON=>DATACACHEON,
 DATACACHESLOW=>DATACACHESLOW,
 DATACACHEFORCEWEB=>DATACACHEFORCEWEB,
 DATACACHETLBON=>DATACACHETLBON,
 RANDOMMISS=>RANDOMMISS,
 DISABLE_BOOTCOUNT=>DISABLE_BOOTCOUNT,
 DISABLE_DTLBMINI=>DISABLE_DTLBMINI,
 DDR3SLOW=>DDR3SLOW,
 DISABLEFILTER=>DISABLEFILTER,
 DISABLEDITHER=>DISABLEDITHER,
 DISABLELOD=>DISABLELOD,
 write9=>write9,
 read9=>read9,
 wait9=>wait9,
 writeZ=>writeZ,
 readZ=>readZ,
 increaseSSHeaderCount=>increaseSSHeaderCount,
 save_state=>save_state,
 load_state=>load_state,
 savestate_number=>savestate_number,
 state_loaded=>state_loaded,
 pifrom_wraddress=>pifrom_wraddress,
 pifrom_wrdata=>pifrom_wrdata,
 pifrom_wren=>pifrom_wren,
 ddr3_BUSY=>ddr3_BUSY,
 ddr3_DOUT=>ddr3_DOUT,
 ddr3_DOUT_READY=>ddr3_DOUT_READY,
 ddr3_BURSTCNT=>ddr3_BURSTCNT,
 ddr3_ADDR=>ddr3_ADDR,
 ddr3_DIN=>ddr3_DIN,
 ddr3_BE=>ddr3_BE,
 ddr3_WE=>ddr3_WE,
 ddr3_RD=>ddr3_RD,
 cartAvailable=>cartAvailable,
 romcopy_start=>romcopy_start,
 romcopy_size=>romcopy_size,
 ddDiskAvailable=>ddDiskAvailable,
 ddIplAvailable=>ddIplAvailable,
 ddDevMode=>ddDevMode,
 hpsRTC=>hpsRTC,
 sdram_ena=>sdram_ena,
 sdram_rnw=>sdram_rnw,
 sdram_Adr=>sdram_Adr,
 sdram_be=>sdram_be,
 sdram_dataWrite=>sdram_dataWrite,
 sdram_reqprocessed=>sdram_reqprocessed,
 sdram_done=>sdram_done,
 sdram_dataRead=>sdram_dataRead,
 PADTYPE0=>PADTYPE0,
 PADTYPE1=>PADTYPE1,
 PADTYPE2=>PADTYPE2,
 PADTYPE3=>PADTYPE3,
 MOUSETYPE=>MOUSETYPE,
 PADDPADSWAP=>PADDPADSWAP,
 rumble=>rumble,
 pad_A=>pad_A,
 pad_B=>pad_B,
 pad_Z=>pad_Z,
 pad_START=>pad_START,
 pad_DPAD_UP=>pad_DPAD_UP,
 pad_DPAD_DOWN=>pad_DPAD_DOWN,
 pad_DPAD_LEFT=>pad_DPAD_LEFT,
 pad_DPAD_RIGHT=>pad_DPAD_RIGHT,
 pad_L=>pad_L,
 pad_R=>pad_R,
 pad_C_UP=>pad_C_UP,
 pad_C_DOWN=>pad_C_DOWN,
 pad_C_LEFT=>pad_C_LEFT,
 pad_C_RIGHT=>pad_C_RIGHT,
 pad_0_analog_h=>pad_0_analog_h,
 pad_0_analog_v=>pad_0_analog_v,
 pad_1_analog_h=>pad_1_analog_h,
 pad_1_analog_v=>pad_1_analog_v,
 pad_2_analog_h=>pad_2_analog_h,
 pad_2_analog_v=>pad_2_analog_v,
 pad_3_analog_h=>pad_3_analog_h,
 pad_3_analog_v=>pad_3_analog_v,
 MouseEvent=>MouseEvent,
 MouseLeft=>MouseLeft,
 MouseRight=>MouseRight,
 MouseMiddle=>MouseMiddle,
 MouseX=>MouseX,
 MouseY=>MouseY,
 KeyboardPS2Key=>KeyboardPS2Key,
 KeyBoardLED=>KeyBoardLED,
 PIFCOMPARE=>PIFCOMPARE,
 snac=>snac,
 command_startSNAC=>command_startSNAC,
 command_padindexSNAC=>command_padindexSNAC,
 command_sendCntSNAC=>command_sendCntSNAC,
 command_receiveCntSNAC=>command_receiveCntSNAC,
 toPad_enaSNAC=>toPad_enaSNAC,
 toPad_dataSNAC=>toPad_dataSNAC,
 toPad_readySNAC=>toPad_readySNAC,
 toPIF_timeoutSNAC=>toPIF_timeoutSNAC,
 toPIF_enaSNAC=>toPIF_enaSNAC,
 toPIF_dataSNAC=>toPIF_dataSNAC,
 DISABLE_AI=>DISABLE_AI,
 DISABLE_AI_IRQ=>DISABLE_AI_IRQ,
 sound_out_left=>sound_out_left,
 sound_out_right=>sound_out_right,
 SAVETYPE=>SAVETYPE,
 CONTROLLERPAK=>CONTROLLERPAK,
 TRANSFERPAK=>TRANSFERPAK,
 save=>save,
 load=>load,
 mounted=>mounted,
 changePending=>changePending,
 save_ongoing=>save_ongoing,
 save_rd=>save_rd,
 save_wr=>save_wr,
 save_lba=>save_lba,
 save_ack=>save_ack,
 save_write=>save_write,
 save_addr=>save_addr,
 save_dataIn=>save_dataIn,
 save_dataOut=>save_dataOut,
 video_hsync=>video_hsync,
 video_vsync=>video_vsync,
 video_hblank=>video_hblank,
 video_vblank=>video_vblank,
 video_ce=>video_ce,
 video_interlace=>video_interlace,
 video_r=>video_r,
 video_g=>video_g,
 video_b=>video_b,
 video_FB_en=>video_FB_en,
 video_FB_base=>video_FB_base,
 video_FB_sizeX=>video_FB_sizeX,
 video_FB_sizeY=>video_FB_sizeY
); end;
