library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity n64_fit is generic(SIMULATION: integer := 0); port(
 clk1x: in std_logic;
 clk93: in std_logic;
 clk2x: in std_logic;
 clkvid: in std_logic;
 reset: in std_logic;
 softreset: in std_logic;
 pause: in std_logic;
 REGION: in std_logic_vector(1 downto 0);
 CICTYPE: in std_logic_vector(3 downto 0);
 state_loaded: out std_logic;
 pifrom_wraddress: in std_logic_vector(10 downto 0);
 pifrom_wrdata: in std_logic_vector(31 downto 0);
 pifrom_wren: in std_logic;
 ddr3_BUSY: in std_logic;
 ddr3_DOUT: in std_logic_vector(63 downto 0);
 ddr3_DOUT_READY: in std_logic;
 ddr3_BURSTCNT: out std_logic_vector(7 downto 0);
 ddr3_ADDR: out std_logic_vector(28 downto 0);
 ddr3_DIN: out std_logic_vector(63 downto 0);
 ddr3_BE: out std_logic_vector(7 downto 0);
 ddr3_WE: out std_logic;
 ddr3_RD: out std_logic;
 cartAvailable: in std_logic;
 romcopy_start: in std_logic;
 romcopy_size: in unsigned(26 downto 0);
 sdram_ena: out std_logic;
 sdram_rnw: out std_logic;
 sdram_Adr: out std_logic_vector(26 downto 0);
 sdram_be: out std_logic_vector(3 downto 0);
 sdram_dataWrite: out std_logic_vector(31 downto 0);
 sdram_reqprocessed: in std_logic;
 sdram_done: in std_logic;
 sdram_dataRead: in std_logic_vector(31 downto 0);
 rumble: out std_logic_vector(3 downto 0);
 pad_A: in std_logic_vector(3 downto 0);
 pad_B: in std_logic_vector(3 downto 0);
 pad_Z: in std_logic_vector(3 downto 0);
 pad_START: in std_logic_vector(3 downto 0);
 pad_DPAD_UP: in std_logic_vector(3 downto 0);
 pad_DPAD_DOWN: in std_logic_vector(3 downto 0);
 pad_DPAD_LEFT: in std_logic_vector(3 downto 0);
 pad_DPAD_RIGHT: in std_logic_vector(3 downto 0);
 pad_L: in std_logic_vector(3 downto 0);
 pad_R: in std_logic_vector(3 downto 0);
 pad_C_UP: in std_logic_vector(3 downto 0);
 pad_C_DOWN: in std_logic_vector(3 downto 0);
 pad_C_LEFT: in std_logic_vector(3 downto 0);
 pad_C_RIGHT: in std_logic_vector(3 downto 0);
 pad_0_analog_h: in std_logic_vector(7 downto 0);
 pad_0_analog_v: in std_logic_vector(7 downto 0);
 pad_1_analog_h: in std_logic_vector(7 downto 0);
 pad_1_analog_v: in std_logic_vector(7 downto 0);
 KeyBoardLED: out std_logic_vector(2 downto 0);
 snac: out std_logic;
 command_startSNAC: out std_logic;
 command_padindexSNAC: out unsigned(1 downto 0);
 command_sendCntSNAC: out unsigned(5 downto 0);
 command_receiveCntSNAC: out unsigned(5 downto 0);
 toPad_enaSNAC: out std_logic;
 toPad_dataSNAC: out std_logic_vector(7 downto 0);
 sound_out_left: out std_logic_vector(15 downto 0);
 sound_out_right: out std_logic_vector(15 downto 0);
 SAVETYPE: in std_logic_vector(2 downto 0);
 CONTROLLERPAK: in std_logic;
 changePending: out std_logic;
 save_ongoing: out std_logic;
 save_rd: out std_logic;
 save_wr: out std_logic;
 save_lba: out std_logic_vector(8 downto 0);
 save_dataOut: out std_logic_vector(15 downto 0);
 video_hsync: out std_logic;
 video_vsync: out std_logic;
 video_hblank: out std_logic;
 video_vblank: out std_logic;
 video_ce: out std_logic;
 video_interlace: out std_logic;
 video_r: out std_logic_vector(7 downto 0);
 video_g: out std_logic_vector(7 downto 0);
 video_b: out std_logic_vector(7 downto 0);
 video_FB_en: out std_logic;
 video_FB_base: out unsigned(31 downto 0);
 video_FB_sizeX: out unsigned(9 downto 0);
 video_FB_sizeY: out unsigned(9 downto 0)
); end;
architecture rtl of n64_fit is
 function simulation_bit(n: integer) return std_logic is begin
  if n=0 then return '0'; else return '1'; end if;
 end function;
begin
 core: entity work.n64top generic map(use2Xclock=>'1',is_simu=>simulation_bit(SIMULATION)) port map(
 clk1x=>clk1x,
 clk93=>clk93,
 clk2x=>clk2x,
 clkvid=>clkvid,
 reset=>reset,
 softreset=>softreset,
 pause=>pause,
 errorCodesOn=>'0',
 fpscountOn=>'0',
 REGION=>REGION,
 FIXEDBLANKS=>'1',
 CROPVERTICAL=>(others=>'0'),
 VI_BILINEAROFF=>'0',
 VI_DEBLUR=>'0',
 VI_GAMMAOFF=>'0',
 VI_DEDITHEROFF=>'0',
 VI_DEDITHERFORCE=>'0',
 VI_AAOFF=>'0',
 VI_DIVOTOFF=>'0',
 VI_NOISEOFF=>'0',
 VI_7BITPERCOLOR=>'1',
 VI_DIRECTFBMODE=>'0',
 CICTYPE=>CICTYPE,
 RAMSIZE8=>'1',
 FASTRAM=>'0',
 FASTROM=>'0',
 INSTRCACHEON=>'1',
 DATACACHEON=>'1',
 DATACACHESLOW=>(others=>'0'),
 DATACACHEFORCEWEB=>'0',
 DATACACHETLBON=>'1',
 RANDOMMISS=>(others=>'0'),
 DISABLE_BOOTCOUNT=>'0',
 DISABLE_DTLBMINI=>'0',
 DDR3SLOW=>(others=>'0'),
 DISABLEFILTER=>'0',
 DISABLEDITHER=>'0',
 DISABLELOD=>'0',
 write9=>'1',
 read9=>'1',
 wait9=>'1',
 writeZ=>'1',
 readZ=>'1',
 increaseSSHeaderCount=>'1',
 save_state=>'0',
 load_state=>'0',
 savestate_number=>0,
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
 ddDiskAvailable=>'0',
 ddIplAvailable=>'0',
 ddDevMode=>'0',
 hpsRTC=>(others=>'0'),
 sdram_ena=>sdram_ena,
 sdram_rnw=>sdram_rnw,
 sdram_Adr=>sdram_Adr,
 sdram_be=>sdram_be,
 sdram_dataWrite=>sdram_dataWrite,
 sdram_reqprocessed=>sdram_reqprocessed,
 sdram_done=>sdram_done,
 sdram_dataRead=>sdram_dataRead,
 PADTYPE0=>"000",
 PADTYPE1=>"000",
 PADTYPE2=>"001",
 PADTYPE3=>"001",
 MOUSETYPE=>(others=>'0'),
 PADDPADSWAP=>'0',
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
 pad_2_analog_h=>x"00",
 pad_2_analog_v=>x"00",
 pad_3_analog_h=>x"00",
 pad_3_analog_v=>x"00",
 MouseEvent=>'0',
 MouseLeft=>'0',
 MouseRight=>'0',
 MouseMiddle=>'0',
 MouseX=>(others=>'0'),
 MouseY=>(others=>'0'),
 KeyboardPS2Key=>(others=>'0'),
 KeyBoardLED=>KeyBoardLED,
 PIFCOMPARE=>'0',
 snac=>snac,
 command_startSNAC=>command_startSNAC,
 command_padindexSNAC=>command_padindexSNAC,
 command_sendCntSNAC=>command_sendCntSNAC,
 command_receiveCntSNAC=>command_receiveCntSNAC,
 toPad_enaSNAC=>toPad_enaSNAC,
 toPad_dataSNAC=>toPad_dataSNAC,
 toPad_readySNAC=>'1',
 toPIF_timeoutSNAC=>'0',
 toPIF_enaSNAC=>'0',
 toPIF_dataSNAC=>(others=>'0'),
 DISABLE_AI=>'0',
 DISABLE_AI_IRQ=>'0',
 sound_out_left=>sound_out_left,
 sound_out_right=>sound_out_right,
 SAVETYPE=>SAVETYPE,
 CONTROLLERPAK=>CONTROLLERPAK,
 TRANSFERPAK=>'0',
 save=>'0',
 load=>'0',
 mounted=>'0',
 changePending=>changePending,
 save_ongoing=>save_ongoing,
 save_rd=>save_rd,
 save_wr=>save_wr,
 save_lba=>save_lba,
 save_ack=>'0',
 save_write=>'0',
 save_addr=>(others=>'0'),
 save_dataIn=>(others=>'0'),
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
