use work.Common.all;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- use ieee.numeric_std_unsigned.all;
-- use IEEE.STD_LOGIC_ARITH.ALL;
-- use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity hdmi is
generic(
  out_scale : in integer
);
port(
I_pxl_clk  : in std_logic;--pixel clock
I_rst_n    : in std_logic;--low active 
I_single_r : in std_logic_vector(7 downto 0);
I_single_g : in std_logic_vector(7 downto 0);
I_single_b : in std_logic_vector(7 downto 0);
I_h_total  : in unsigned(11 downto 0);--hor total time 
I_h_sync   : in unsigned(11 downto 0);--hor sync time
I_h_bporch : in unsigned(11 downto 0);--hor back porch
I_h_res    : in unsigned(11 downto 0);--hor resolution
I_v_total  : in unsigned(11 downto 0);--ver total time 
I_v_sync   : in unsigned(11 downto 0);--ver sync time  
I_v_bporch : in unsigned(11 downto 0);--ver back porch  
I_v_res    : in unsigned(11 downto 0);--ver resolution 
I_hs_pol   : in std_logic;--HS polarity 
I_vs_pol   : in std_logic;--VS polarity
I_buffer   : in t_grid;
O_de : out std_logic;   
O_hs : out std_logic;
O_vs : out std_logic;
O_data_r : out std_logic_vector(7 downto 0);    
O_data_g : out std_logic_vector(7 downto 0);
O_data_b : out std_logic_vector(7 downto 0)
);

type t_color is array(2 downto 0) of std_logic_vector(7 downto 0);

constant N : natural := 5; --delay N clocks
constant WHITE : t_color	:= ("11111111" , "11111111" , "11111111" );
constant YELLOW : t_color	:= ((others => '0') , "11111111" , "11111111" );
constant CYAN : t_color	:= ("11111111" , "11111111" , (others => '0') );
constant GREEN : t_color	:= ((others => '0') , "11111111" , (others => '0') );
constant MAGENTA : t_color	:= ("11111111" , (others => '0') , "11111111" );
constant RED : t_color		:= ((others => '0') , (others => '0') , "11111111" );
constant BLUE : t_color	:= ("11111111" , (others => '0') , (others => '0') );
constant BLACK : t_color	:= ((others => '0') , (others => '0') , (others => '0') );

end hdmi;


architecture bhv of hdmi is
  signal V_cnt: unsigned(11 downto 0);
  signal H_cnt: unsigned(11 downto 0);
              
  signal Pout_de_w: std_logic ;                          
  signal Pout_hs_w: std_logic ;
  signal Pout_vs_w: std_logic ;

  signal Pout_de_dn: std_logic_vector (N-1 downto 0);
  signal Pout_hs_dn: std_logic_vector (N-1 downto 0);
  signal Pout_vs_dn: std_logic_vector (N-1 downto 0);

  ----------------------------
  signal De_pos: std_logic;
  signal De_neg: std_logic;
  signal Vs_pos: std_logic;
	
  signal De_vcnt: unsigned (11 downto 0);
  signal De_hcnt: unsigned (11 downto 0);
  signal De_hcnt_d1: unsigned (11 downto 0);
  signal De_hcnt_d2: unsigned (11 downto 0);


  -------------------------------
  signal Data: t_color;

begin
  -- ==============================================================================
  -- Generate HS, VS, DE signals
  process(I_pxl_clk, I_rst_n) begin
    if not I_rst_n then
  		V_cnt <= (others => '0');
    elsif rising_edge(I_pxl_clk) then
			if (V_cnt >= (I_v_total-1)) and (H_cnt >= (I_h_total-1)) then
				V_cnt <= (others => '0');
			elsif H_cnt >= (I_h_total-1) then 
				V_cnt <=  V_cnt + 1;
			else
				V_cnt <= V_cnt;
        end if;
    end if;
  end process;

  ---------------------------------------------------------------    
  process (I_pxl_clk, I_rst_n)
  begin
    if not I_rst_n then
  		H_cnt <= (others =>'0'); 
    elsif rising_edge(I_pxl_clk)then
    	if(H_cnt >= (I_h_total-1)) then
    		H_cnt <= (others =>'0'); 
    	else 
    		H_cnt <= H_cnt + 1;
      end if;
    end if;
  end process;

  Pout_de_w <= '1' when ((H_cnt>=(I_h_sync+I_h_bporch)) and (H_cnt<=(I_h_sync+I_h_bporch+I_h_res-1))) and 
                        ((V_cnt>=(I_v_sync+I_v_bporch)) and (V_cnt<=(I_v_sync+I_v_bporch+I_v_res-1))) else '0';
  Pout_hs_w <= '1' when (not((H_cnt>=0) and (H_cnt<=(I_h_sync-1)))) else '0';
  Pout_vs_w <= '1' when not((V_cnt>=0) and (V_cnt<=(I_v_sync-1))) else '0';  

  process(I_pxl_clk, I_rst_n)
  begin
    if not I_rst_n then
			Pout_de_dn  <= (others => '0');                          
			Pout_hs_dn  <= (others => '1');
			Pout_vs_dn  <= (others => '1'); 
    elsif rising_edge(I_pxl_clk) then
			Pout_de_dn  <= Pout_de_dn(N-2 downto 0)&Pout_de_w;                          
			Pout_hs_dn  <= Pout_hs_dn(N-2 downto 0)&Pout_hs_w;
			Pout_vs_dn  <= Pout_vs_dn(N-2 downto 0)&Pout_vs_w; 
    end if;
  end process;

  O_de <= Pout_de_dn(4);

  process(I_pxl_clk, I_rst_n) begin
  	if not I_rst_n then
  			O_hs  <= '1';
  			O_vs  <= '1'; 
  	elsif rising_edge(I_pxl_clk) then
  			O_hs  <= not Pout_hs_dn(3) when I_hs_pol else Pout_hs_dn(3) ;
  			O_vs  <= not Pout_vs_dn(3) when I_vs_pol else Pout_vs_dn(3) ;
    end if;
  end process;

  --
  De_pos <= not Pout_de_dn(1) and  Pout_de_dn(0); --de rising edge
  De_neg <= Pout_de_dn(1) and not Pout_de_dn(0);--de falling edge
  Vs_pos <= not Pout_vs_dn(1) and Pout_vs_dn(0);--vs rising edge

  process (I_pxl_clk, I_rst_n) begin
  	if not I_rst_n then
  		De_hcnt <= (others => '0');
    elsif rising_edge(I_pxl_clk) then
    	if De_pos then
    		De_hcnt <= (others => '0');
    	elsif Pout_de_dn(1) then
    		De_hcnt <= De_hcnt + 1;
    	else
    		De_hcnt <= De_hcnt;
      end if;
    end if;
  end process;

  process(I_pxl_clk, I_rst_n) begin
  	if not I_rst_n then
  		De_vcnt <= (others => '0');
    elsif rising_edge(I_pxl_clk) then
    	if Vs_pos then
    		De_vcnt <= (others => '0');
    	elsif De_neg then
    		De_vcnt <= De_vcnt + 1;
    	else
    		De_vcnt <= De_vcnt;
      end if;
    end if;
  end process;
  

  -- buffer reader
  
  process(I_pxl_clk, I_rst_n) begin
    if not I_rst_n then
      Data <= BLACK;
    elsif rising_edge(I_pxl_clk) then
      with I_buffer(to_integer(De_vcnt(11 downto out_scale)))(to_integer(De_hcnt(11 downto out_scale))) select Data <=
        RED when '1',
        BLACK when others;
    end if;
  end process;

  O_data_r <= Data(0);
  O_data_g <= Data(1);
  O_data_b <= Data(2);
  
end architecture;
