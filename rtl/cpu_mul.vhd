-- SPDX-License-Identifier: GPL-3.0-or-later
-- Nexys Video portability layer; interfaces from N64_MiSTer.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
entity cpu_mul is
   port 
   (
      clk       : in  std_logic;
      sign      : in  std_logic;
      value1_in : in  std_logic_vector(63 downto 0);        
      value2_in : in  std_logic_vector(63 downto 0);      
      result    : out std_logic_vector(127 downto 0)
   );
end entity;
architecture xilinx of cpu_mul is
 -- Sign extension lets one DSP multiplier implement signed AND unsigned modes.
 signal product : signed(129 downto 0);
begin
 process(clk) begin
  if rising_edge(clk) then
   product <= signed((sign and value1_in(63)) & value1_in) *
              signed((sign and value2_in(63)) & value2_in);
  end if;
 end process;
 result <= std_logic_vector(product(127 downto 0));
end architecture;
