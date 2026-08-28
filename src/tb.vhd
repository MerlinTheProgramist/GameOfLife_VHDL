use work.Common.all;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb is 
end entity tb;

architecture test of tb is 
  -- clock period
  constant clk_period : TIME := 1 ns;

  -- generics
  constant WIDTH : natural := 50;
  constant HEIGHT : natural := 25;

  -- ports
  signal clk: std_logic:='0';
  signal load: std_logic;
  signal output_world: t_grid(0 to HEIGHT-1)(0 to WIDTH-1);
  signal input_world: t_grid(0 to HEIGHT-1)(0 to WIDTH-1) := (
    ("0000" , others => '0'),
    ("0010" , others => '0'),
    ("0001" , others => '0'),
    ("0111" , others => '0'),
    others => (others=>'0')
  );

begin
  clk <= not clk after clk_period;


  -- instantiate
  world_e: entity work.world
  generic map(
    WIDTH => WIDTH,
    HEIGHT => HEIGHT
  )
  port map(
        clk => clk,
        load => load,
        input => input_world,
        status => output_world
  );

  process is begin
    load <= '1';
    wait for clk_period;
    load <= '0';
    wait;
  end process;
  

  -- generate stimulus
  stimulus:
  process(clk)
    variable s : line;
  begin
    if falling_edge(clk) then
    for i in 0 to HEIGHT-1 loop
      for j in 0 to WIDTH-1 loop
        if output_world(i)(j)='1' then
          write(s, '#');
        else 
          write(s, '.');
        end if;
      end loop;
      writeline(output, s);
    end loop;
    write(s, ' ');
    writeline(output, s);
    end if;
  end process;

end architecture;



