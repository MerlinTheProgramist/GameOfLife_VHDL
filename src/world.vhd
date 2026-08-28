library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package Common is 
  type t_grid is array(natural range <>) of std_logic_vector;
end Common;
use work.Common.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- declaration
entity world is 
generic(
  WIDTH : natural;
  HEIGHT : natural
  );
  port(
    clk : in std_logic;
    load : in std_logic;
    input : in t_grid(0 to HEIGHT-1)(0 to WIDTH-1);
    status : out t_grid(0 to HEIGHT-1)(0 to WIDTH-1)
  );
end world;

-- definition
architecture rtl of world is 
  subtype t_ncount is natural range 0 to 8;
  -- signal status : t_grid(0 to HEIGHT-1)(0 to WIDTH-1);
  
  impure
  function count_nbors(constant y : integer; constant x : integer) return t_ncount is
    variable count : t_ncount := 0;
  begin
    count := 0;
    for dy in -1 to 1 loop
      for dx in -1 to 1 loop
        if dy=0 and dx=0 then
          next;
        end if;
        with status((y+dy) mod HEIGHT)((x+dx) mod WIDTH) select count :=
          count + 1 when '1',
          count when '0',
          count when others;
      end loop;
    end loop;
    return count;
  end function;
begin
  outer: for y in 0 to HEIGHT-1 generate
    inner: for x in 0 to WIDTH-1 generate
    process(clk, load) 
      variable nbors : t_ncount;
    begin
      nbors := count_nbors(y,x);
      if load then
        status(y)(x) <= input(y)(x);
        -- report "LOAD!";
      elsif rising_edge(clk) then
        status(y)(x) <= '1' when 
          ((nbors=2 or nbors=3) and (status(y)(x)='1')) or 
          ((nbors=3) and (status(y)(x)='0'))
          else '0';
      end if;
      end process;
    end generate inner;
  end generate outer;
  -- output <= status;
end;
