library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 

use work.pRDP.all;
use work.pFunctions.all;

entity RDP_CombineAlpha is
   port 
   (
      clk1x                   : in  std_logic;
      trigger                 : in  std_logic;
      mode2                   : in  std_logic;
      step2                   : in  std_logic;
      
      error_combineAlpha      : out std_logic;
   
      settings_otherModes     : in  tsettings_otherModes;
      settings_combineMode    : in  tsettings_combineMode;
      settings_primcolor      : in  tsettings_primcolor;
      settings_envcolor       : in  tsettings_envcolor;
     
      pipeInColor             : in  tcolor4_u9;
      tex_alpha               : in  unsigned(7 downto 0);
      tex2_alpha              : in  unsigned(7 downto 0);
      lod_frac                : in  unsigned(8 downto 0);
      cvgCount                : in  unsigned(3 downto 0);
      cvgFB                   : in  unsigned(2 downto 0);
      ditherAlpha             : in  unsigned(2 downto 0);

      cvg_overflow            : out std_logic;
      combine_alpha           : out unsigned(7 downto 0) := (others => '0');
      combine_alpha2          : out unsigned(7 downto 0) := (others => '0');
      combine_alpha_save      : out signed(9 downto 0) := (others => '0');
      combine_CVGCount        : out unsigned(3 downto 0) := (others => '0')
   );
end entity;

library unisim; use unisim.vcomponents.all;

architecture arch of RDP_CombineAlpha is

   signal mode_sub1          : unsigned(2 downto 0);
   signal mode_sub2          : unsigned(2 downto 0);
   signal mode_mul           : unsigned(2 downto 0);
   signal mode_add           : unsigned(2 downto 0);
                             
   signal alpha_sub1         : signed(9 downto 0);
   signal alpha_sub2         : signed(9 downto 0);
   signal alpha_mul          : signed(9 downto 0);
   signal alpha_add          : signed(9 downto 0);
                             
   signal combiner_sub       : signed(9 downto 0);
   signal combiner_mul       : signed(19 downto 0);
   signal combiner_add       : signed(19 downto 0);
   signal combiner_cut       : signed(11 downto 0);
   signal combiner_result    : unsigned(8 downto 0);
   signal cvgmul             : unsigned(12 downto 0);
   signal cvgCount_select    : unsigned(3 downto 0);

   signal combine_alpha_next : signed(9 downto 0) := (others => '0');
   
   --combine2
   signal cvgmul2            : unsigned(12 downto 0);
   signal combiner_result2   : unsigned(8 downto 0) := (others => '0');
   signal cvgCount2          : unsigned(3 downto 0) := (others => '0');
   signal ditherAlpha2       : unsigned(2 downto 0) := (others => '0');

   -- Nexys Video: keep the 10x10 multiply in a DSP, small coverage in LUTs.
   attribute use_dsp : string;
   attribute use_dsp of combiner_mul : signal is "yes";
   attribute use_dsp of cvgmul, cvgmul2 : signal is "no";

   -- combiner_result is clamped to 0..256. For count 0..15 its rounded
   -- product fits 12 bits. The original four-bit coverage sum overflows
   -- exactly when 8 <= floor((alpha*count+4)/256)+fb < 16.
   -- Compare alpha with precomputed lower/upper thresholds instead; division
   -- occurs only while constructing these constants, never in hardware.
   type cvg_threshold_table is array(0 to 127) of unsigned(8 downto 0);
   function make_cvg_threshold(boundary : natural) return cvg_threshold_table is
      variable result : cvg_threshold_table;
      variable threshold : natural;
   begin
      for count in 0 to 15 loop
         for fb in 0 to 7 loop
            threshold := 257;
            if count /= 0 then
               threshold := ((boundary-fb)*256-4 + count-1)/count;
               if threshold > 257 then threshold := 257; end if;
            end if;
            result(count*8+fb) := to_unsigned(threshold,9);
         end loop;
      end loop;
      return result;
   end function;
   constant cvg_lower : cvg_threshold_table := make_cvg_threshold(8);
   constant cvg_upper : cvg_threshold_table := make_cvg_threshold(16);
   signal cvg_lookup : integer range 0 to 127;

   signal alpha_dsp_a : std_logic_vector(29 downto 0);
   signal alpha_dsp_d : std_logic_vector(24 downto 0);
   signal alpha_dsp_c, alpha_dsp_p : std_logic_vector(47 downto 0);

begin 

   mode_sub1 <= settings_combineMode.combine_sub_a_A_0 when (mode2 = '1' and step2 = '1') else settings_combineMode.combine_sub_a_A_1;
   mode_sub2 <= settings_combineMode.combine_sub_b_A_0 when (mode2 = '1' and step2 = '1') else settings_combineMode.combine_sub_b_A_1;
   mode_mul  <= settings_combineMode.combine_mul_A_0   when (mode2 = '1' and step2 = '1') else settings_combineMode.combine_mul_A_1;
   mode_add  <= settings_combineMode.combine_add_A_0   when (mode2 = '1' and step2 = '1') else settings_combineMode.combine_add_A_1;
   
   process (all)
   begin
      
      alpha_sub1 <= (others => '0');
      case (to_integer(mode_sub1)) is
         when 0 => alpha_sub1 <= combine_alpha_next;
         when 1 => alpha_sub1 <= "00" & signed(tex_alpha);
         when 2 => alpha_sub1 <= "00" & signed(tex2_alpha);
         when 3 => alpha_sub1 <= "00" & signed(settings_primcolor.prim_A);
         when 4 => alpha_sub1 <= '0' & signed(pipeInColor(3));
         when 5 => alpha_sub1 <= "00" & signed(settings_envcolor.env_A);
         when 6 => alpha_sub1 <= 10x"100";
         when 7 => alpha_sub1 <= (others => '0');
         when others => null;
      end case;
      
      alpha_sub2 <= (others => '0');
      case (to_integer(mode_sub2)) is
         when 0 => alpha_sub2 <= combine_alpha_next;
         when 1 => alpha_sub2 <= "00" & signed(tex_alpha);
         when 2 => alpha_sub2 <= "00" & signed(tex2_alpha);
         when 3 => alpha_sub2 <= "00" & signed(settings_primcolor.prim_A);
         when 4 => alpha_sub2 <= '0' & signed(pipeInColor(3));
         when 5 => alpha_sub2 <= "00" & signed(settings_envcolor.env_A);
         when 6 => alpha_sub2 <= 10x"100";
         when 7 => alpha_sub2 <= (others => '0');
         when others => null;
      end case;
      
      alpha_mul <= (others => '0');
      case (to_integer(mode_mul)) is
         when 0 => alpha_mul <= resize(signed(lod_frac),10);
         when 1 => alpha_mul <= "00" & signed(tex_alpha);
         when 2 => alpha_mul <= "00" & signed(tex2_alpha);
         when 3 => alpha_mul <= "00" & signed(settings_primcolor.prim_A);
         when 4 => alpha_mul <= '0' & signed(pipeInColor(3));
         when 5 => alpha_mul <= "00" & signed(settings_envcolor.env_A);
         when 6 => alpha_mul <= "00" & signed(settings_primcolor.prim_levelFrac);
         --when 7 => alpha_sub2 <= (others => '0');
         when others => null;
      end case;
      
      alpha_add <= (others => '0');
      case (to_integer(mode_add)) is
         when 0 => alpha_add <= combine_alpha_next;
         when 1 => alpha_add <= "00" & signed(tex_alpha);
         when 2 => alpha_add <= "00" & signed(tex2_alpha);
         when 3 => alpha_add <= "00" & signed(settings_primcolor.prim_A);
         when 4 => alpha_add <= '0' & signed(pipeInColor(3));
         when 5 => alpha_add <= "00" & signed(settings_envcolor.env_A);
         when 6 => alpha_add <= 10x"100";
         when 7 => alpha_add <= (others => '0');
         when others => null;
      end case;

   end process;
   
   -- Shift the 10-bit operands into the top of the 25-bit pre-adder.
   -- Its wrap at bit 25 is then exactly the original subtraction's wrap at
   -- bit 10. Remove the 15 fractional zero bits after multiplication/addition.
   -- Every DSP pipeline is disabled: no cycle or handshake changes.
   alpha_dsp_a <= std_logic_vector(shift_left(resize(alpha_sub2,30),15));
   alpha_dsp_d <= std_logic_vector(shift_left(resize(alpha_sub1,25),15));
   alpha_dsp_c <= std_logic_vector(shift_left(resize(alpha_add & x"80",48),15));
   alpha_arithmetic : DSP48E1
   generic map(AREG=>0,ACASCREG=>0,BREG=>0,BCASCREG=>0,CREG=>0,DREG=>0,
      ADREG=>0,MREG=>0,PREG=>0,ALUMODEREG=>0,INMODEREG=>0,OPMODEREG=>0,
      CARRYINREG=>0,CARRYINSELREG=>0,USE_DPORT=>true,
      USE_MULT=>"MULTIPLY",USE_PATTERN_DETECT=>"NO_PATDET")
   port map(A=>alpha_dsp_a,D=>alpha_dsp_d,B=>std_logic_vector(resize(alpha_mul,18)),
      C=>alpha_dsp_c,P=>alpha_dsp_p,CLK=>clk1x,
      INMODE=>"01100",OPMODE=>"0110101",ALUMODE=>"0000",
      CARRYINSEL=>"000",CARRYIN=>'0',CARRYCASCIN=>'0',MULTSIGNIN=>'0',
      ACIN=>(others=>'0'),BCIN=>(others=>'0'),PCIN=>(others=>'0'),
      CEA1=>'0',CEA2=>'0',CEAD=>'0',CEB1=>'0',CEB2=>'0',CEC=>'0',CED=>'0',
      CEM=>'0',CEP=>'0',CEALUMODE=>'0',CEINMODE=>'0',CECTRL=>'0',CECARRYIN=>'0',
      RSTA=>'0',RSTB=>'0',RSTC=>'0',RSTD=>'0',RSTM=>'0',RSTP=>'0',
      RSTALUMODE=>'0',RSTINMODE=>'0',RSTCTRL=>'0',RSTALLCARRYIN=>'0',
      ACOUT=>open,BCOUT=>open,PCOUT=>open,CARRYCASCOUT=>open,CARRYOUT=>open,
      MULTSIGNOUT=>open,OVERFLOW=>open,UNDERFLOW=>open,
      PATTERNDETECT=>open,PATTERNBDETECT=>open);
   combiner_add <= signed(alpha_dsp_p(34 downto 15));
   combiner_cut <= combiner_add(19 downto 8);
   
   
   combiner_result <= 9x"000" when (combiner_cut(8 downto 7) = "11") else
                      9x"100" when (combiner_cut(8) = '1' or combiner_cut(7 downto 0) = x"FF") else
                      '0' & unsigned(combiner_cut(7 downto 0));
                      
   -- Calculate the ordinary 8-bit product alongside the clamp decision.
   -- The three reachable combiner_result cases are 0, 256, or raw low 8 bits.
   -- This keeps the clamp flag out of the multiplier's input logic.
   cvgmul <= to_unsigned(4,13) when combiner_cut(8 downto 7) = "11" else
             ('0' & cvgCount & x"04") when
                combiner_cut(8) = '1' or combiner_cut(7 downto 0) = x"FF" else
             resize(unsigned(combiner_cut(7 downto 0)) * cvgCount,13) + 4;
   
   cvgCount_select <= cvgmul(11 downto 8) when (settings_otherModes.cvgTimesAlpha = '1') else cvgCount;

   cvg_lookup <= to_integer(cvgCount)*8 + to_integer(cvgFB);
   cvg_overflow <= '1' when
      (settings_otherModes.cvgTimesAlpha = '1' and
       combiner_result >= cvg_lower(cvg_lookup) and combiner_result < cvg_upper(cvg_lookup)) or
      (settings_otherModes.cvgTimesAlpha = '0' and cvgFB + cvgCount >= 8)
      else '0';

   combine_alpha_save <= combine_alpha_next;
   
   -- combine2
   cvgmul2 <= (combiner_result2 * cvgCount2) + 4;

   process (clk1x)
      variable calc_alpha : unsigned(8 downto 0);
      variable calc_alpha2 : unsigned(8 downto 0);
   begin
      if rising_edge(clk1x) then
      
         error_combineAlpha <= '0';
         
         if (step2 = '1' or trigger = '1') then
            combine_alpha_next <= combiner_cut(9 downto 0);
         end if;
         
         calc_alpha := combiner_result;
            
         if (settings_otherModes.alphaCvgSelect = '0') then
            if (settings_otherModes.key = '0') then
               calc_alpha := combiner_result + to_integer(ditherAlpha);
            else
               error_combineAlpha <= '1'; -- todo: key alpha mode
            end if;
         else
            if (settings_otherModes.cvgTimesAlpha = '1') then
               calc_alpha := cvgmul(11 downto 3);
            else 
               calc_alpha := cvgCount(3 downto 0) & "00000";
            end if;
         end if;
            
         if (calc_alpha(8) = '1') then
            calc_alpha := 9x"0FF";
         end if;
            
         if (trigger = '1') then
            combine_alpha    <= calc_alpha(7 downto 0);
            combine_CVGCount <= cvgCount_select;
         end if;
         
         -- combine2
         if (step2 = '1') then
            combiner_result2 <= combiner_result;
            cvgCount2        <= cvgCount;
            ditherAlpha2     <= ditherAlpha;
         end if;
         
         calc_alpha2 := combiner_result2;
            
         if (settings_otherModes.alphaCvgSelect = '0') then
            if (settings_otherModes.key = '0') then
               calc_alpha2 := combiner_result2 + to_integer(ditherAlpha2);
            else
               error_combineAlpha <= '1'; -- todo: key alpha mode
            end if;
         else
            if (settings_otherModes.cvgTimesAlpha = '1') then
               calc_alpha2 := cvgmul2(11 downto 3);
            else 
               calc_alpha2 := cvgCount2(3 downto 0) & "00000";
            end if;
         end if;
            
         if (calc_alpha2(8) = '1') then
            calc_alpha2 := 9x"0FF";
         end if;
         
         if (trigger = '1') then
            combine_alpha2 <= calc_alpha2(7 downto 0);
         end if;
         
      end if;
   end process;

end architecture;





