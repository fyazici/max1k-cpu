library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.cpu_pkg.all;

entity lsu is
  port (
    clk   : in std_logic;
    reset : in std_logic;

    valid   : in std_logic;
    stall   : out std_logic;
    addr    : in std_logic_vector(31 downto 0);
    size    : in std_logic_vector(1 downto 0);
    we      : in std_logic;
    signext : in std_logic;

    ldout : out std_logic_vector(31 downto 0);
    sdin  : in std_logic_vector(31 downto 0);

    dbus_adr  : out std_logic_vector(31 downto 0);
    dbus_din  : in std_logic_vector(31 downto 0);
    dbus_dout : out std_logic_vector(31 downto 0);
    dbus_we   : out std_logic;
    dbus_sel  : out std_logic_vector(3 downto 0);
    dbus_stb  : out std_logic;
    dbus_cyc  : out std_logic;
    dbus_ack  : in std_logic
  );
end entity lsu;

architecture rtl of lsu is

  type t_state is (S_idle, S_w1, S_w2, S_r1, S_r2);
  signal state : t_state := S_idle;

  signal adr_i, adr_n : unsigned(29 downto 0);
  signal off_i        : natural range 0 to 3;

  signal ssel : std_logic_vector(7 downto 0);

  type t_slv8_arr is array (natural range <>) of std_logic_vector(7 downto 0);
  signal wbuf, rbuf : t_slv8_arr(7 downto 0);

  signal ldout_int : std_logic_vector(31 downto 0);
  signal done      : std_logic := '0';

begin

  stall <= valid and not(done);

  PROC_SEQ : process (clk)
    variable v_off : natural range 0 to 3;
  begin
    if rising_edge(clk) then
      if reset = '1' then
        done  <= '0';
        state <= S_idle;
      else
        done <= '0';
        case (state) is
          when S_idle =>
            if valid = '1' and done = '0' then
              adr_i <= unsigned(addr(31 downto 2));
              adr_n <= unsigned(addr(31 downto 2)) + 1;

              v_off := to_integer(unsigned(addr(1 downto 0)));
              off_i <= v_off;

              ssel <= (others => '0');
              case (size) is
                when LSU_BYTE =>
                  ssel(v_off) <= '1';
                when LSU_HALF =>
                  ssel(v_off + 1 downto v_off) <= "11";
                when LSU_WORD =>
                  ssel(v_off + 3 downto v_off) <= "1111";
                when others =>
                  null;
              end case;

              wbuf <= (others => (others => '0'));
              for I in 0 to 3 loop
                wbuf(v_off + I) <= sdin(8 * I + 7 downto 8 * I);
              end loop;

              rbuf <= (others => (others => '0'));

              if we = '1' then
                state <= S_w1;
              else
                state <= S_r1;
              end if;
            end if;
          when S_w1 =>
            if dbus_ack = '1' then
              if ssel(7 downto 4) /= "0000" then
                adr_i <= adr_n;
                state <= S_w2;
              else
                done  <= '1';
                state <= S_idle;
              end if;
            end if;
          when S_w2 =>
            if dbus_ack = '1' then
              done  <= '1';
              state <= S_idle;
            end if;
          when S_r1 =>
            if dbus_ack = '1' then
              for I in 0 to 3 loop
                rbuf(I) <= dbus_din(8 * I + 7 downto 8 * I);
              end loop;

              if ssel(7 downto 4) /= "0000" then
                adr_i <= adr_n;
                state <= S_r2;
              else
                done  <= '1';
                state <= S_idle;
              end if;
            end if;
          when S_r2 =>
            if dbus_ack = '1' then
              for I in 0 to 3 loop
                rbuf(I + 4) <= dbus_din(8 * I + 7 downto 8 * I);
              end loop;
              done  <= '1';
              state <= S_idle;
            end if;
        end case;
      end if;
    end if;
  end process;

  dbus_stb <= dbus_cyc;

  ldout <= ldout_int;

  PROC_COMB : process (all)
    variable v_ldin : std_logic_vector(31 downto 0);
  begin
    dbus_cyc  <= '0';
    dbus_adr  <= std_logic_vector(adr_i) & "00";
    dbus_we   <= we;
    dbus_sel  <= (others => '0');
    dbus_dout <= (others => '0');

    case (state) is
      when S_idle =>
        null;
      when S_w1 =>
        dbus_cyc  <= '1';
        dbus_sel  <= ssel(3 downto 0);
        dbus_dout <= wbuf(3) & wbuf(2) & wbuf(1) & wbuf(0);
      when S_w2 =>
        dbus_cyc  <= '1';
        dbus_sel  <= ssel(7 downto 4);
        dbus_dout <= wbuf(7) & wbuf(6) & wbuf(5) & wbuf(4);
      when S_r1 =>
        dbus_cyc <= '1';
      when S_r2 =>
        dbus_cyc <= '1';
    end case;

    for I in 0 to 3 loop
      v_ldin(8 * I + 7 downto 8 * I) := rbuf(off_i + I);
    end loop;

    ldout_int <= (others => '0');
    case (size) is
      when LSU_BYTE =>
        ldout_int(7 downto 0)  <= v_ldin(7 downto 0);
        ldout_int(31 downto 8) <= (others => (signext and v_ldin(7)));
      when LSU_HALF                     =>
        ldout_int(15 downto 0)  <= v_ldin(15 downto 0);
        ldout_int(31 downto 16) <= (others => (signext and v_ldin(15)));
      when LSU_WORD                      =>
        ldout_int <= v_ldin;
      when others =>
        null;
    end case;
  end process;

end architecture;