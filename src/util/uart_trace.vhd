library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity uart_trace is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    pc : in std_logic_vector(31 downto 0);

    trace_tx : out std_logic
  );
end entity uart_trace;

architecture rtl of uart_trace is

  type t_state is (S_idle, S_hex, S_lf);
  signal state : t_state := S_idle;

  signal ctr : natural range 0 to 7;

  constant C_LF : std_logic_vector(7 downto 0) := x"0A";

  function encode4b(constant x : std_logic_vector) return std_logic_vector is
    variable r                   : std_logic_vector(7 downto 0);
  begin
    case (x) is
      when x"0"   => r   := x"30";
      when x"1"   => r   := x"31";
      when x"2"   => r   := x"32";
      when x"3"   => r   := x"33";
      when x"4"   => r   := x"34";
      when x"5"   => r   := x"35";
      when x"6"   => r   := x"36";
      when x"7"   => r   := x"37";
      when x"8"   => r   := x"38";
      when x"9"   => r   := x"39";
      when x"A"   => r   := x"41";
      when x"B"   => r   := x"42";
      when x"C"   => r   := x"43";
      when x"D"   => r   := x"44";
      when x"E"   => r   := x"45";
      when x"F"   => r   := x"46";
      when others => r := x"00";
    end case;
    return r;
  end function;

  signal pc_r1, pc_r : std_logic_vector(31 downto 0);

  signal valid : std_logic := '0';
  signal ready : std_logic;
  signal data  : std_logic_vector(7 downto 0);

begin

  PROC_SEQ : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        valid <= '0';
        state <= S_idle;
      else
        pc_r1 <= pc;
        case (state) is
          when S_idle =>
            pc_r  <= pc_r1;
            ctr   <= 7;
            state <= S_hex;
          when S_hex =>
            valid <= '1';
            data  <= encode4b(pc_r(ctr * 4 + 3 downto ctr * 4));
            if ready = '1' then
              if ctr > 0 then
                ctr <= ctr - 1;
              else
                valid <= '0';
                state <= S_lf;
              end if;
            end if;
          when S_lf =>
            valid <= '1';
            data  <= C_LF;
            if ready = '1' then
              valid <= '0';
              state <= S_idle;
            end if;
        end case;
      end if;
    end if;
  end process;

  U_UART_TX : entity work.uart_tx
    port map
    (
      clk   => clk,
      reset => reset,

      baud_div => std_logic_vector(to_unsigned(100_000_000 / 6_000_000, 16)),

      din_valid => valid,
      din_ready => ready,
      din_data  => data,

      tx => trace_tx
    );

end architecture;