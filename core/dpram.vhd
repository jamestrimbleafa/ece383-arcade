-- SPDX-License-Identifier: GPL-3.0-or-later
-- Nexys Video portability layer; interfaces from N64_MiSTer.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
ENTITY dpram IS
	generic (
		 addr_width : integer := 8;
		 data_width : integer := 8
	); 
	PORT
	(
		clock_a		: IN STD_LOGIC;
		clken_a		: IN STD_LOGIC := '1';
		address_a	: IN STD_LOGIC_VECTOR (addr_width-1 DOWNTO 0);
		data_a		: IN STD_LOGIC_VECTOR (data_width-1 DOWNTO 0);
		wren_a		: IN STD_LOGIC := '0';
		q_a			: OUT STD_LOGIC_VECTOR (data_width-1 DOWNTO 0);

		clock_b		: IN STD_LOGIC;
		clken_b		: IN STD_LOGIC := '1';
		address_b	: IN STD_LOGIC_VECTOR (addr_width-1 DOWNTO 0);
		data_b		: IN STD_LOGIC_VECTOR (data_width-1 DOWNTO 0) := (others => '0');
		wren_b		: IN STD_LOGIC := '0';
		q_b			: OUT STD_LOGIC_VECTOR (data_width-1 DOWNTO 0)
	);
END dpram;
architecture xilinx of dpram is
 signal qa : std_logic_vector(data_width-1 downto 0);
 signal qb : std_logic_vector(data_width-1 downto 0);
 signal wa : std_logic_vector(1-1 downto 0);
 signal wb : std_logic_vector(1-1 downto 0);
begin
 wa <= (others => wren_a);
 wb <= (others => wren_b);
 q_a <= qa;
 q_b <= qb;
 ram : xpm_memory_tdpram
 generic map (
 MEMORY_SIZE => (2**addr_width)*data_width, MEMORY_PRIMITIVE => "block",
 CLOCKING_MODE => "independent_clock",
 MEMORY_INIT_PARAM => "0", USE_MEM_INIT => 1, SIM_ASSERT_CHK => 1,
 WRITE_DATA_WIDTH_A => data_width, READ_DATA_WIDTH_A => data_width,
 WRITE_DATA_WIDTH_B => data_width, READ_DATA_WIDTH_B => data_width,
 BYTE_WRITE_WIDTH_A => data_width/1, BYTE_WRITE_WIDTH_B => data_width/1,
 ADDR_WIDTH_A => addr_width, ADDR_WIDTH_B => addr_width,
 READ_LATENCY_A => 1, READ_LATENCY_B => 1,
 WRITE_MODE_A => "write_first", WRITE_MODE_B => "write_first")
 port map (
 clka => clock_a, clkb => clock_b,
 ena => clken_a, enb => clken_b, regcea => '1', regceb => '1',
 wea => wa, web => wb, addra => address_a, addrb => address_b,
 dina => data_a, dinb => data_b, douta => qa, doutb => qb,
 rsta => '0', rstb => '0', sleep => '0',
 injectsbiterra => '0', injectdbiterra => '0', injectsbiterrb => '0', injectdbiterrb => '0',
 sbiterra => open, dbiterra => open, sbiterrb => open, dbiterrb => open);
end architecture;
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
ENTITY dpram_1clk IS
	generic (
		 addr_width : integer := 8;
		 data_width : integer := 8
	); 
	PORT
	(
		clock  		: IN STD_LOGIC;

		clken_a		: IN STD_LOGIC := '1';
		address_a	: IN STD_LOGIC_VECTOR (addr_width-1 DOWNTO 0);
		data_a		: IN STD_LOGIC_VECTOR (data_width-1 DOWNTO 0);
		wren_a		: IN STD_LOGIC := '0';
		q_a			: OUT STD_LOGIC_VECTOR (data_width-1 DOWNTO 0);

		clken_b		: IN STD_LOGIC := '1';
		address_b	: IN STD_LOGIC_VECTOR (addr_width-1 DOWNTO 0);
		data_b		: IN STD_LOGIC_VECTOR (data_width-1 DOWNTO 0) := (others => '0');
		wren_b		: IN STD_LOGIC := '0';
		q_b			: OUT STD_LOGIC_VECTOR (data_width-1 DOWNTO 0)
	);
END dpram_1clk;
architecture xilinx of dpram_1clk is
 signal qa : std_logic_vector(data_width-1 downto 0);
 signal qb : std_logic_vector(data_width-1 downto 0);
 signal wa : std_logic_vector(1-1 downto 0);
 signal wb : std_logic_vector(1-1 downto 0);
begin
 wa <= (others => wren_a);
 wb <= (others => wren_b);
 q_a <= qa;
 q_b <= qb;
 ram : xpm_memory_tdpram
 generic map (
 MEMORY_SIZE => (2**addr_width)*data_width, MEMORY_PRIMITIVE => "block",
 CLOCKING_MODE => "common_clock",
 MEMORY_INIT_PARAM => "0", USE_MEM_INIT => 1, SIM_ASSERT_CHK => 1,
 WRITE_DATA_WIDTH_A => data_width, READ_DATA_WIDTH_A => data_width,
 WRITE_DATA_WIDTH_B => data_width, READ_DATA_WIDTH_B => data_width,
 BYTE_WRITE_WIDTH_A => data_width/1, BYTE_WRITE_WIDTH_B => data_width/1,
 ADDR_WIDTH_A => addr_width, ADDR_WIDTH_B => addr_width,
 READ_LATENCY_A => 1, READ_LATENCY_B => 1,
 WRITE_MODE_A => "write_first", WRITE_MODE_B => "write_first")
 port map (
 clka => clock, clkb => clock,
 ena => clken_a, enb => clken_b, regcea => '1', regceb => '1',
 wea => wa, web => wb, addra => address_a, addrb => address_b,
 dina => data_a, dinb => data_b, douta => qa, doutb => qb,
 rsta => '0', rstb => '0', sleep => '0',
 injectsbiterra => '0', injectdbiterra => '0', injectsbiterrb => '0', injectdbiterrb => '0',
 sbiterra => open, dbiterra => open, sbiterrb => open, dbiterrb => open);
end architecture;
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
entity dpram_dif is
	generic (
		addr_width_a  : integer := 8;
		data_width_a  : integer := 8;
		addr_width_b  : integer := 8;
		data_width_b  : integer := 8
	);
	PORT
	(
		clock_a		: in  STD_LOGIC;
		address_a	: in  STD_LOGIC_VECTOR (addr_width_a-1 DOWNTO 0);
		data_a		: in  STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0) := (others => '0');
		clken_a		: in  STD_LOGIC := '1';
		wren_a		: in  STD_LOGIC := '0';
		q_a			: out STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0);
		cs_a        : in  std_logic := '1';

      clock_b		: in  STD_LOGIC;
		address_b	: in  STD_LOGIC_VECTOR (addr_width_b-1 DOWNTO 0) := (others => '0');
		data_b		: in  STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0) := (others => '0');
		clken_b		: in  STD_LOGIC := '1';
		wren_b		: in  STD_LOGIC := '0';
		q_b			: out STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0);
		cs_b        : in  std_logic := '1'
	);
end entity;
architecture xilinx of dpram_dif is
 signal qa : std_logic_vector(data_width_a-1 downto 0);
 signal qb : std_logic_vector(data_width_b-1 downto 0);
 signal wa : std_logic_vector(1-1 downto 0);
 signal wb : std_logic_vector(1-1 downto 0);
begin
 wa <= (others => wren_a) when wren_a = '1' and cs_a = '1' else (others => '0');
 wb <= (others => wren_b) when wren_b = '1' and cs_b = '1' else (others => '0');
 q_a <= qa when cs_a = '1' else (others => '1');
 q_b <= qb when cs_b = '1' else (others => '1');
 ram : xpm_memory_tdpram
 generic map (
 MEMORY_SIZE => (2**addr_width_a)*data_width_a, MEMORY_PRIMITIVE => "block",
 CLOCKING_MODE => "independent_clock",
 MEMORY_INIT_PARAM => "0", USE_MEM_INIT => 1, SIM_ASSERT_CHK => 1,
 WRITE_DATA_WIDTH_A => data_width_a, READ_DATA_WIDTH_A => data_width_a,
 WRITE_DATA_WIDTH_B => data_width_b, READ_DATA_WIDTH_B => data_width_b,
 BYTE_WRITE_WIDTH_A => data_width_a/1, BYTE_WRITE_WIDTH_B => data_width_b/1,
 ADDR_WIDTH_A => addr_width_a, ADDR_WIDTH_B => addr_width_b,
 READ_LATENCY_A => 1, READ_LATENCY_B => 1,
 WRITE_MODE_A => "write_first", WRITE_MODE_B => "write_first")
 port map (
 clka => clock_a, clkb => clock_b,
 ena => clken_a, enb => clken_b, regcea => '1', regceb => '1',
 wea => wa, web => wb, addra => address_a, addrb => address_b,
 dina => data_a, dinb => data_b, douta => qa, doutb => qb,
 rsta => '0', rstb => '0', sleep => '0',
 injectsbiterra => '0', injectdbiterra => '0', injectsbiterrb => '0', injectdbiterrb => '0',
 sbiterra => open, dbiterra => open, sbiterrb => open, dbiterrb => open);
end architecture;
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
library xpm; use xpm.vcomponents.all;
entity dpram_dif_be is
	generic (
		addr_width_a    : integer := 8;
		data_width_a    : integer := 8;
		addr_width_b    : integer := 8;
		data_width_b    : integer := 8;
		width_byteena_a : integer := 1;
		width_byteena_b : integer := 1
	);
	PORT
	(
		clock_a		: in  STD_LOGIC;
		address_a	: in  STD_LOGIC_VECTOR (addr_width_a-1 DOWNTO 0);
		data_a		: in  STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0) := (others => '0');
		clken_a		: in  STD_LOGIC := '1';
		byteena_a   : in  STD_LOGIC_VECTOR(width_byteena_a - 1 downto 0) := (others => '1');
		wren_a		: in  STD_LOGIC := '0';
		q_a			: out STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0);
		cs_a        : in  std_logic := '1';

      clock_b		: in  STD_LOGIC;
		address_b	: in  STD_LOGIC_VECTOR (addr_width_b-1 DOWNTO 0) := (others => '0');
		data_b		: in  STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0) := (others => '0');
		clken_b		: in  STD_LOGIC := '1';
		byteena_b   : in  STD_LOGIC_VECTOR(width_byteena_b - 1 downto 0) := (others => '1');
		wren_b		: in  STD_LOGIC := '0';
		q_b			: out STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0);
		cs_b        : in  std_logic := '1'
	);
end entity;
architecture xilinx of dpram_dif_be is
 signal qa : std_logic_vector(data_width_a-1 downto 0);
 signal qb : std_logic_vector(data_width_b-1 downto 0);
 signal wa : std_logic_vector(width_byteena_a-1 downto 0);
 signal wb : std_logic_vector(width_byteena_b-1 downto 0);
begin
 wa <= byteena_a when wren_a = '1' and cs_a = '1' else (others => '0');
 wb <= byteena_b when wren_b = '1' and cs_b = '1' else (others => '0');
 q_a <= qa when cs_a = '1' else (others => '1');
 q_b <= qb when cs_b = '1' else (others => '1');
 ram : xpm_memory_tdpram
 generic map (
 MEMORY_SIZE => (2**addr_width_a)*data_width_a, MEMORY_PRIMITIVE => "block",
 CLOCKING_MODE => "independent_clock",
 MEMORY_INIT_PARAM => "0", USE_MEM_INIT => 1, SIM_ASSERT_CHK => 1,
 WRITE_DATA_WIDTH_A => data_width_a, READ_DATA_WIDTH_A => data_width_a,
 WRITE_DATA_WIDTH_B => data_width_b, READ_DATA_WIDTH_B => data_width_b,
 BYTE_WRITE_WIDTH_A => data_width_a/width_byteena_a, BYTE_WRITE_WIDTH_B => data_width_b/width_byteena_b,
 ADDR_WIDTH_A => addr_width_a, ADDR_WIDTH_B => addr_width_b,
 READ_LATENCY_A => 1, READ_LATENCY_B => 1,
 WRITE_MODE_A => "write_first", WRITE_MODE_B => "write_first")
 port map (
 clka => clock_a, clkb => clock_b,
 ena => clken_a, enb => clken_b, regcea => '1', regceb => '1',
 wea => wa, web => wb, addra => address_a, addrb => address_b,
 dina => data_a, dinb => data_b, douta => qa, doutb => qb,
 rsta => '0', rstb => '0', sleep => '0',
 injectsbiterra => '0', injectdbiterra => '0', injectsbiterrb => '0', injectdbiterrb => '0',
 sbiterra => open, dbiterra => open, sbiterrb => open, dbiterrb => open);
end architecture;
