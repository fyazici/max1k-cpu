library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity cpu_pipelined is
  generic (
    G_RESET_VEC : std_logic_vector(31 downto 0) := (others => '0')
  );
  port (
    clk   : in std_logic;
    reset : in std_logic;

    -- instruction memory intf
    ibus_adr : out std_logic_vector(31 downto 0);
    ibus_din : in std_logic_vector(31 downto 0);
    ibus_stb : out std_logic;
    ibus_cyc : out std_logic;
    ibus_ack : in std_logic;

    -- data memory intf
    dbus_adr  : out std_logic_vector(31 downto 0);
    dbus_din  : in std_logic_vector(31 downto 0);
    dbus_dout : out std_logic_vector(31 downto 0);
    dbus_we   : out std_logic;
    dbus_sel  : out std_logic_vector(3 downto 0);
    dbus_stb  : out std_logic;
    dbus_cyc  : out std_logic;
    dbus_ack  : in std_logic
  );
end entity cpu_pipelined;

architecture rtl of cpu_pipelined is

  signal f2d_vld, f2d_rdy : std_logic;
  signal d2e_vld, d2e_rdy : std_logic;
  signal e2m_vld, e2m_rdy : std_logic;
  signal m2w_vld, m2w_rdy : std_logic;
  signal w2d_vld, w2d_rdy : std_logic;
  signal e2f_vld, e2f_rdy : std_logic;

  signal f2d : t_f2d;
  signal d2e : t_d2e;
  signal e2m : t_e2m;
  signal m2w : t_m2w;
  signal w2d : t_w2d;
  signal e2f : t_e2f;

begin

  U_FETCH : entity work.s_fetch
    port map
    (
      clk   => clk,
      reset => reset,

      -- instruction memory intf
      ibus_adr => ibus_adr,
      ibus_din => ibus_din,
      ibus_stb => ibus_stb,
      ibus_cyc => ibus_cyc,
      ibus_ack => ibus_ack,

      e2f_vld => e2f_vld,
      e2f_rdy => e2f_rdy,
      e2f     => e2f,

      f2d_vld => f2d_vld,
      f2d_rdy => f2d_rdy,
      f2d     => f2d
    );

  U_DECODE : entity work.s_decode
    port map
    (
      clk   => clk,
      reset => reset,

      f2d_vld => f2d_vld,
      f2d_rdy => f2d_rdy,
      f2d     => f2d,

      w2d_vld => w2d_vld,
      w2d_rdy => w2d_rdy,
      w2d     => w2d,

      d2e_vld => d2e_vld,
      d2e_rdy => d2e_rdy,
      d2e     => d2e
    );

  U_EXECUTE : entity work.s_execute
    port map
    (
      clk   => clk,
      reset => reset,

      d2e_vld => d2e_vld,
      d2e_rdy => d2e_rdy,
      d2e     => d2e,

      e2f_vld => e2f_vld,
      e2f_rdy => e2f_rdy,
      e2f     => e2f,

      e2m_vld => e2m_vld,
      e2m_rdy => e2m_rdy,
      e2m     => e2m
    );

  U_MEMORY : entity work.s_memory
    port map
    (
      clk   => clk,
      reset => reset,

      dbus_adr  => dbus_adr,
      dbus_din  => dbus_din,
      dbus_dout => dbus_dout,
      dbus_we   => dbus_we,
      dbus_sel  => dbus_sel,
      dbus_stb  => dbus_stb,
      dbus_cyc  => dbus_cyc,
      dbus_ack  => dbus_ack,

      e2m_vld => e2m_vld,
      e2m_rdy => e2m_rdy,
      e2m     => e2m,

      m2w_vld => m2w_vld,
      m2w_rdy => m2w_rdy,
      m2w     => m2w
    );

  U_WRITEBACK : entity work.s_writeback
    port map
    (
      clk   => clk,
      reset => reset,

      m2w_vld => m2w_vld,
      m2w_rdy => m2w_rdy,
      m2w     => m2w,

      w2d_vld => w2d_vld,
      w2d_rdy => w2d_rdy,
      w2d     => w2d
    );

end architecture;

--

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity cpu_multicycle is
  generic (
    G_RESET_VEC : std_logic_vector(31 downto 0) := (others => '0')
  );
  port (
    clk   : in std_logic;
    reset : in std_logic;

    -- instruction memory intf
    ibus_adr : out std_logic_vector(31 downto 0);
    ibus_din : in std_logic_vector(31 downto 0);
    ibus_stb : out std_logic;
    ibus_cyc : out std_logic;
    ibus_ack : in std_logic;

    -- data memory intf
    dbus_adr  : out std_logic_vector(31 downto 0);
    dbus_din  : in std_logic_vector(31 downto 0);
    dbus_dout : out std_logic_vector(31 downto 0);
    dbus_we   : out std_logic;
    dbus_sel  : out std_logic_vector(3 downto 0);
    dbus_stb  : out std_logic;
    dbus_cyc  : out std_logic;
    dbus_ack  : in std_logic
  );
end entity cpu_multicycle;

architecture rtl of cpu_multicycle is

  signal pc        : std_logic_vector(31 downto 0) := (others => 'X');
  signal pc_plus_4 : std_logic_vector(31 downto 0);
  signal pc_din    : std_logic_vector(31 downto 0);
  signal pc_src    : std_logic_vector(0 downto 0);

  signal instr : std_logic_vector(31 downto 0);

  signal rd_sel     : std_logic_vector(4 downto 0);
  signal rd_din     : std_logic_vector(31 downto 0);
  signal rd_we      : std_logic;
  signal rs1_sel    : std_logic_vector(4 downto 0);
  signal rs1_dout_r : std_logic_vector(31 downto 0);
  signal rs2_sel    : std_logic_vector(4 downto 0);
  signal rs2_dout_r : std_logic_vector(31 downto 0);

  signal alu_op    : std_logic_vector(3 downto 0);
  signal alu_xsrc  : std_logic_vector(0 downto 0);
  signal alu_x     : std_logic_vector(31 downto 0);
  signal alu_ysrc  : std_logic_vector(0 downto 0);
  signal alu_y     : std_logic_vector(31 downto 0);
  signal alu_shsrc : std_logic_vector(0 downto 0);
  signal alu_shamt : std_logic_vector(4 downto 0);
  signal alu_z     : std_logic_vector(31 downto 0);
  signal alu_z_r   : std_logic_vector(31 downto 0);

  signal rd_src : std_logic_vector(2 downto 0);

  signal lsu_ldout   : std_logic_vector(31 downto 0);
  signal lsu_size    : std_logic_vector(1 downto 0);
  signal lsu_we      : std_logic;
  signal lsu_signext : std_logic;
  signal ldout_latch : std_logic_vector(31 downto 0);

  signal imm_sel    : std_logic_vector(2 downto 0);
  signal imm_dout   : std_logic_vector(31 downto 0);
  signal imm_dout_r : std_logic_vector(31 downto 0);

  signal mem_mask, wb_mask : std_logic;

  signal b_ovr    : std_logic;
  signal b_cond   : std_logic;
  signal b_cond_r : std_logic;

  type t_state is (
    S_fetch,
    S_decode,
    S_execute,
    S_memory,
    S_writeback
  );
  signal state : t_state := S_fetch;

  signal is_execute : std_logic;
  signal is_memory  : std_logic;

  signal stall     : std_logic;
  signal i_stall   : std_logic;
  signal lsu_stall : std_logic;

  signal muldiv_active : std_logic;
  signal muldiv_op     : std_logic_vector(2 downto 0);
  signal muldiv_stall  : std_logic;
  signal muldiv_dout   : std_logic_vector(31 downto 0);

  -- CSRs
  signal mcycle    : std_logic_vector(31 downto 0) := (others => '0');
  signal mcycleh   : std_logic_vector(31 downto 0) := (others => '0');
  signal minstret  : std_logic_vector(31 downto 0) := (others => '0');
  signal minstreth : std_logic_vector(31 downto 0) := (others => '0');

  signal minstret_ce : std_logic;

  signal csr_src  : std_logic_vector(1 downto 0);
  signal csr_dout : std_logic_vector(31 downto 0);

begin

  pc_plus_4 <= std_logic_vector(unsigned(pc) + 4);

  U_PCMUX : entity work.mux2
    generic map(G_DW => 32)
    port map
    (
      sel => pc_src and ((b_ovr or b_cond_r) & ""),
      d0  => pc_plus_4, --PCSRC_PCp4
      d1  => alu_z_r, -- PCSRC_ALU
      q   => pc_din
    );

  U_DECODE : entity work.decode
    port map
    (
      instr         => instr,
      pc_src        => pc_src(0),
      b_ovr         => b_ovr,
      rd_used       => open,
      rd_sel        => rd_sel,
      rs1_used      => open,
      rs1_sel       => rs1_sel,
      rs2_used      => open,
      rs2_sel       => rs2_sel,
      imm_sel       => imm_sel,
      alu_op        => alu_op,
      alu_xsrc      => alu_xsrc,
      alu_ysrc      => alu_ysrc,
      alu_shsrc     => alu_shsrc,
      rd_src        => rd_src,
      lsu_size      => lsu_size,
      lsu_signext   => lsu_signext,
      mem_mask      => mem_mask,
      mem_we        => lsu_we,
      wb_mask       => wb_mask,
      alu_active    => open,
      muldiv_active => muldiv_active,
      muldiv_op     => muldiv_op,
      csr_src       => csr_src
    );

  U_IMMEXT : entity work.immext
    port map
    (
      instr => instr,
      sel   => imm_sel,
      imm   => imm_dout
    );

  U_IMM_DOUT_REG : entity work.regce
    generic map(G_DW => 32)
    port map
    (
      clk  => clk,
      ce   => '1',
      sclr => '0',
      d    => imm_dout,
      q    => imm_dout_r
    );

  U_RDMUX : entity work.mux8
    generic map(G_DW => 32)
    port map
    (
      sel => rd_src,
      d0  => alu_z_r, -- RDSRC_ALU
      d1  => pc_plus_4, -- RDSRC_PCp4
      d2  => ldout_latch, -- RDSRC_MEM
      d3  => csr_dout, -- RDSRC_CSR
      d4  => muldiv_dout, -- RDSRC_MULDIV
      d5 => (others => 'X'),
      d6 => (others => 'X'),
      d7 => (others => 'X'),
      q   => rd_din
    );

  rd_we <= '1' when (state = S_writeback) else
    '0';
  U_REGFILE : entity work.regfile
    generic map(
      G_USE_BRAM => TRUE
    )
    port map
    (
      clk   => clk,
      reset => reset,

      rd_sel => rd_sel,
      rd_din => rd_din,
      rd_we  => rd_we and wb_mask,

      read_en  => '1',
      rs1_sel  => rs1_sel,
      rs1_dout => rs1_dout_r,
      rs2_sel  => rs2_sel,
      rs2_dout => rs2_dout_r
    );

  U_BCOND : entity work.bcond
    port map
    (
      rs1  => rs1_dout_r,
      rs2  => rs2_dout_r,
      sel  => instr(14 downto 12),
      cond => b_cond
    );

  U_BCOND_REG : entity work.regce
    generic map(G_DW => 1)
    port map
    (
      clk  => clk,
      ce   => '1',
      sclr => '0',
      d(0) => b_cond,
      q(0) => b_cond_r
    );

  U_ALU_XMUX : entity work.mux2
    generic map(G_DW => 32)
    port map
    (
      sel => alu_xsrc,
      d0  => rs1_dout_r, -- XSRC_RS1
      d1  => pc, -- XSRC_PC
      q   => alu_x
    );

  U_ALU_YMUX : entity work.mux2
    generic map(G_DW => 32)
    port map
    (
      sel => alu_ysrc,
      d0  => rs2_dout_r, -- YSRC_R
      d1  => imm_dout_r, -- YSRC_I
      q   => alu_y
    );

  U_ALU_SHMUX : entity work.mux2
    generic map(G_DW => 5)
    port map
    (
      sel => alu_shsrc,
      d0  => instr(24 downto 20), -- SHSRC_I
      d1  => rs2_dout_r(4 downto 0), -- SHSRC_R
      q   => alu_shamt
    );

  U_ALU : entity work.alu
    port map
    (
      op    => alu_op,
      shamt => alu_shamt,
      x     => alu_x,
      y     => alu_y,
      z     => alu_z
    );

  U_ALU_Z_REG : entity work.regce
    generic map(G_DW => 32)
    port map
    (
      clk  => clk,
      ce   => '1',
      sclr => '0',
      d    => alu_z,
      q    => alu_z_r
    );

  U_MULDIV : entity work.muldiv
    port map
    (
      clk   => clk,
      reset => reset,
      valid => is_execute and muldiv_active,
      stall => muldiv_stall,

      op => muldiv_op,
      x  => rs1_dout_r,
      y  => rs2_dout_r,
      z  => muldiv_dout
    );

  U_LSU : entity work.lsu
    port map
    (
      clk   => clk,
      reset => reset,

      valid   => mem_mask and is_memory,
      stall   => lsu_stall,
      addr    => alu_z_r,
      size    => lsu_size,
      we      => lsu_we,
      signext => lsu_signext,

      ldout => lsu_ldout,
      sdin  => rs2_dout_r,

      dbus_adr  => dbus_adr,
      dbus_din  => dbus_din,
      dbus_dout => dbus_dout,
      dbus_we   => dbus_we,
      dbus_sel  => dbus_sel,
      dbus_stb  => dbus_stb,
      dbus_cyc  => dbus_cyc,
      dbus_ack  => dbus_ack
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
      ce    => minstret_ce,
      ql    => minstret,
      qh    => minstreth
    );

  minstret_ce <= '1' when (state = S_writeback) else
    '0';

  U_CSR_MUX : entity work.mux4
    generic map(G_DW => 32)
    port map
    (
      sel => csr_src,
      d0  => mcycle,
      d1  => mcycleh,
      d2  => minstret,
      d3  => minstreth,
      q   => csr_dout
    );

  ibus_cyc <= not(reset) when (state = S_fetch) else
    '0';
  ibus_stb <= ibus_cyc;
  ibus_adr <= pc;

  -- DOCs:
  -- https://docs.riscv.org/reference/isa/unpriv/rv32.html
  -- https://vivonomicon.com/2020/06/13/lets-write-a-minimal-risc-v-cpu-in-nmigen/
  -- https://msyksphinz-self.github.io/riscv-isadoc/html/rvi.html#jal
  PROC_CU : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        pc    <= G_RESET_VEC;
        state <= S_fetch;
      else
        if not(stall) then
          case (state) is
            when S_fetch =>
              instr <= ibus_din;
              state <= S_decode;

            when S_decode =>
              state <= S_execute;

            when S_execute =>
              state <= S_memory;

            when S_memory =>
              ldout_latch <= lsu_ldout;
              state       <= S_writeback;

            when S_writeback =>
              pc    <= pc_din;
              state <= S_fetch;
          end case;
        end if;
      end if;
    end if;
  end process;

  is_execute <= '1' when (state = S_execute) else
    '0';

  is_memory <= '1' when (state = S_memory) else
    '0';

  stall   <= i_stall or muldiv_stall or lsu_stall;
  i_stall <= ibus_cyc and not(ibus_ack);

end architecture;

-- 

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity cpu is
  generic (
    G_RESET_VEC : std_logic_vector(31 downto 0) := (others => '0');
    G_PIPELINED : boolean                       := FALSE
  );
  port (
    clk   : in std_logic;
    reset : in std_logic;

    -- instruction memory intf
    ibus_adr : out std_logic_vector(31 downto 0);
    ibus_din : in std_logic_vector(31 downto 0);
    ibus_stb : out std_logic;
    ibus_cyc : out std_logic;
    ibus_ack : in std_logic;

    -- data memory intf
    dbus_adr  : out std_logic_vector(31 downto 0);
    dbus_din  : in std_logic_vector(31 downto 0);
    dbus_dout : out std_logic_vector(31 downto 0);
    dbus_we   : out std_logic;
    dbus_sel  : out std_logic_vector(3 downto 0);
    dbus_stb  : out std_logic;
    dbus_cyc  : out std_logic;
    dbus_ack  : in std_logic
  );
end cpu;

architecture rtl of cpu is

begin

  GEN_MULTICYCLE : if G_PIPELINED = FALSE generate
    U0 : entity work.cpu_multicycle
      generic map(G_RESET_VEC => G_RESET_VEC)
      port map
      (
        clk       => clk,
        reset     => reset,
        ibus_adr  => ibus_adr,
        ibus_din  => ibus_din,
        ibus_stb  => ibus_stb,
        ibus_cyc  => ibus_cyc,
        ibus_ack  => ibus_ack,
        dbus_adr  => dbus_adr,
        dbus_din  => dbus_din,
        dbus_dout => dbus_dout,
        dbus_we   => dbus_we,
        dbus_sel  => dbus_sel,
        dbus_stb  => dbus_stb,
        dbus_cyc  => dbus_cyc,
        dbus_ack  => dbus_ack
      );
  end generate;

  GEN_PIPELINED : if G_PIPELINED = TRUE generate
    U0 : entity work.cpu_pipelined
      generic map(G_RESET_VEC => G_RESET_VEC)
      port map
      (
        clk       => clk,
        reset     => reset,
        ibus_adr  => ibus_adr,
        ibus_din  => ibus_din,
        ibus_stb  => ibus_stb,
        ibus_cyc  => ibus_cyc,
        ibus_ack  => ibus_ack,
        dbus_adr  => dbus_adr,
        dbus_din  => dbus_din,
        dbus_dout => dbus_dout,
        dbus_we   => dbus_we,
        dbus_sel  => dbus_sel,
        dbus_stb  => dbus_stb,
        dbus_cyc  => dbus_cyc,
        dbus_ack  => dbus_ack
      );
  end generate;

end architecture;