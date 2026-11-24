library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity s_execute is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    d2e_vld : in std_logic;
    d2e_rdy : out std_logic;
    d2e     : in t_d2e;

    e2f_vld : out std_logic;
    e2f_rdy : in std_logic;
    e2f     : out t_e2f;

    e2m_vld : out std_logic;
    e2m_rdy : in std_logic;
    e2m     : out t_e2m
  );
end entity s_execute;

architecture rtl of s_execute is

  signal e2m_int : t_e2m;
  signal e2f_int : t_e2f;

  signal alu_x : std_logic_vector(31 downto 0);
  signal alu_y : std_logic_vector(31 downto 0);
  signal bcond : std_logic;

  signal muldiv_valid : std_logic;
  signal muldiv_stall : std_logic;

begin

  d2e_rdy <= (e2m_rdy or not(e2m_vld)) and (e2f_rdy or not(e2f_vld)) and not(muldiv_stall);

  PROC_FSM : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        e2m_vld <= '0';
        e2f_vld <= '0';
      else
        if d2e_rdy = '1' then
          e2m_vld <= d2e_vld;
          e2m     <= e2m_int;
          e2f_vld <= d2e_vld and d2e.pc_src;
          e2f     <= e2f_int;
        else
          if e2m_rdy = '1' then
            e2m_vld <= '0';
          end if;
          if e2f_rdy = '1' then
            e2f_vld <= '0';
          end if;
        end if;
      end if;
    end if;
  end process;

  muldiv_valid <= d2e_vld and d2e.muldiv_active;

  e2f_int.pc_we <= d2e.b_ovr or bcond;
  e2f_int.pc_ta <= std_logic_vector(unsigned(alu_x) + unsigned(alu_y)); --e2m_int.alu_z;

  U_BCOND : entity work.bcond
    port map
    (
      rs1  => d2e.rs1,
      rs2  => d2e.rs2,
      sel  => d2e.b_sel,
      cond => bcond
    );

  U_ALU_XMUX : entity work.mux2
    generic map(G_DW => 32)
    port map
    (
      sel => d2e.alu_xsrc,
      d0  => d2e.rs1, -- XSRC_RS1
      d1  => d2e.pc, -- XSRC_PC
      q   => alu_x
    );

  U_ALU_YMUX : entity work.mux2
    generic map(G_DW => 32)
    port map
    (
      sel => d2e.alu_ysrc,
      d0  => d2e.rs2, -- YSRC_R
      d1  => d2e.imm, -- YSRC_I
      q   => alu_y
    );

  U_ALU : entity work.alu
    port map
    (
      op    => d2e.alu_op,
      shamt => d2e.alu_shamt,
      x     => alu_x,
      y     => alu_y,
      z     => e2m_int.alu_z
    );

  U_MULDIV : entity work.muldiv
    port map
    (
      clk   => clk,
      reset => reset,
      valid => muldiv_valid,
      stall => muldiv_stall,

      op => d2e.muldiv_op,
      x  => d2e.rs1,
      y  => d2e.rs2,
      z  => e2m_int.muldiv_z
    );

  e2m_int.pc          <= d2e.pc;
  e2m_int.rd_sel      <= d2e.rd_sel;
  e2m_int.rs2         <= d2e.rs2;
  e2m_int.rd_src      <= d2e.rd_src;
  e2m_int.lsu_size    <= d2e.lsu_size;
  e2m_int.lsu_signext <= d2e.lsu_signext;
  e2m_int.mem_mask    <= d2e.mem_mask;
  e2m_int.mem_we      <= d2e.mem_we;
  e2m_int.wb_mask     <= d2e.wb_mask;
  e2m_int.csr_src     <= d2e.csr_src;

end architecture;