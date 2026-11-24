library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity s_memory is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    dbus_adr  : out std_logic_vector(31 downto 0);
    dbus_din  : in std_logic_vector(31 downto 0);
    dbus_dout : out std_logic_vector(31 downto 0);
    dbus_we   : out std_logic;
    dbus_sel  : out std_logic_vector(3 downto 0);
    dbus_stb  : out std_logic;
    dbus_cyc  : out std_logic;
    dbus_ack  : in std_logic;

    e2m_vld : in std_logic;
    e2m_rdy : out std_logic;
    e2m     : in t_e2m;

    m2w_vld : out std_logic;
    m2w_rdy : in std_logic;
    m2w     : out t_m2w
  );
end entity s_memory;

architecture rtl of s_memory is

  signal m2w_int : t_m2w;

  signal lsu_valid : std_logic;
  signal lsu_stall : std_logic;
begin

  e2m_rdy <= (m2w_rdy or not(m2w_vld)) and not(lsu_stall);

  PROC_FSM : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        m2w_vld <= '0';
      else
        if e2m_rdy = '1' then
          m2w_vld <= e2m_vld;
          m2w     <= m2w_int;
        elsif m2w_rdy = '1' then
          m2w_vld <= '0';
        end if;
      end if;
    end if;
  end process;

  lsu_valid <= e2m_vld and e2m.mem_mask;

  U_LSU : entity work.lsu
    port map
    (
      clk   => clk,
      reset => reset,

      valid   => lsu_valid,
      stall   => lsu_stall,
      addr    => e2m.alu_z,
      size    => e2m.lsu_size,
      we      => e2m.mem_we,
      signext => e2m.lsu_signext,

      ldout => m2w_int.ldout,
      sdin  => e2m.rs2,

      dbus_adr  => dbus_adr,
      dbus_din  => dbus_din,
      dbus_dout => dbus_dout,
      dbus_we   => dbus_we,
      dbus_sel  => dbus_sel,
      dbus_stb  => dbus_stb,
      dbus_cyc  => dbus_cyc,
      dbus_ack  => dbus_ack
    );

  m2w_int.pc       <= e2m.pc;
  m2w_int.rd_sel   <= e2m.rd_sel;
  m2w_int.rd_src   <= e2m.rd_src;
  m2w_int.wb_mask  <= e2m.wb_mask;
  m2w_int.csr_src  <= e2m.csr_src;
  m2w_int.alu_z    <= e2m.alu_z;
  m2w_int.muldiv_z <= e2m.muldiv_z;

end architecture;