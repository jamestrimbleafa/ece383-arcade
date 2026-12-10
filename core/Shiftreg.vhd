-- SPDX-License-Identifier: GPL-3.0-or-later
-- Nexys Video portability layer; interfaces from N64_MiSTer.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
entity Shiftreg is
   generic
   (
      USE_BRAM    : std_logic;
      DEPTH       : natural;
      BITS        : natural
   );
   port
   (
      clk         : in std_logic;
      clk_en      : in std_logic;
      data_in     : in std_logic_vector(BITS-1 downto 0);
      data_out    : out std_logic_vector(BITS-1 downto 0)
   );
end entity;
architecture xilinx of Shiftreg is
 type delay_t is array(0 to DEPTH-1) of std_logic_vector(BITS-1 downto 0);
 signal delay : delay_t := (others => (others => '0'));
 attribute shreg_extract : string;
 attribute shreg_extract of delay : signal is "yes";
begin
 assert DEPTH > 0 severity failure;
 process(clk) begin
  if rising_edge(clk) and clk_en='1' then
   delay(0) <= data_in;
   for i in 1 to DEPTH-1 loop delay(i) <= delay(i-1); end loop;
  end if;
 end process;
 data_out <= delay(DEPTH-1);
end architecture;
