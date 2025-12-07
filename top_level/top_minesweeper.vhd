--------------------------------------------------------------------------------
-- Title       : top_minesweeper.vhd
-- Design      : VGA (Basys 3 / Artix-7, 100 MHz)
-- Notes       : Final version - MMCM always active, VGA reset active-low,
--               use H/V from ctrl_main_block for sync outputs
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library UNISIM;
use UNISIM.VCOMPONENTS.ALL;

entity top_minesweeper is
  port(
    ---- PS/2 IO ----
    PS2_CLK   : in  std_logic;
    PS2_DATA  : in  std_logic;

    ---- CLOCK 100 MHz (Basys 3) ----
    CLK       : in  std_logic;

    ---- VGA SYNC ----
    VGA_HSYNC : out std_logic;
    VGA_VSYNC : out std_logic;
    VGA_R     : out std_logic_vector(3 downto 0);
    VGA_G     : out std_logic_vector(3 downto 0);
    VGA_B     : out std_logic_vector(3 downto 0);

    ---- LED Display ----
    LEDX      : out std_logic_vector(7 downto 0);
    LEDY      : out std_logic_vector(7 downto 0);

    ---- SWITCHES ----
    RESET     : in  std_logic;

    ---- DOORBELL ----
    BELL      : out std_logic
  );
end top_minesweeper;

architecture top_minesweeper of top_minesweeper is

------------- SIGNALS --------------
  -- Clocking
  signal clk_in       : std_logic;
  signal clk_fb       : std_logic;
  signal clk0         : std_logic;
  signal clk_dv_unbuf : std_logic;
  signal clk_dv       : std_logic;
  signal locked       : std_logic;

  -- Controls
  signal rst          : std_logic;
  signal reset_vga    : std_logic;  -- active-low reset for VGA/game

  -- IO
  signal ps2_clock    : std_logic;
  signal ps2_din      : std_logic;

  -- Video
  signal H, V         : std_logic;                   -- sync from main block (active-low as per controller)
  signal RGB          : std_logic_vector(2 downto 0);

  -- LEDs
  signal leds         : std_logic_vector(8 downto 1);

  component ctrl_main_block is
    port(
      reset   : in  std_logic;                         -- active-low
      clk     : in  std_logic;                         -- pixel clock (~25 MHz)
      ps2_clk : in  std_logic;
      ps2_data: in  std_logic;
      h_vga   : out std_logic;                         -- HSYNC (from controller)
      v_vga   : out std_logic;                         -- VSYNC (from controller)
      rgb     : out std_logic_vector(2 downto 0);
      leds    : out std_logic_vector(8 downto 1)
    );
  end component;

begin

  ------------- MAIN BLOCK --------------
  x_MAIN_BLOCK : ctrl_main_block
    port map(
      clk      => clk_dv,
      reset    => reset_vga,   -- active-low
      ps2_clk  => ps2_clock,
      ps2_data => ps2_din,
      h_vga    => H,
      v_vga    => V,
      rgb      => RGB,
      leds     => leds
    );

  ------------- I/O BUFFERS -------------
  ps2c   : IBUF  port map(I => PS2_CLK,  O => ps2_clock);
  ps2d   : IBUF  port map(I => PS2_DATA, O => ps2_din);
  xreset : IBUF  port map(I => RESET,    O => rst);
  xBELL  : OBUF  port map(I => '1',      O => BELL);

  -- Sync outputs: pass-through H/V from controller
  xVGA_h : OBUF port map(I => H, O => VGA_HSYNC);
  xVGA_v : OBUF port map(I => V, O => VGA_VSYNC);

  -- RGB mapping (use MSB, others zero for now)
  xVGA_R : OBUF port map(I => RGB(2), O => VGA_R(3));
  xVGA_G : OBUF port map(I => RGB(1), O => VGA_G(3));
  xVGA_B : OBUF port map(I => RGB(0), O => VGA_B(3));
  VGA_R(2 downto 0) <= (others => '0');
  VGA_G(2 downto 0) <= (others => '0');
  VGA_B(2 downto 0) <= (others => '0');

  -- LEDs
  LEDX <= std_logic_vector(leds);
  LEDY <= std_logic_vector(leds);

  ------------- CLOCKING -------------
  xclkin : IBUFG port map(I => CLK,  O => clk_in);
  xclkfb : BUFG  port map(I => clk0, O => clk_fb);

  -- MMCM: ~25.161 MHz from 100 MHz (close to 25.175 MHz)
  xMMCM_CLK_VGA : MMCME2_BASE
    generic map(
      CLKFBOUT_MULT_F    => 39.0,
      DIVCLK_DIVIDE      => 4,
      CLKIN1_PERIOD      => 10.0,
      CLKOUT0_DIVIDE_F   => 38.75,
      CLKOUT0_PHASE      => 0.0,
      CLKOUT0_DUTY_CYCLE => 0.5
    )
    port map(
      CLKIN1   => clk_in,
      CLKFBIN  => clk_fb,
      CLKFBOUT => clk0,
      CLKOUT0  => clk_dv_unbuf,
      LOCKED   => locked,
      PWRDWN   => '0',
      RST      => '0'    -- MMCM always enabled; don't tie to button reset
    );

  clk_dv_buf : BUFG port map(I => clk_dv_unbuf, O => clk_dv);

  -- VGA/game reset: active-low = not(button OR not locked)
  process(clk_dv)
  begin
    if rising_edge(clk_dv) then
      reset_vga <= not (rst or (not locked));
    end if;
  end process;

end top_minesweeper;