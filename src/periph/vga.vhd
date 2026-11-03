library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity vga_dma is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    cmd_valid : in std_logic;
    cmd_ready : out std_logic;
    cmd_addr  : in std_logic_vector(31 downto 0);
    cmd_wtt   : in std_logic_vector(15 downto 0);

    bram_we   : out std_logic;
    bram_addr : out std_logic_vector(15 downto 0);
    bram_din  : out std_logic_vector(31 downto 0);

    m_cyc : out std_logic;
    m_stb : out std_logic;
    m_adr : out std_logic_vector(31 downto 0);
    m_din : in std_logic_vector(31 downto 0);
    m_ack : in std_logic
  );
end entity vga_dma;

architecture rtl of vga_dma is

  type t_state is (S_idle, S_loop);
  signal state : t_state := S_idle;

  signal ctr : unsigned(15 downto 0);

begin

  PROC_SEQ : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        m_cyc   <= '0';
        m_stb   <= '0';
        bram_we <= '0';
        state   <= S_idle;
      else
        bram_we  <= '0';
        bram_din <= m_din;

        case (state) is
          when S_idle =>
            if cmd_valid = '1' and cmd_ready = '1' then
              m_cyc     <= '1';
              m_stb     <= '1';
              m_adr     <= cmd_addr and x"FFFFFFFC";
              bram_addr <= (others => '1');
              ctr       <= unsigned(cmd_wtt) - 1;
              state     <= S_loop;
            end if;
          when S_loop =>
            if m_ack = '1' then
              bram_we   <= '1';
              bram_addr <= std_logic_vector(unsigned(bram_addr) + 1);
              m_adr     <= std_logic_vector(unsigned(m_adr) + 4);
              if ctr > 0 then
                ctr <= ctr - 1;
              else
                m_cyc <= '0';
                m_stb <= '0';
                state <= S_idle;
              end if;
            end if;
        end case;
      end if;
    end if;
  end process;

  cmd_ready <= '1' when (state = S_idle) else
    '0';

end architecture;

-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity vga_drv_640x480 is
  generic (
    G_CLKDIV : natural := 4 -- 100MHz / 25MHz
  );
  port (
    clk   : in std_logic;
    reset : in std_logic;

    xpos : out std_logic_vector(9 downto 0);
    ypos : out std_logic_vector(9 downto 0);

    hsync : out std_logic;
    vsync : out std_logic;
    blank : out std_logic
  );
end entity vga_drv_640x480;

architecture rtl of vga_drv_640x480 is

  signal divctr : natural range 0 to G_CLKDIV - 1;

  signal h_count : unsigned(9 downto 0) := (others => '0');
  signal v_count : unsigned(9 downto 0) := (others => '0');

  constant H_FRONT : natural := 16;
  constant H_SYNC  : natural := 96;
  constant H_BACK  : natural := 48;
  constant H_ACT   : natural := 640;
  constant H_BLANK : natural := H_FRONT + H_SYNC + H_BACK;
  constant H_TOTAL : natural := H_FRONT + H_SYNC + H_BACK + H_ACT;

  constant V_FRONT : natural := 11;
  constant V_SYNC  : natural := 2;
  constant V_BACK  : natural := 31;
  constant V_ACT   : natural := 480;
  constant V_BLANK : natural := V_FRONT + V_SYNC + V_BACK;
  constant V_TOTAL : natural := V_FRONT + V_SYNC + V_BACK + V_ACT;

begin

  blank <= '1' when ((h_count < H_BLANK) or (v_count < V_BLANK)) else
    '0';

  xpos <= std_logic_vector(h_count - H_BLANK) when (h_count >= H_BLANK) else
    (others => '0');
  ypos <= std_logic_vector(v_count - V_BLANK) when (v_count >= V_BLANK) else
    (others => '0');

  PROC_COMB : process (all)
  begin
  end process;

  PROC_SEQ : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        h_count <= (others => '0');
        v_count <= (others => '0');
        hsync   <= '1';
        vsync   <= '1';
        divctr  <= G_CLKDIV - 1;
      else
        if divctr > 0 then
          divctr <= divctr - 1;
        else
          divctr <= G_CLKDIV - 1;

          if (h_count < (H_TOTAL - 1)) then
            h_count <= h_count + 1;
          else
            h_count <= (others => '0');
          end if;

          if (h_count = H_FRONT - 1) then
            hsync <= '0';
          end if;

          if (h_count = H_FRONT + H_SYNC - 1) then
            hsync <= '1';

            if (v_count < (V_TOTAL - 1)) then
              v_count <= v_count + 1;
            else
              v_count <= (others => '0');
            end if;

            if (v_count = V_FRONT - 1) then
              vsync <= '0';
            end if;

            if (v_count = V_FRONT + V_SYNC - 1) then
              vsync <= '1';
            end if;
          end if;
        end if;
      end if;
    end if;
  end process;

end architecture;

-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

library altera_mf;
use altera_mf.altera_mf_components.all;

entity vga_320x200 is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    s_csr_cyc  : in std_logic;
    s_csr_stb  : in std_logic;
    s_csr_adr  : in std_logic_vector(31 downto 0);
    s_csr_we   : in std_logic;
    s_csr_sel  : in std_logic_vector(3 downto 0);
    s_csr_din  : in std_logic_vector(31 downto 0);
    s_csr_dout : out std_logic_vector(31 downto 0);
    s_csr_ack  : out std_logic;

    m_dma_cyc : out std_logic;
    m_dma_stb : out std_logic;
    m_dma_adr : out std_logic_vector(31 downto 0);
    m_dma_din : in std_logic_vector(31 downto 0);
    m_dma_ack : in std_logic;

    hsync : out std_logic;
    vsync : out std_logic;
    rout  : out std_logic_vector(7 downto 0);
    gout  : out std_logic_vector(7 downto 0);
    bout  : out std_logic_vector(7 downto 0)
  );
end entity vga_320x200;

architecture rtl of vga_320x200 is

  signal dma_mask : std_logic                     := '0';
  signal fb_addr  : std_logic_vector(31 downto 0) := (others => '0');

  signal pal_addra : std_logic_vector(7 downto 0);
  signal pal_addrb : std_logic_vector(7 downto 0);
  signal pal_dina  : std_logic_vector(23 downto 0);
  signal pal_wea   : std_logic := '0';
  signal pal_doutb : std_logic_vector(23 downto 0);

  signal dma_cmd_valid : std_logic := '0';
  signal dma_cmd_ready : std_logic;
  signal dma_cmd_addr  : std_logic_vector(31 downto 0);
  signal dma_cmd_wtt   : std_logic_vector(15 downto 0);

  signal dma_bram_addr : std_logic_vector(15 downto 0);
  signal dma_bram_din  : std_logic_vector(31 downto 0);
  signal dma_bram_we   : std_logic;

  signal lb_sel, lb_sel_prev : std_logic := '0';
  signal lb0_dout            : std_logic_vector(7 downto 0);
  signal lb1_dout            : std_logic_vector(7 downto 0);
  signal lb_dout             : std_logic_vector(7 downto 0);

  signal xpos : std_logic_vector(9 downto 0);
  signal ypos : std_logic_vector(9 downto 0);

  signal hsync_int, hsync_r1, hsync_r2, hsync_r3 : std_logic;
  signal vsync_int, vsync_r1, vsync_r2, vsync_r3 : std_logic;
  signal blank_int, blank_r1, blank_r2, blank_r3 : std_logic;

begin

  ---------
  -- CSR --
  ---------
  PROC_CSR : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        pal_wea   <= '0';
        dma_mask  <= '0';
        s_csr_ack <= '0';
      else
        pal_wea   <= '0';
        s_csr_ack <= '0';

        if s_csr_cyc = '1' and s_csr_stb = '1' and s_csr_ack = '0' then
          s_csr_ack <= '1';
          if s_csr_we = '1' then
            if s_csr_adr(10) = '1' then
              pal_addra <= s_csr_adr(9 downto 2);
              pal_dina  <= s_csr_din(23 downto 0);
              pal_wea   <= '1';
            else
              case (s_csr_adr(9 downto 2)) is
                when x"00" =>
                  dma_mask <= s_csr_din(0);
                when x"01" =>
                  fb_addr <= s_csr_din;
                when others =>
                  null;
              end case;
            end if;
          else
            s_csr_dout <= (others => '0');
            if s_csr_adr(10) = '1' then
              -- no readback from palette to save resources
              null;
            else
              case (s_csr_adr(9 downto 2)) is
                when x"00" =>
                  s_csr_dout(0) <= dma_mask;
                when x"01" =>
                  s_csr_dout <= fb_addr;
                when others =>
                  null;
              end case;
            end if;
          end if;
        end if;
      end if;
    end if;
  end process;

  -------------------
  -- Color Palette --
  -------------------
  U_BRAM_PAL : altsyncram
  generic map(
    address_aclr_b                     => "NONE",
    address_reg_b                      => "CLOCK0",
    clock_enable_input_a               => "BYPASS",
    clock_enable_input_b               => "BYPASS",
    clock_enable_output_b              => "BYPASS",
    intended_device_family             => "MAX 10",
    lpm_type                           => "altsyncram",
    numwords_a                         => 256,
    numwords_b                         => 256,
    operation_mode                     => "DUAL_PORT",
    outdata_aclr_b                     => "NONE",
    outdata_reg_b                      => "CLOCK0",
    power_up_uninitialized             => "FALSE",
    read_during_write_mode_mixed_ports => "DONT_CARE",
    widthad_a                          => 8,
    widthad_b                          => 8,
    width_a                            => 24,
    width_b                            => 24,
    width_byteena_a                    => 1
  )
  port map
  (
    address_a => pal_addra,
    address_b => pal_addrb,
    clock0    => clk,
    data_a    => pal_dina,
    wren_a    => pal_wea,
    q_b       => pal_doutb
  );

  ------------------------
  -- Line Buffers --
  ------------------------
  U_BRAM_LB0 : altsyncram
  generic map(
    address_aclr_b                     => "NONE",
    address_reg_b                      => "CLOCK0",
    clock_enable_input_a               => "BYPASS",
    clock_enable_input_b               => "BYPASS",
    clock_enable_output_b              => "BYPASS",
    intended_device_family             => "MAX 10",
    lpm_type                           => "altsyncram",
    numwords_a                         => 80,
    numwords_b                         => 320,
    operation_mode                     => "DUAL_PORT",
    outdata_aclr_b                     => "NONE",
    outdata_reg_b                      => "CLOCK0",
    power_up_uninitialized             => "FALSE",
    read_during_write_mode_mixed_ports => "DONT_CARE",
    widthad_a                          => 7,
    widthad_b                          => 9,
    width_a                            => 32,
    width_b                            => 8,
    width_byteena_a                    => 1
  )
  port map
  (
    address_a => dma_bram_addr(6 downto 0),
    address_b => xpos(9 downto 1),
    clock0    => clk,
    data_a    => dma_bram_din,
    wren_a    => dma_bram_we and lb_sel,
    q_b       => lb0_dout
  );

  U_BRAM_LB1 : altsyncram
  generic map(
    address_aclr_b                     => "NONE",
    address_reg_b                      => "CLOCK0",
    clock_enable_input_a               => "BYPASS",
    clock_enable_input_b               => "BYPASS",
    clock_enable_output_b              => "BYPASS",
    intended_device_family             => "MAX 10",
    lpm_type                           => "altsyncram",
    numwords_a                         => 80,
    numwords_b                         => 320,
    operation_mode                     => "DUAL_PORT",
    outdata_aclr_b                     => "NONE",
    outdata_reg_b                      => "CLOCK0",
    power_up_uninitialized             => "FALSE",
    read_during_write_mode_mixed_ports => "DONT_CARE",
    widthad_a                          => 7,
    widthad_b                          => 9,
    width_a                            => 32,
    width_b                            => 8,
    width_byteena_a                    => 1
  )
  port map
  (
    address_a => dma_bram_addr(6 downto 0),
    address_b => xpos(9 downto 1),
    clock0    => clk,
    data_a    => dma_bram_din,
    wren_a    => dma_bram_we and not(lb_sel),
    q_b       => lb1_dout
  );

  lb_sel  <= ypos(1);
  lb_dout <= lb0_dout when lb_sel = '0' else
    lb1_dout;

  -----------------
  -- DMA Control --
  -----------------
  PROC_DMA_CTL : process (clk)
  begin
    if rising_edge(clk) then
      lb_sel_prev <= lb_sel;
      if lb_sel /= lb_sel_prev then
        assert (dma_cmd_valid = '0') report "VGA DMA LB underrun" severity WARNING;
        -- y*320 == (y<<8)+(y<<6)
        dma_cmd_addr  <= std_logic_vector(unsigned(fb_addr) + 320 * (unsigned(ypos(9 downto 1)) + 1));
        dma_cmd_wtt   <= std_logic_vector(to_unsigned(320 / 4, 16));
        dma_cmd_valid <= dma_mask;
      end if;

      if dma_cmd_valid = '1' and dma_cmd_ready = '1' then
        dma_cmd_valid <= '0';
      end if;
    end if;
  end process;

  U_DMA : entity work.vga_dma
    port map
    (
      clk   => clk,
      reset => reset,

      cmd_valid => dma_cmd_valid,
      cmd_ready => dma_cmd_ready,
      cmd_addr  => dma_cmd_addr,
      cmd_wtt   => dma_cmd_wtt,

      bram_we   => dma_bram_we,
      bram_addr => dma_bram_addr,
      bram_din  => dma_bram_din,

      m_cyc => m_dma_cyc,
      m_stb => m_dma_stb,
      m_adr => m_dma_adr,
      m_din => m_dma_din,
      m_ack => m_dma_ack
    );

  ----------------
  -- VGA Output --
  ----------------
  U_DRV : entity work.vga_drv_640x480
    generic map(G_CLKDIV => 4)
    port map
    (
      clk   => clk,
      reset => reset,

      xpos => xpos,
      ypos => ypos,

      hsync => hsync_int,
      vsync => vsync_int,
      blank => blank_int
    );

  PROC_DRV_SEQ : process (clk)
  begin
    if rising_edge(clk) then
      pal_addrb <= lb_dout;

      hsync_r1 <= hsync_int;
      hsync_r2 <= hsync_r1;
      hsync_r3 <= hsync_r2;
      vsync_r1 <= vsync_int;
      vsync_r2 <= vsync_r1;
      vsync_r3 <= vsync_r2;
      blank_r1 <= blank_int;
      blank_r2 <= blank_r1;
      blank_r3 <= blank_r2;

      if blank_r3 = '1' then
        rout <= (others => '0');
        gout <= (others => '0');
        bout <= (others => '0');
      else
        rout <= pal_doutb(7 downto 0);
        gout <= pal_doutb(15 downto 8);
        bout <= pal_doutb(23 downto 16);
      end if;

      hsync <= hsync_r3;
      vsync <= vsync_r3;
    end if;
  end process;

end architecture;