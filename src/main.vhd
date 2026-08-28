use work.Common.all;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- use ieee.std_logic_arith.all;
-- use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity main is
  port(
    I_clk: in std_logic;
    I_rst: in std_logic;
    I_key: in std_logic;
    O_led: out std_logic_vector(4 downto 0);
    running: std_logic;
    O_tmds_clk_p: out std_logic;
    O_tmds_clk_n: out std_logic;
    O_tmds_data_p: out std_logic_vector(2 downto 0);
    O_tmds_data_n: out std_logic_vector(2 downto 0)
  );
  -- generics
  constant SCREEN_WIDTH : natural := 1280;
  constant SCREEN_HEIGHT : natural := 720;
  constant SCALE : natural := 3;
  constant WIDTH : natural := SCREEN_WIDTH/8;
  constant HEIGHT : natural := SCREEN_HEIGHT/8;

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

  signal run_cnt: std_logic;

  ------------------------------------
  signal tp0_vs_in : std_logic;
  signal tp0_hs_in : std_logic;
  signal tp0_de_in : std_logic;
  signal tp0_data_r/*synthesis syn_keep=1*/: std_logic_vector(7 downto 0);
  signal tp0_data_g/*synthesis syn_keep=1*/: std_logic_vector(7 downto 0);
  signal tp0_data_b/*synthesis syn_keep=1*/: std_logic_vector(7 downto 0);

  signal vs_r : std_logic;
  signal cnt_vs : unsigned(9 downto 0);
  
    
  -- HDMI4 TX
  signal serial_clk : std_logic;
  signal pll_lock : std_logic;

  signal hdmi4_rst_n : std_logic;

  signal pix_clk : std_logic;
  
end main;
 
architecture bhv of main is

  component TMDS_rPLL is
  port(
    clkin : in std_logic;   --input clk 
    clkout : out std_logic; --output clk 
    lock : out std_logic    --output lock
  );
  end component;

  component CLKDIV is 
  generic(
    DIV_MODE : string;
    GSREN : string
  );
  port(
    RESETN : in std_logic;
    HCLKIN : in std_logic; --clk  x5
    CLKOUT : out std_logic;--clk  x1
    CALIB : in std_logic
  );
  end component;

  component DVI_TX_Top is
    port (
      I_rst_n : in std_logic;
      I_serial_clk : in std_logic;
      I_rgb_clk : in std_logic;
      I_rgb_vs : in std_logic;
      I_rgb_hs : in std_logic;
      I_rgb_de : in std_logic;
      I_rgb_r : in std_logic_vector(7 downto 0);
      I_rgb_g : in std_logic_vector(7 downto 0);
      I_rgb_b : in std_logic_vector(7 downto 0);
      O_tmds_clk_p : out std_logic;
      O_tmds_clk_n : out std_logic;
      O_tmds_data_p : out std_logic_vector(2 downto 0);
      O_tmds_data_n : out std_logic_vector(2 downto 0)
      );
  end component;
begin
  -- 
  process(pix_clk)
  begin
    if rising_edge(pix_clk) then
      vs_r<=tp0_vs_in;
    end if;
  end process;

  process(hdmi4_rst_n) begin
    if falling_edge(hdmi4_rst_n) then
      cnt_vs<=(others => '0');
    end if;
  end process;
  
  process(pix_clk) begin
    if rising_edge(pix_clk) and vs_r='1' and tp0_vs_in='0' then
      cnt_vs<=cnt_vs+1;
    end if;
  end process; 

  u_hdmi: entity work.hdmi
  generic map(
    out_scale => SCALE
  )
  port map(
    I_pxl_clk   => pix_clk,
    I_rst_n     => hdmi4_rst_n,
    I_single_r  => (others =>'0'),
    I_single_g  => (others => '1'),
    I_single_b  => (others =>'0'),
    I_h_total   => to_unsigned(1650, 12),
    I_h_sync    => to_unsigned(40, 12),
    I_h_bporch  => to_unsigned(220, 12),
    I_h_res     => to_unsigned(SCREEN_WIDTH, 12),
    I_v_total   => to_unsigned(750, 12),
    I_v_sync    => to_unsigned(5, 12),
    I_v_bporch  => to_unsigned(20, 12),
    I_v_res     => to_unsigned(SCREEN_HEIGHT, 12),
    I_hs_pol    => '1',
    I_vs_pol    => '1',
    I_buffer    => output_world,
    O_de        => tp0_de_in,
    O_hs        => tp0_hs_in,
    O_vs        => tp0_vs_in,
    O_data_r    => tp0_data_r,
    O_data_g    => tp0_data_g,
    O_data_b    => tp0_data_b
  );

  --==============================================================================
  --TMDS TX(HDMI4)
  u_tmds_rpll: TMDS_rPLL
  port map(
    clkin => I_clk,
    clkout => serial_clk,
    lock => pll_lock
  );

  u_clkdiv: CLKDIV
  generic map(
    DIV_MODE => "5",
    GSREN => "false"
  )
  port map(
    RESETN => hdmi4_rst_n,
    HCLKIN => serial_clk,--clk  x5
    CLKOUT => pix_clk,   --clk  x1
    CALIB  => '1'
  );
  
  hdmi4_rst_n <= (not I_rst) and pll_lock;

  world_e: entity work.world
  generic map(
    WIDTH => WIDTH,
    HEIGHT => HEIGHT
  )
  port map(
        clk => I_clk,
        load => load,
        input => input_world,
        status => output_world
  );

  process(I_rst) begin
    if falling_edge(I_rst) then
      load <= '1';
    else
      load <= '0';
    end if;
  end process;
  
  

end architecture;
