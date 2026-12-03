#create input clock which is 12MHz
create_clock -name CLK12M -period 83.333 [get_ports {CLK12M}]

#derive PLL clocks
derive_pll_clocks

#derive clock uncertainty
derive_clock_uncertainty

#set false path
set_false_path -from [get_ports {USER_BTN}]
set_false_path -from [get_ports {LED*}]
set_false_path -to [get_ports {LED*}]
set_false_path -from [get_ports {FT2232H_TX}]
set_false_path -to [get_ports {FT2232H_RX}]

proc apply_flash_constr {} {
  set sys_clk {U_PLL1|altpll_component|auto_generated|pll1|clk[0]}
  create_generated_clock -name FLASH_CLK -source [get_pins $sys_clk] -divide_by 2 [get_pins {boot_ctl:\GEN_SDRAM:U_BOOT_CTL|flash_spi:U_FLASH_SPI|state.S_low|q}]

  set_multicycle_path  -setup -start -to [get_ports {FLASH_DI}] 2
  set_multicycle_path  -hold  -start -to [get_ports {FLASH_DI}] 1

  set_multicycle_path  -setup -start -to [get_ports {FLASH_CS}] 3
  set_multicycle_path  -hold  -start -to [get_ports {FLASH_CS}] 2

  set_output_delay -clock FLASH_CLK -max 5.000 [get_ports {FLASH_CS}]
  set_output_delay -clock FLASH_CLK -min -5.000 [get_ports {FLASH_CS}]

  set_output_delay -clock FLASH_CLK -max 2.000 [get_ports {FLASH_DI}]
  set_output_delay -clock FLASH_CLK -min -3.000 [get_ports {FLASH_DI}]

  set_input_delay -clock FLASH_CLK -max 6.000 [get_ports {FLASH_DO}]
  set_input_delay -clock FLASH_CLK -min 2.000 [get_ports {FLASH_DO}]
}

proc apply_sdram_constr {} {
  set sys_clk {U_PLL1|altpll_component|auto_generated|pll1|clk[0]}
  set pll_sdram_clk_pin [get_pins {U_PLL1|altpll_component|auto_generated|pll1|clk[1]}]
  create_generated_clock -name {sdram_clk_ext} -source $pll_sdram_clk_pin [get_ports {SDRAM_CLK}]

  set tIS 1.500
  set tIH 0.800
  set tAC 6.000
  set tOH 2.500

  set t_pcb_clk_min 0.150
  set t_pcb_clk_max 0.250
  set t_pcb_data_min 0.150
  set t_pcb_data_max 0.250

  set out_delay_max [expr {$tIS + $t_pcb_data_max - $t_pcb_clk_min}]
  set out_delay_min [expr {-$tIH + $t_pcb_data_min - $t_pcb_clk_max}]
  set in_delay_max [expr {$tAC + $t_pcb_clk_max + $t_pcb_data_max}]
  set in_delay_min [expr {$tOH + $t_pcb_clk_min + $t_pcb_data_min}]

  set sdram_outputs [get_ports {SDRAM_A[*] SDRAM_BA[*] SDRAM_CAS SDRAM_RAS SDRAM_WE SDRAM_DQM[*] SDRAM_DQ[*]}]
  set_output_delay -clock {sdram_clk_ext} -max $out_delay_max $sdram_outputs
  set_output_delay -clock {sdram_clk_ext} -min $out_delay_min $sdram_outputs
  set_input_delay -clock {sdram_clk_ext} -max $in_delay_max [get_ports {SDRAM_DQ[*]}]
  set_input_delay -clock {sdram_clk_ext} -min $in_delay_min [get_ports {SDRAM_DQ[*]}]

  set_multicycle_path -from [get_clocks {sdram_clk_ext}] -to [get_clocks $sys_clk] -setup -end 2
  set_multicycle_path -from [get_clocks {sdram_clk_ext}] -to [get_clocks $sys_clk] -hold -end 1
}

proc apply_vga_constr {} {
  # set vga_clk {U_PLL1|altpll_component|auto_generated|pll1|clk[0]}
  # set_output_delay -clock $vga_clk -max 9.000 [get_ports {AIN* USER_DIO*}]
  # set_output_delay -clock $vga_clk -min -9.000 [get_ports {AIN* USER_DIO*}]
  # set_max_skew -to [get_ports {AIN* USER_DIO*}] 5.000
  set_false_path -to [get_ports {AIN* USER_DIO*}]
}

apply_flash_constr
apply_sdram_constr
apply_vga_constr
