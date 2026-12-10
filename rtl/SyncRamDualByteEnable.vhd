-- SPDX-License-Identifier: GPL-3.0-or-later
-- Nexys Video portability layer; interfaces from N64_MiSTer.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
entity SyncRamDualByteEnable is
   generic 
   (
      is_simu     : std_logic;
      is_cyclone5 : std_logic := '0';
      BYTE_WIDTH  : natural := 8;
      ADDR_WIDTH  : natural := 6;
      BYTES       : natural := 4
   );
   port 
   (
      clk        : in std_logic;
      
      addr_a     : in natural range 0 to 2**ADDR_WIDTH - 1;
      datain_a0  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      datain_a1  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      datain_a2  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      datain_a3  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      dataout_a  : out std_logic_vector((BYTES*BYTE_WIDTH-1) downto 0);
      we_a       : in std_logic := '1';
      be_a       : in  std_logic_vector (BYTES - 1 downto 0);
		            
      addr_b     : in natural range 0 to 2**ADDR_WIDTH - 1;
      datain_b0  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      datain_b1  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      datain_b2  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      datain_b3  : in std_logic_vector((BYTE_WIDTH-1) downto 0);
      dataout_b  : out std_logic_vector((BYTES*BYTE_WIDTH-1) downto 0);
      we_b       : in std_logic := '1';
      be_b       : in  std_logic_vector (BYTES - 1 downto 0)
   );
end;
architecture xilinx of SyncRamDualByteEnable is
 function mode return string is begin
  if is_simu='0' and is_cyclone5='1' then return "write_first";
  else return "read_first"; end if;
 end function;
 signal wa, wb : std_logic_vector(BYTES-1 downto 0);
begin
 assert BYTES=4 report "Four byte data ports required" severity failure;
 wa <= be_a when we_a='1' else (others=>'0');
 wb <= be_b when we_b='1' else (others=>'0');
 ram : xpm_memory_tdpram generic map (
 MEMORY_SIZE=>2**ADDR_WIDTH*BYTES*BYTE_WIDTH, MEMORY_PRIMITIVE=>"block",
 CLOCKING_MODE=>"common_clock", MEMORY_INIT_PARAM=>"0", SIM_ASSERT_CHK=>1,
 WRITE_DATA_WIDTH_A=>BYTES*BYTE_WIDTH, READ_DATA_WIDTH_A=>BYTES*BYTE_WIDTH,
 WRITE_DATA_WIDTH_B=>BYTES*BYTE_WIDTH, READ_DATA_WIDTH_B=>BYTES*BYTE_WIDTH,
 BYTE_WRITE_WIDTH_A=>BYTE_WIDTH, BYTE_WRITE_WIDTH_B=>BYTE_WIDTH,
 ADDR_WIDTH_A=>ADDR_WIDTH, ADDR_WIDTH_B=>ADDR_WIDTH,
 READ_LATENCY_A=>1, READ_LATENCY_B=>1, WRITE_MODE_A=>mode, WRITE_MODE_B=>mode)
 port map (clka=>clk, clkb=>clk, ena=>'1', enb=>'1', regcea=>'1', regceb=>'1',
 wea=>wa, web=>wb,
 addra=>std_logic_vector(to_unsigned(addr_a,ADDR_WIDTH)),
 addrb=>std_logic_vector(to_unsigned(addr_b,ADDR_WIDTH)),
 dina=>datain_a3 & datain_a2 & datain_a1 & datain_a0,
 dinb=>datain_b3 & datain_b2 & datain_b1 & datain_b0,
 douta=>dataout_a, doutb=>dataout_b, rsta=>'0', rstb=>'0', sleep=>'0',
 injectsbiterra=>'0', injectdbiterra=>'0', injectsbiterrb=>'0', injectdbiterrb=>'0',
 sbiterra=>open, dbiterra=>open, sbiterrb=>open, dbiterrb=>open);
end architecture;
