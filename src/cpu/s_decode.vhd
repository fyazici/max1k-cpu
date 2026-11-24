library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity s_decode is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    f2d_vld : in std_logic;
    f2d_rdy : out std_logic;
    f2d     : in t_f2d;

    w2d_vld : in std_logic;
    w2d_rdy : out std_logic;
    w2d     : in t_w2d;

    d2e_vld : out std_logic;
    d2e_rdy : in std_logic;
    d2e     : out t_d2e
  );
end entity s_decode;

architecture rtl of s_decode is

  type t_d2r is record
    pc            : std_logic_vector(31 downto 0);
    pc_src        : std_logic;
    b_ovr         : std_logic;
    b_sel         : std_logic_vector(2 downto 0);
    rd_sel        : std_logic_vector(4 downto 0);
    rs1_sel       : std_logic_vector(4 downto 0);
    rs2_sel       : std_logic_vector(4 downto 0);
    imm           : std_logic_vector(31 downto 0);
    alu_op        : std_logic_vector(3 downto 0);
    alu_xsrc      : std_logic_vector(0 downto 0);
    alu_ysrc      : std_logic_vector(0 downto 0);
    alu_shsrc     : std_logic_vector(0 downto 0);
    alu_shamt_i   : std_logic_vector(4 downto 0);
    rd_src        : std_logic_vector(2 downto 0);
    lsu_size      : std_logic_vector(1 downto 0);
    lsu_signext   : std_logic;
    mem_mask      : std_logic;
    mem_we        : std_logic;
    wb_mask       : std_logic;
    alu_active    : std_logic;
    muldiv_active : std_logic;
    muldiv_op     : std_logic_vector(2 downto 0);
    csr_src       : std_logic_vector(1 downto 0);
  end record;

  constant C_D2R_INIT : t_d2r := (
  pc => (others => '0'),
  pc_src        => '0',
  b_ovr         => '0',
  b_sel => (others => '0'),
  rd_sel => (others => '0'),
  rs1_sel => (others => '0'),
  rs2_sel => (others => '0'),
  imm => (others => '0'),
  alu_op => (others => '0'),
  alu_xsrc => (others => '0'),
  alu_ysrc => (others => '0'),
  alu_shsrc => (others => '0'),
  alu_shamt_i => (others => '0'),
  rd_src => (others => '0'),
  lsu_size => (others => '0'),
  lsu_signext   => '0',
  mem_mask      => '0',
  mem_we        => '0',
  wb_mask       => '0',
  alu_active    => '0',
  muldiv_active => '0',
  muldiv_op => (others => '0'),
  csr_src => (others => '0')
  );

  signal d2r_vld, d2r_rdy : std_logic;
  signal d2r_int, d2r     : t_d2r;

  signal rs1_used : std_logic;
  signal rs2_used : std_logic;
  signal rd_used  : std_logic;

  signal imm_sel   : std_logic_vector(2 downto 0);
  signal alu_shsrc : std_logic_vector(0 downto 0);

  signal rd_map                            : std_logic_vector(31 downto 0);
  signal rs1_hazard, rs2_hazard, rd_hazard : std_logic;
  signal hazard                            : std_logic;

  --

  signal alu_shsrc_r   : std_logic_vector(0 downto 0);
  signal alu_shamt_i_r : std_logic_vector(4 downto 0);
  signal alu_shmux_q   : std_logic_vector(4 downto 0);
  signal rs1_dout      : std_logic_vector(31 downto 0);
  signal rs2_dout      : std_logic_vector(31 downto 0);

begin

  f2d_rdy <= (d2r_rdy or not(d2r_vld)) and not(hazard);

  PROC_FSM : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        d2r_vld <= '0';
        rd_map  <= (others => '0');
      else
        if f2d_rdy = '1' then
          d2r_vld <= f2d_vld;
          d2r     <= d2r_int;
        elsif d2r_rdy = '1' then
          d2r_vld <= '0';
        end if;

        if w2d_vld = '1' and w2d.rd_we = '1' then
          rd_map(to_integer(unsigned(w2d.rd_sel))) <= '0';
        end if;

        if f2d_vld = '1' and f2d_rdy = '1' and rd_used = '1' then
          rd_map(to_integer(unsigned(d2r_int.rd_sel))) <= '1';
        end if;

        rd_map(0) <= '0';
      end if;
    end if;
  end process;

  rs1_hazard <= rs1_used and rd_map(to_integer(unsigned(d2r_int.rs1_sel)));
  rs2_hazard <= rs2_used and rd_map(to_integer(unsigned(d2r_int.rs2_sel)));
  rd_hazard  <= rd_used and rd_map(to_integer(unsigned(d2r_int.rd_sel)));
  hazard     <= f2d_vld and (rs1_hazard or rs2_hazard or rd_hazard);

  U_DECODE : entity work.decode
    port map
    (
      instr         => f2d.instr,
      pc_src        => d2r_int.pc_src,
      b_ovr         => d2r_int.b_ovr,
      rd_used       => rd_used,
      rd_sel        => d2r_int.rd_sel,
      rs1_used      => rs1_used,
      rs1_sel       => d2r_int.rs1_sel,
      rs2_used      => rs2_used,
      rs2_sel       => d2r_int.rs2_sel,
      imm_sel       => imm_sel,
      alu_op        => d2r_int.alu_op,
      alu_xsrc      => d2r_int.alu_xsrc,
      alu_ysrc      => d2r_int.alu_ysrc,
      alu_shsrc     => d2r_int.alu_shsrc,
      rd_src        => d2r_int.rd_src,
      lsu_size      => d2r_int.lsu_size,
      lsu_signext   => d2r_int.lsu_signext,
      mem_mask      => d2r_int.mem_mask,
      mem_we        => d2r_int.mem_we,
      wb_mask       => d2r_int.wb_mask,
      alu_active    => d2r_int.alu_active,
      muldiv_active => d2r_int.muldiv_active,
      muldiv_op     => d2r_int.muldiv_op,
      csr_src       => d2r_int.csr_src
    );

  U_IMMEXT : entity work.immext
    port map
    (
      instr => f2d.instr,
      sel   => imm_sel,
      imm   => d2r_int.imm
    );

  d2r_int.b_sel       <= f2d.instr(14 downto 12);
  d2r_int.pc          <= f2d.pc;
  d2r_int.alu_shamt_i <= f2d.instr(24 downto 20);

  -----------------------------------------------------------------------------

  d2r_rdy <= d2e_rdy or not(d2e_vld);

  PROC_R2E : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        d2e_vld       <= '0';
        alu_shsrc_r   <= (others => '0');
        alu_shamt_i_r <= (others => '0');
      elsif d2r_rdy = '1' then
        d2e_vld           <= d2r_vld;
        d2e.pc            <= d2r.pc;
        d2e.pc_src        <= d2r.pc_src;
        d2e.b_ovr         <= d2r.b_ovr;
        d2e.b_sel         <= d2r.b_sel;
        d2e.rd_sel        <= d2r.rd_sel;
        d2e.imm           <= d2r.imm;
        d2e.alu_op        <= d2r.alu_op;
        d2e.alu_xsrc      <= d2r.alu_xsrc;
        d2e.alu_ysrc      <= d2r.alu_ysrc;
        d2e.rd_src        <= d2r.rd_src;
        d2e.lsu_size      <= d2r.lsu_size;
        d2e.lsu_signext   <= d2r.lsu_signext;
        d2e.mem_mask      <= d2r.mem_mask;
        d2e.mem_we        <= d2r.mem_we;
        d2e.wb_mask       <= d2r.wb_mask;
        d2e.alu_active    <= d2r.alu_active;
        d2e.muldiv_active <= d2r.muldiv_active;
        d2e.muldiv_op     <= d2r.muldiv_op;
        d2e.csr_src       <= d2r.csr_src;
        alu_shsrc_r       <= d2r.alu_shsrc;
        alu_shamt_i_r     <= d2r.alu_shamt_i;
      end if;
    end if;
  end process;

  U_REGFILE : entity work.regfile
    generic map(
      G_USE_BRAM => TRUE
    )
    port map
    (
      clk   => clk,
      reset => reset,

      rd_sel => w2d.rd_sel,
      rd_din => w2d.rd_din,
      rd_we  => w2d_vld and w2d.rd_we,

      read_en  => d2r_rdy,
      rs1_sel  => d2r.rs1_sel(4 downto 0),
      rs1_dout => rs1_dout,
      rs2_sel  => d2r.rs2_sel(4 downto 0),
      rs2_dout => rs2_dout
    );

  d2e.rs1 <= rs1_dout;
  d2e.rs2 <= rs2_dout;

  U_ALU_SHMUX : entity work.mux2
    generic map(G_DW => 5)
    port map
    (
      sel => alu_shsrc_r,
      d0  => alu_shamt_i_r, -- SHSRC_I
      d1  => rs2_dout(4 downto 0), -- SHSRC_R
      q   => alu_shmux_q
    );

  d2e.alu_shamt <= alu_shmux_q;

  w2d_rdy <= '1';

end architecture;