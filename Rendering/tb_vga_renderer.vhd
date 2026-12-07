library ieee;
use ieee.std_logic_1164.all;

entity altpll is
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
end entity altpll;

architecture simulation of altpll is
    signal sim_clocks : std_logic_vector(5 downto 0) := (others => '0');
begin
    -- Model the renderer's 25 MHz pixel clock from its 50 MHz input.
    process (inclk(0), areset)
        variable divide_count : natural range 0 to 4 := 0;
        variable lock_count : natural range 0 to 10 := 0;
    begin
        if areset = '1' then
            sim_clocks <= (others => '0');
            locked <= '0';
            divide_count := 0;
            lock_count := 0;
        elsif rising_edge(inclk(0)) then
            sim_clocks(1) <= not sim_clocks(1);

            if divide_count = 4 then
                sim_clocks(0) <= not sim_clocks(0);
                divide_count := 0;
            else
                divide_count := divide_count + 1;
            end if;

            if lock_count < 10 then
                lock_count := lock_count + 1;
                if lock_count = 10 then
                    locked <= '1';
                end if;
            end if;
        end if;
    end process;

    clk <= sim_clocks;
    activeclock <= '1';
    extclk <= (others => '0');
end architecture simulation;

configuration vga_renderer_sim_cfg of vga_renderer is
    for rtl
        for pll : altpll
            use entity work.altpll(simulation);
        end for;
    end for;
end configuration vga_renderer_sim_cfg;

library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use std.env.all;
use work.brick_types_pkg.all;

entity tb_vga_renderer is
end entity tb_vga_renderer;

architecture simulation of tb_vga_renderer is
    constant PIXEL_PERIOD : time := 40 ns;
    constant H_TOTAL : natural := 800;
    constant H_VISIBLE_START : natural := 144;
    constant H_VISIBLE_END : natural := 784;
    constant V_VISIBLE_START : natural := 35;
    constant V_VISIBLE_ROWS : natural := 480;
    constant PIXELS_TO_FIRST_VISIBLE :
        natural := V_VISIBLE_START * H_TOTAL + H_VISIBLE_START;
    constant PIXELS_TO_FIRST_HALF_CENTER :
        natural := PIXELS_TO_FIRST_VISIBLE +
                    (HALF_BRICK_SIZE / 2) * H_TOTAL +
                    HALF_BRICK_SIZE / 2;

    signal clk_50 : std_logic := '0';
    signal key : std_logic_vector(1 downto 0) := "00";
    signal brick_reset : std_logic;
    signal clear_valid : std_logic := '0';
    signal clear_row : natural range 0 to BRICK_ROWS - 1 := 0;
    signal clear_half_col :
        natural range 0 to BRICK_HALF_COLUMNS - 1 := 0;
    signal brick_state_out : brick_state_t;
    signal vga_b : std_logic_vector(3 downto 0);
    signal vga_g : std_logic_vector(3 downto 0);
    signal vga_hs : std_logic;
    signal vga_r : std_logic_vector(3 downto 0);
    signal vga_vs : std_logic;
begin
    clk_50 <= not clk_50 after 10 ns;
    brick_reset <= not key(0);

    brick_state_under_test : entity work.brick_state
        port map (
            clk             => clk_50,
            rst             => brick_reset,
            clear_valid     => clear_valid,
            clear_row       => clear_row,
            clear_half_col  => clear_half_col,
            brick_state_out => brick_state_out
        );

    renderer_under_test : configuration work.vga_renderer_sim_cfg
        port map (
            MAX10_CLK1_50 => clk_50,
            KEY           => key,
            brick_state   => brick_state_out,
            VGA_B         => vga_b,
            VGA_G         => vga_g,
            VGA_HS        => vga_hs,
            VGA_R         => vga_r,
            VGA_VS        => vga_vs
        );

    stimulus : process
        variable row_text : line;
    begin
        -- Release reset after the initial state has been loaded.
        wait for 200 ns;
        key <= "11";
        wait until rising_edge(clk_50);
        wait for 1 ns;

        assert brick_state_out(0)(0) = '1'
            report "Reset did not activate the initial bricks"
            severity failure;

        -- Find a complete frame boundary and move to the first visible pixel.
        wait until vga_vs = '1';
        wait until falling_edge(vga_vs);
        wait for 1 ns;
        wait for PIXEL_PERIOD * PIXELS_TO_FIRST_VISIBLE;
        wait for 1 ns;

        write(row_text, string'("Screen: R = red brick, K = black"));
        writeline(output, row_text);

        -- Print each visible pixel as one character.
        for y in 0 to V_VISIBLE_ROWS - 1 loop
            for x in 0 to 639 loop
                if vga_r = "1111" then
                    write(row_text, 'R');
                else
                    write(row_text, 'K');
                end if;

                if x < 639 then
                    wait for PIXEL_PERIOD;
                    wait for 1 ns;
                end if;
            end loop;
            writeline(output, row_text);

            if y < V_VISIBLE_ROWS - 1 then
                wait for PIXEL_PERIOD *
                    (H_TOTAL - H_VISIBLE_END + H_VISIBLE_START + 1);
                wait for 1 ns;
            end if;
        end loop;

        -- Clear one half-brick and check that its state changes.
        clear_valid <= '1';
        wait until rising_edge(clk_50);
        wait for 1 ns;
        clear_valid <= '0';

        assert brick_state_out(0)(0) = '0'
            report "Clear request did not remove the selected half-brick"
            severity failure;
        assert brick_state_out(0)(1) = '1'
            report "Clear request changed an adjacent half-brick"
            severity failure;

        -- Check the cleared cell and its active neighbor in the rendered image.
        wait until falling_edge(vga_vs);
        wait for 1 ns;
        wait for PIXEL_PERIOD * PIXELS_TO_FIRST_HALF_CENTER;
        wait for 1 ns;
        assert vga_r = "0000"
            report "Cleared half-brick is still visible"
            severity failure;

        wait for PIXEL_PERIOD * HALF_BRICK_SIZE;
        wait for 1 ns;
        assert vga_r = "1111"
            report "Adjacent active half-brick is not visible"
            severity failure;

        report "VGA screen printed and brick-state checks passed"
            severity note;
        stop;
        wait;
    end process;
end architecture simulation;
