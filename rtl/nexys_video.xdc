set_property -dict { PACKAGE_PIN G21  IOSTANDARD LVCMOS12 } [get_ports { sw[2] }]; #IO_L24P_T3_16 Sch=sw[2]
set_property -dict { PACKAGE_PIN T5    IOSTANDARD LVCMOS33 } [get_ports { ac_bclk }]; #IO_L14P_T2_SRCC_34 Sch=ac_bclk
set_property -dict { PACKAGE_PIN W6    IOSTANDARD LVCMOS33 } [get_ports { ac_dac_sdata }]; #IO_L15P_T2_DQS_34 Sch=ac_dac_sdata
set_property -dict { PACKAGE_PIN U5    IOSTANDARD LVCMOS33 } [get_ports { ac_lrclk }]; #IO_L14N_T2_SRCC_34 Sch=ac_lrclk
set_property -dict { PACKAGE_PIN U6    IOSTANDARD LVCMOS33 } [get_ports { ac_mclk }]; #IO_L16P_T2_34 Sch=ac_mclk
set_property -dict { PACKAGE_PIN W5    IOSTANDARD LVCMOS33 } [get_ports { scl }]; #IO_L15N_T2_DQS_34 Sch=scl
set_property -dict { PACKAGE_PIN V5    IOSTANDARD LVCMOS33 } [get_ports { sda }]; #IO_L16N_T2_34 Sch=sda
# Nexys Video Rev A, xc7a200tsbg484-1; arcade JA canonical map.
set_property -dict { PACKAGE_PIN R4    IOSTANDARD LVCMOS33 } [get_ports { clk }]; #IO_L13P_T2_MRCC_34 Sch=sysclk
set_property -dict { PACKAGE_PIN T14   IOSTANDARD LVCMOS25 } [get_ports { led[0] }]; #IO_L15P_T2_DQS_13 Sch=led[0]
set_property -dict { PACKAGE_PIN T15   IOSTANDARD LVCMOS25 } [get_ports { led[1] }]; #IO_L15N_T2_DQS_13 Sch=led[1]
set_property -dict { PACKAGE_PIN T16   IOSTANDARD LVCMOS25 } [get_ports { led[2] }]; #IO_L17P_T2_13 Sch=led[2]
set_property -dict { PACKAGE_PIN U16   IOSTANDARD LVCMOS25 } [get_ports { led[3] }]; #IO_L17N_T2_13 Sch=led[3]
set_property -dict { PACKAGE_PIN V15   IOSTANDARD LVCMOS25 } [get_ports { led[4] }]; #IO_L14N_T2_SRCC_13 Sch=led[4]
set_property -dict { PACKAGE_PIN W16   IOSTANDARD LVCMOS25 } [get_ports { led[5] }]; #IO_L16N_T2_13 Sch=led[5]
set_property -dict { PACKAGE_PIN W15   IOSTANDARD LVCMOS25 } [get_ports { led[6] }]; #IO_L16P_T2_13 Sch=led[6]
set_property -dict { PACKAGE_PIN Y13   IOSTANDARD LVCMOS25 } [get_ports { led[7] }]; #IO_L5P_T0_13 Sch=led[7]
set_property -dict { PACKAGE_PIN B22 IOSTANDARD LVCMOS12 } [get_ports { btnc }]; #IO_L20N_T3_16 Sch=btnc
set_property -dict { PACKAGE_PIN D22 IOSTANDARD LVCMOS12 } [get_ports { btnd }]; #IO_L22N_T3_16 Sch=btnd
set_property -dict { PACKAGE_PIN C22 IOSTANDARD LVCMOS12 } [get_ports { btnl }]; #IO_L20P_T3_16 Sch=btnl
set_property -dict { PACKAGE_PIN D14 IOSTANDARD LVCMOS12 } [get_ports { btnr }]; #IO_L6P_T0_16 Sch=btnr
set_property -dict { PACKAGE_PIN F15 IOSTANDARD LVCMOS12 } [get_ports { btnu }]; #IO_0_16 Sch=btnu
set_property -dict { PACKAGE_PIN G4  IOSTANDARD LVCMOS15 } [get_ports { cpu_resetn }]; #IO_L12N_T1_MRCC_35 Sch=cpu_resetn
set_property -dict { PACKAGE_PIN E22  IOSTANDARD LVCMOS12 } [get_ports { sw[0] }]; #IO_L22P_T3_16 Sch=sw[0]
set_property -dict { PACKAGE_PIN F21  IOSTANDARD LVCMOS12 } [get_ports { sw[1] }]; #IO_25_16 Sch=sw[1]
set_property -dict { PACKAGE_PIN U1    IOSTANDARD TMDS_33  } [get_ports { tmds_clk_n }]; #IO_L1N_T0_34 Sch=hdmi_tx_clk_n
set_property -dict { PACKAGE_PIN T1    IOSTANDARD TMDS_33  } [get_ports { tmds_clk_p }]; #IO_L1P_T0_34 Sch=hdmi_tx_clk_p
set_property -dict { PACKAGE_PIN Y1    IOSTANDARD TMDS_33  } [get_ports { tmds_d_n[0] }]; #IO_L5N_T0_34 Sch=hdmi_tx_n[0]
set_property -dict { PACKAGE_PIN W1    IOSTANDARD TMDS_33  } [get_ports { tmds_d_p[0] }]; #IO_L5P_T0_34 Sch=hdmi_tx_p[0]
set_property -dict { PACKAGE_PIN AB1   IOSTANDARD TMDS_33  } [get_ports { tmds_d_n[1] }]; #IO_L7N_T1_34 Sch=hdmi_tx_n[1]
set_property -dict { PACKAGE_PIN AA1   IOSTANDARD TMDS_33  } [get_ports { tmds_d_p[1] }]; #IO_L7P_T1_34 Sch=hdmi_tx_p[1]
set_property -dict { PACKAGE_PIN AB2   IOSTANDARD TMDS_33  } [get_ports { tmds_d_n[2] }]; #IO_L8N_T1_34 Sch=hdmi_tx_n[2]
set_property -dict { PACKAGE_PIN AB3   IOSTANDARD TMDS_33  } [get_ports { tmds_d_p[2] }]; #IO_L8P_T1_34 Sch=hdmi_tx_p[2]
set_property -dict { PACKAGE_PIN AA19  IOSTANDARD LVCMOS33 } [get_ports { uart_tx }]; #IO_L15P_T2_DQS_RDWR_B_14 Sch=uart_rx_out
set_property -dict { PACKAGE_PIN V18   IOSTANDARD LVCMOS33 } [get_ports { uart_rx }]; #IO_L14P_T2_SRCC_14 Sch=uart_tx_in
set_property -dict { PACKAGE_PIN W19   IOSTANDARD LVCMOS33 } [get_ports { sd_clk }]; #IO_L12P_T1_MRCC_14 Sch=sd_cclk
set_property -dict { PACKAGE_PIN T18   IOSTANDARD LVCMOS33 } [get_ports { sd_cd }]; #IO_L20N_T3_A07_D23_14 Sch=sd_cd
set_property -dict { PACKAGE_PIN W20   IOSTANDARD LVCMOS33 } [get_ports { sd_cmd }]; #IO_L12N_T1_MRCC_14 Sch=sd_cmd
set_property -dict { PACKAGE_PIN V19   IOSTANDARD LVCMOS33 } [get_ports { sd_dat0 }]; #IO_L14N_T2_SRCC_14 Sch=sd_d[0]
set_property -dict { PACKAGE_PIN T21   IOSTANDARD LVCMOS33 } [get_ports { sd_dat1 }]; #IO_L4P_T0_D04_14 Sch=sd_d[1]
set_property -dict { PACKAGE_PIN T20   IOSTANDARD LVCMOS33 } [get_ports { sd_dat2 }]; #IO_L6N_T0_D08_VREF_14 Sch=sd_d[2]
set_property -dict { PACKAGE_PIN U18   IOSTANDARD LVCMOS33 } [get_ports { sd_dat3 }]; #IO_L18N_T2_A11_D27_14 Sch=sd_d[3]
set_property -dict { PACKAGE_PIN V20   IOSTANDARD LVCMOS33 } [get_ports { sd_reset }]; #IO_L11N_T1_SRCC_14 Sch=sd_reset
set_property -dict {PACKAGE_PIN AB22 IOSTANDARD LVCMOS33} [get_ports nes1_latch]
set_property -dict {PACKAGE_PIN AB21 IOSTANDARD LVCMOS33} [get_ports nes1_pulse]
set_property -dict {PACKAGE_PIN AB20 IOSTANDARD LVCMOS33} [get_ports nes1_data]
set_property -dict {PACKAGE_PIN Y21 IOSTANDARD LVCMOS33} [get_ports nes2_latch]
set_property -dict {PACKAGE_PIN AA21 IOSTANDARD LVCMOS33} [get_ports nes2_pulse]
set_property -dict {PACKAGE_PIN AA20 IOSTANDARD LVCMOS33} [get_ports nes2_data]
set_property PULLUP true [get_ports {nes1_data nes2_data sd_dat0 sd_cd uart_rx}]
create_clock -period 10.000 -name sys_clk [get_ports clk]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
# Input switches and controller data enter explicit synchronizers.
set_false_path -from [get_ports {nes1_data nes2_data btnu btnd btnl btnr btnc sw[*] sd_cd cpu_resetn}]

# SPI 15.625 MHz; sample the card after a 32ns half-period.
# The external delay is referenced to the MMCM clock, not the SCK pad:
# allow 4.5ns clock insertion + 7ns clock-to-pad + 14ns SD default-speed
# response + 2ns board round trip, rounded up to 28ns. Bound clock-to-pad
# explicitly so subsequent routing cannot invalidate this budget.
set_max_delay -datapath_only 7.0 -from [get_cells -hier -filter {NAME =~ */spi_io_master/o_SPI_Clk_reg}] -to [get_ports sd_clk]
set_input_delay -clock [get_clocks -of_objects [get_pins clocks/b_clk1x/O]] -max 28 [get_ports sd_dat0]
set_input_delay -clock [get_clocks -of_objects [get_pins clocks/b_clk1x/O]] -min 0 [get_ports sd_dat0]
# MISO changes following the falling SCK edge and is captured on the rising
# edge two clk1x cycles later. SPI_Master's registered SCK and RX enable have
# the same one-cycle delay, so the 32ns window is preserved at the pins.
set_multicycle_path 2 -setup -from [get_ports sd_dat0]
# Capture is disabled at the intervening clk1x edges. After a capture the
# card cannot launch another bit until falling SCK, two clk1x cycles later.
# Shift the hold check one cycle earlier than the usual setup-1 exception;
# this retains a conservative 16ns window inside the actual 32ns hold window.
set_multicycle_path 2 -hold -from [get_ports sd_dat0]
# The core's VI/AI asynchronous boundary uses its upstream synchronizer stages.
# Keep the related 62.5/93.75/125 MHz core clocks timed against one another.
set core_clks [get_clocks -of_objects [get_pins {clocks/b_clk1x/O clocks/b_clk93/O clocks/b_clk2x/O}]]
set vi_clks [get_clocks -of_objects [get_pins clocks/video_mux/O]]
set_false_path -from $core_clks -to $vi_clks
set_false_path -from $vi_clks -to $core_clks
set_clock_groups -physically_exclusive -group [get_clocks -of_objects [get_pins clocks/video_3/CLKOUT0]] -group [get_clocks -of_objects [get_pins clocks/video_4/CLKOUT0]]
# XPM async FIFOs carry their own synchronizer and Gray-code bus constraints.
# These separate slow control inputs have explicit two-flop synchronizers.
set_false_path -to [get_cells -hier -regexp {.*(calib_sync|overlay_sync|pal_sync|mode_sync|loaded_vi_sync|loaded_pixel_sync|uart_sync)_reg\[0\]}]
set_false_path -to [get_cells -hier -regexp {.*video/(capture_reset|display_reset)_reg\[0\]}]
set_false_path -to [get_cells -hier -regexp {.*memory/reset_(1x|2x|ui)_reg\[0\]}]
# Only the first stage samples the asynchronous MIG reset. Stage 1 and every
# XPM reset FSM endpoint remain timed in the FIFO's write-clock domain.
set_false_path -to [get_cells -hier -regexp {.*memory/(q[012]|r[012])/wr_reset_reg\[0\]}]
# The host reset is sampled through three flip-flops; BRAM controls use the
# final stage, whose assertion and deassertion are both timed synchronously.
set_false_path -to [get_cells -regexp {rst_pipe_reg\[0\]}]
