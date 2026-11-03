library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity tb_vga is
end entity tb_vga;

architecture rtl of tb_vga is

  signal clk   : std_logic := '0';
  signal reset : std_logic := '1';

  signal wb_csr_adr  : std_logic_vector(31 downto 0);
  signal wb_csr_din  : std_logic_vector(31 downto 0);
  signal wb_csr_dout : std_logic_vector(31 downto 0);
  signal wb_csr_we   : std_logic;
  signal wb_csr_sel  : std_logic_vector(3 downto 0);
  signal wb_csr_stb  : std_logic;
  signal wb_csr_cyc  : std_logic;
  signal wb_csr_ack  : std_logic;

  signal wb_mem_adr  : std_logic_vector(31 downto 0);
  signal wb_mem_din  : std_logic_vector(31 downto 0);
  signal wb_mem_dout : std_logic_vector(31 downto 0) := (others => '0');
  signal wb_mem_we   : std_logic                     := '0';
  signal wb_mem_sel  : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_mem_stb  : std_logic;
  signal wb_mem_cyc  : std_logic;
  signal wb_mem_ack  : std_logic;

  signal hsync : std_logic;
  signal vsync : std_logic;
  signal rout  : std_logic_vector(7 downto 0);
  signal gout  : std_logic_vector(7 downto 0);
  signal bout  : std_logic_vector(7 downto 0);

begin

  clk   <= not(clk) after 5 ns;
  reset <= '0' after 1 us;

  process
  begin
    wait for 2 us;

    wait;
  end process;

  process
    variable v_ctr : natural := 0;
  begin
    loop
      report "tic toc";
      wait for 100 us;
    end loop;
  end process;

  U_UUT : entity work.vga_320x200
    port map
    (
      clk   => clk,
      reset => reset,

      s_csr_cyc  => wb_csr_cyc,
      s_csr_stb  => wb_csr_stb,
      s_csr_adr  => wb_csr_adr,
      s_csr_we   => wb_csr_we,
      s_csr_sel  => wb_csr_sel,
      s_csr_din  => wb_csr_dout,
      s_csr_dout => wb_csr_din,
      s_csr_ack  => wb_csr_ack,

      m_dma_cyc => wb_mem_cyc,
      m_dma_stb => wb_mem_stb,
      m_dma_adr => wb_mem_adr,
      m_dma_din => wb_mem_din,
      m_dma_ack => wb_mem_ack,

      hsync => hsync,
      vsync => vsync,
      rout  => rout,
      gout  => gout,
      bout  => bout
    );

  U_MEM : entity work.wb_mem
    generic map
    (
      G_AW        => 18,
      G_INIT_FILE => "D:\\Files\\max1k\\max1k-cpu\\tb\\vga.mif"
    )
    port map
    (
      clk    => clk,
      s_adr  => wb_mem_adr,
      s_din  => wb_mem_dout,
      s_dout => wb_mem_din,
      s_we   => wb_mem_we,
      s_sel  => wb_mem_sel,
      s_stb  => wb_mem_stb,
      s_cyc  => wb_mem_cyc,
      s_ack  => wb_mem_ack
    );

end architecture;