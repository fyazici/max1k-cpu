library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

library std;
use std.env.all;

entity tb_cpu is
end entity tb_cpu;

architecture rtl of tb_cpu is
  signal CLK12M : std_logic := '0';
  signal LED    : std_logic_vector(7 downto 0);

  signal clk   : std_logic;
  signal reset : std_logic;

  signal wb_ibus_adr  : std_logic_vector(31 downto 0);
  signal wb_ibus_din  : std_logic_vector(31 downto 0);
  signal wb_ibus_dout : std_logic_vector(31 downto 0);
  signal wb_ibus_we   : std_logic;
  signal wb_ibus_sel  : std_logic_vector(3 downto 0);
  signal wb_ibus_stb  : std_logic;
  signal wb_ibus_cyc  : std_logic;
  signal wb_ibus_ack  : std_logic;

  signal wb_dbus_adr  : std_logic_vector(31 downto 0);
  signal wb_dbus_din  : std_logic_vector(31 downto 0);
  signal wb_dbus_dout : std_logic_vector(31 downto 0);
  signal wb_dbus_we   : std_logic;
  signal wb_dbus_sel  : std_logic_vector(3 downto 0);
  signal wb_dbus_stb  : std_logic;
  signal wb_dbus_cyc  : std_logic;
  signal wb_dbus_ack  : std_logic;
begin

  CLK12M <= not(CLK12M) after 41.667 ns;

  uut : entity work.top
    generic map
    (
      G_SIM_MODE  => TRUE,
      G_INIT_FILE => "D:\\Files\\max1k\\max1k-cpu\\tb\\testsuite4\\main.mif"
    )
    port map
    (
      CLK12M     => CLK12M,
      LED        => open,
      USER_BTN   => '0',
      SDRAM_A    => open,
      SDRAM_BA   => open,
      SDRAM_CLK  => open,
      SDRAM_CKE  => open,
      SDRAM_CAS  => open,
      SDRAM_CS   => open,
      SDRAM_RAS  => open,
      SDRAM_WE   => open,
      SDRAM_DQM  => open,
      SDRAM_DQ   => open,
      FLASH_CLK  => open,
      FLASH_CS   => open,
      FLASH_HOLD => open,
      FLASH_WP   => open,
      FLASH_DI   => open,
      FLASH_DO   => '0',
      FT2232H_RX => open,
      FT2232H_TX => '1',
      USER_DIO   => open,
      PIO        => open,
      AIN        => open
    );

  process
    variable v_ctr : natural := 0;
  begin
    << signal .tb_cpu.uut.U_ICACHE.cache_mask : std_logic_vector(31 downto 0) >> <= force x"00000001";
    << signal .tb_cpu.uut.U_DCACHE.cache_mask : std_logic_vector(31 downto 0) >> <= force x"00000001";
    loop
      report "tic toc";
      wait for 100 us;
    end loop;
  end process;

  clk   <= << signal .tb_cpu.uut.clk   : std_logic >> ;
  reset <= << signal .tb_cpu.uut.clk : std_logic >> ;

  wb_ibus_cyc  <= << signal .tb_cpu.uut.wb_ibus_cyc   : std_logic >> ;
  wb_ibus_stb  <= << signal .tb_cpu.uut.wb_ibus_stb   : std_logic >> ;
  wb_ibus_adr  <= << signal .tb_cpu.uut.wb_ibus_adr   : std_logic_vector(31 downto 0) >> ;
  wb_ibus_we   <= << signal .tb_cpu.uut.wb_ibus_we     : std_logic >> ;
  wb_ibus_sel  <= << signal .tb_cpu.uut.wb_ibus_sel   : std_logic_vector(3 downto 0) >> ;
  wb_ibus_dout <= << signal .tb_cpu.uut.wb_ibus_dout : std_logic_vector(31 downto 0) >> ;
  wb_ibus_din  <= << signal .tb_cpu.uut.wb_ibus_din   : std_logic_vector(31 downto 0) >> ;
  wb_ibus_ack  <= << signal .tb_cpu.uut.wb_ibus_ack   : std_logic >> ;

  wb_dbus_cyc  <= << signal .tb_cpu.uut.wb_dbus_cyc   : std_logic >> ;
  wb_dbus_stb  <= << signal .tb_cpu.uut.wb_dbus_stb   : std_logic >> ;
  wb_dbus_adr  <= << signal .tb_cpu.uut.wb_dbus_adr   : std_logic_vector(31 downto 0) >> ;
  wb_dbus_we   <= << signal .tb_cpu.uut.wb_dbus_we     : std_logic >> ;
  wb_dbus_sel  <= << signal .tb_cpu.uut.wb_dbus_sel   : std_logic_vector(3 downto 0) >> ;
  wb_dbus_dout <= << signal .tb_cpu.uut.wb_dbus_dout : std_logic_vector(31 downto 0) >> ;
  wb_dbus_din  <= << signal .tb_cpu.uut.wb_dbus_din   : std_logic_vector(31 downto 0) >> ;
  wb_dbus_ack  <= << signal .tb_cpu.uut.wb_dbus_ack   : std_logic >> ;

  U_WBLOG_DBUS : entity work.wb_logger
    generic map(
      G_ID       => "DBUS",
      G_FILENAME => "dbus_pp.csv"
    )
    port map
    (
      clk   => clk,
      reset => reset,

      s_cyc  => wb_dbus_cyc,
      s_stb  => wb_dbus_stb,
      s_adr  => wb_dbus_adr,
      s_we   => wb_dbus_we,
      s_sel  => wb_dbus_sel,
      s_din  => wb_dbus_dout,
      s_dout => wb_dbus_din,
      s_ack  => wb_dbus_ack
    );

  U_WBLOG_IBUS : entity work.wb_logger
    generic map(
      G_ID       => "IBUS",
      G_FILENAME => "ibus_pp.csv"
    )
    port map
    (
      clk   => clk,
      reset => reset,

      s_cyc  => wb_ibus_cyc,
      s_stb  => wb_ibus_stb,
      s_adr  => wb_ibus_adr,
      s_we   => wb_ibus_we,
      s_sel  => wb_ibus_sel,
      s_din  => wb_ibus_dout,
      s_dout => wb_ibus_din,
      s_ack  => wb_ibus_ack
    );

  PROC_EBREAK : process
  begin
    loop
      wait until rising_edge(clk);
      if wb_ibus_cyc = '1' and wb_ibus_ack = '1' and wb_ibus_din = x"00100073" then
        report "ebreak received";
        wait for 1 us;
        stop;
      end if;
    end loop;
    wait;
  end process;

end architecture;