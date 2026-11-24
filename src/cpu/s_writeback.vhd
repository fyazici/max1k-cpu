library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity s_writeback is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    m2w_vld : in std_logic;
    m2w_rdy : out std_logic;
    m2w     : in t_m2w;

    w2d_vld : out std_logic;
    w2d_rdy : in std_logic;
    w2d     : out t_w2d
  );
end entity s_writeback;

architecture rtl of s_writeback is

  signal w2d_int : t_w2d;

  signal pc_plus_4 : std_logic_vector(31 downto 0);
  signal csr_dout  : std_logic_vector(31 downto 0);

  signal mcycle    : std_logic_vector(31 downto 0);
  signal mcycleh   : std_logic_vector(31 downto 0);
  signal minstret  : std_logic_vector(31 downto 0);
  signal minstreth : std_logic_vector(31 downto 0);

begin

  m2w_rdy <= w2d_rdy or not(w2d_vld);

  PROC_SEQ : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        w2d_vld <= '0';
      elsif m2w_rdy = '1' then
        w2d_vld <= m2w_vld;
        w2d     <= w2d_int;
      end if;
    end if;
  end process;

  pc_plus_4 <= std_logic_vector(unsigned(m2w.pc) + 4);

  U_RDMUX : entity work.mux8
    generic map(G_DW => 32)
    port map
    (
      sel => m2w.rd_src,
      d0  => m2w.alu_z, -- RDSRC_ALU
      d1  => pc_plus_4, -- RDSRC_PCp4
      d2  => m2w.ldout, -- RDSRC_MEM
      d3  => csr_dout, -- RDSRC_CSR
      d4  => m2w.muldiv_z, -- RDSRC_MULDIV
      d5 => (others => 'X'),
      d6 => (others => 'X'),
      d7 => (others => 'X'),
      q   => w2d_int.rd_din
    );

  U_MCYCLE_CTR : entity work.counter64
    port map
    (
      clk   => clk,
      reset => reset,
      ce    => '1',
      ql    => mcycle,
      qh    => mcycleh
    );

  U_MINSTRET_CTR : entity work.counter64
    port map
    (
      clk   => clk,
      reset => reset,
      ce    => m2w_vld and m2w_rdy,
      ql    => minstret,
      qh    => minstreth
    );

  U_CSR_MUX : entity work.mux4
    generic map(G_DW => 32)
    port map
    (
      sel => m2w.csr_src,
      d0  => mcycle,
      d1  => mcycleh,
      d2  => minstret,
      d3  => minstreth,
      q   => csr_dout
    );

  w2d_int.rd_we  <= m2w.wb_mask;
  w2d_int.rd_sel <= m2w.rd_sel;

end architecture;