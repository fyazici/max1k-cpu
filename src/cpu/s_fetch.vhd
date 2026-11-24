library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity s_fetch is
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

    e2f_vld : in std_logic;
    e2f_rdy : out std_logic;
    e2f     : in t_e2f;

    f2d_vld : out std_logic;
    f2d_rdy : in std_logic;
    f2d     : out t_f2d
  );
end entity s_fetch;

architecture rtl of s_fetch is

  signal pc, pc_plus_4 : std_logic_vector(31 downto 0);

  type t_state is (S_ibus, S_f2d, S_jmp);
  signal state : t_state := S_ibus;

  signal is_jmp : std_logic;

begin

  pc_plus_4 <= std_logic_vector(unsigned(pc) + 4);

  ibus_stb <= ibus_cyc;
  ibus_adr <= pc;

  is_jmp <= '1' when (
    (f2d.instr(6 downto 0) = "1101111") or
    (f2d.instr(6 downto 0) = "1100111") or
    (f2d.instr(6 downto 0) = "1100011")) else
    '0';

  PROC_SEQ : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        pc    <= G_RESET_VEC;
        state <= S_ibus;
      else
        case (state) is
          when S_ibus =>
            if ibus_ack = '1' then
              f2d.pc    <= pc;
              f2d.instr <= ibus_din;
              pc        <= pc_plus_4;
              state     <= S_f2d;
            end if;
          when S_f2d =>
            if f2d_rdy = '1' then
              if is_jmp = '1' then
                state <= S_jmp;
              else
                state <= S_ibus;
              end if;
            end if;
          when S_jmp =>
            if e2f_vld = '1' then
              state <= S_ibus;
              if e2f.pc_we = '1' then
                pc <= e2f.pc_ta;
              end if;
            end if;
        end case;
      end if;
    end if;
  end process;

  PROC_COMB : process (all)
  begin
    ibus_cyc <= '0';
    f2d_vld  <= '0';
    e2f_rdy  <= '0';

    case (state) is
      when S_ibus =>
        ibus_cyc <= not(reset);
      when S_f2d =>
        ibus_cyc <= f2d_rdy and not(is_jmp);
        f2d_vld  <= '1';
      when S_jmp =>
        e2f_rdy <= '1';
    end case;
  end process;

end architecture;