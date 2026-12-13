library ieee;
use ieee.std_logic_1164.all;
use work.brick_types_pkg.all;

entity vga_renderer is
    port (
        MAX10_CLK1_50 : in  std_logic;
        KEY           : in  std_logic_vector(1 downto 0);

        --Current active/inactive state for each half-brick
        brick_state   : in  brick_state_t;

        --Object positions are top-left coordinates in the visible 640x480 area
        ball_x        : in  natural range 0 to 639;
        ball_y        : in  natural range 0 to 479;
        paddle_x      : in  natural range 0 to 639;
        paddle_y      : in  natural range 0 to 479;

        VGA_B         : out std_logic_vector(3 downto 0);
        VGA_G         : out std_logic_vector(3 downto 0);
        VGA_HS        : out std_logic;
        VGA_R         : out std_logic_vector(3 downto 0);
        VGA_VS        : out std_logic
    );
end entity vga_renderer;

architecture rtl of vga_renderer is
    --Quartus PLL interface used to generate the VGA pixel clock
    component altpll is
        generic (
            clk0_divide_by          : natural := 1;
            clk0_multiply_by        : natural := 1;
            clk1_divide_by          : natural := 1;
            clk1_multiply_by        : natural := 1;
            compensate_clock        : string  := "CLK0";
            inclk0_input_frequency  : natural := 20000;
            intended_device_family  : string  := "MAX 10";
            operation_mode          : string  := "NORMAL";
            pll_type                : string  := "AUTO";
            port_clk0               : string  := "PORT_USED";
            port_clk1               : string  := "PORT_USED"
        );
        port (
            areset      : in  std_logic;
            inclk       : in  std_logic_vector(1 downto 0);
            clk         : out std_logic_vector(5 downto 0);
            locked      : out std_logic;
            activeclock : out std_logic;
            clkena      : in  std_logic_vector(5 downto 0);
            extclk      : out std_logic_vector(3 downto 0);
            pfdena      : in  std_logic
        );
    end component;

    --Visible VGA area starts after the horizontal and vertical porches
    constant H_VISIBLE_START : natural := 144;
    constant H_VISIBLE_END   : natural := 784;
    constant V_VISIBLE_START : natural := 35;
    constant V_VISIBLE_END   : natural := 515;
    constant BALL_SIZE       : natural := 10;
    constant PADDLE_WIDTH    : natural := 40;
    constant PADDLE_HEIGHT   : natural := 5;

    --Pixel clock, reset synchronizer, and VGA scan position
    signal pll_clocks : std_logic_vector(5 downto 0);
    signal pll_locked : std_logic;
    signal pixel_clock : std_logic;
    signal reset_pipe : std_logic_vector(1 downto 0) := "11";
    signal h_count : natural range 0 to 799 := 0;
    signal v_count : natural range 0 to 524 := 0;
begin
    --Generate the 25 MHz clock used to scan the 640x480 display
    pll : altpll
        generic map (
            clk0_divide_by         => 10,
            clk0_multiply_by       => 1,
            clk1_divide_by         => 2,
            clk1_multiply_by       => 1,
            compensate_clock       => "CLK0",
            inclk0_input_frequency => 20000,
            intended_device_family => "MAX 10",
            operation_mode         => "NORMAL",
            pll_type               => "AUTO",
            port_clk0              => "PORT_USED",
            port_clk1              => "PORT_USED"
        )
        port map (
            areset      => not KEY(0),
            inclk       => (0 => MAX10_CLK1_50, 1 => '0'),
            clk         => pll_clocks,
            locked      => pll_locked,
            activeclock => open,
            clkena      => (others => '1'),
            extclk      => open,
            pfdena      => '1'
        );

    pixel_clock <= pll_clocks(1);

    --Hold the display logic reset until the button is released and PLL locks
    process (pixel_clock, pll_locked, KEY(0))
    begin
        if KEY(0) = '0' or pll_locked = '0' then
            reset_pipe <= "11";
        elsif rising_edge(pixel_clock) then
            reset_pipe <= reset_pipe(0) & '0';
        end if;
    end process;

    --Count through 800 pixels per line and 525 lines per frame
    process (pixel_clock, reset_pipe)
    begin
        if reset_pipe(1) = '1' then
            h_count <= 0;
            v_count <= 0;
        elsif rising_edge(pixel_clock) then
            if h_count = 799 then
                h_count <= 0;
                if v_count = 524 then
                    v_count <= 0;
                else
                    v_count <= v_count + 1;
                end if;
            else
                h_count <= h_count + 1;
            end if;
        end if;
    end process;

    --VGA sync pulses are active low
    VGA_HS <= '0' when h_count < 96 else '1';
    VGA_VS <= '0' when v_count < 2 else '1';

    --Draw bricks, ball, and paddle
    process (h_count, v_count, brick_state, ball_x, ball_y, paddle_x, paddle_y)
        variable x_pos : natural range 0 to 639;
        variable y_pos : natural range 0 to 479;
        variable half_brick_col : natural range 0 to BRICK_HALF_COLUMNS - 1;
        variable brick_row : natural range 0 to BRICK_ROWS - 1;
        variable local_x : natural range 0 to HALF_BRICK_SIZE - 1;
        variable local_y : natural range 0 to HALF_BRICK_SIZE - 1;
        variable vertical_mortar : boolean;
        variable red_value : std_logic_vector(3 downto 0);
        variable green_value : std_logic_vector(3 downto 0);
        variable blue_value : std_logic_vector(3 downto 0);
    begin
        red_value := "0000";
        green_value := "0000";
        blue_value := "0000";

        if h_count >= H_VISIBLE_START and h_count < H_VISIBLE_END and
           v_count >= V_VISIBLE_START and v_count < V_VISIBLE_END then
            x_pos := h_count - H_VISIBLE_START;
            y_pos := v_count - V_VISIBLE_START;

            if y_pos < BRICK_ROWS * HALF_BRICK_SIZE then
                --Locate this pixel within the 8x8 half-brick grid
                half_brick_col := x_pos / HALF_BRICK_SIZE;
                brick_row := y_pos / HALF_BRICK_SIZE;
                local_x := x_pos mod HALF_BRICK_SIZE;
                local_y := y_pos mod HALF_BRICK_SIZE;

                --Shift vertical mortar by one half-brick on alternating rows
                vertical_mortar :=
                    local_x = 0 and
                    ((brick_row mod 2 = 0 and half_brick_col mod 2 = 0) or
                     (brick_row mod 2 = 1 and half_brick_col mod 2 = 1));

                --Leave one-pixel mortar lines between the red bricks
                if brick_state(brick_row)(half_brick_col) = '1' and local_y /= 0 and not vertical_mortar then
                    red_value := "1111";
                    
                elsif brick_state(brick_row)(half_brick_col) = '1' and (vertical_mortar or local_y = 0) then --mortar 
                    red_value := "1111";
                    green_value := "1111";
                    blue_value := "1111";
                end if;
                
            end if;

            --Draw the 40x5 paddle over the brick layer
            if x_pos >= paddle_x and x_pos < paddle_x + PADDLE_WIDTH and
               y_pos >= paddle_y and y_pos < paddle_y + PADDLE_HEIGHT then
                red_value := "1001";
                green_value := "0101";
                blue_value := "0011";
            end if;

            --Draw the 10x10 ball last so it appears above other objects
            if x_pos >= ball_x and x_pos < ball_x + BALL_SIZE and
               y_pos >= ball_y and y_pos < ball_y + BALL_SIZE then
                red_value := "1111";
                green_value := "1111";
                blue_value := "1111";
            end if;
        end if;

        VGA_R <= red_value;
        VGA_G <= green_value;
        VGA_B <= blue_value;
    end process;
end architecture rtl;
