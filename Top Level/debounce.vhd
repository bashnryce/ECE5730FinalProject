library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity debounce is
    generic (
        Btn_period : natural := 5000-1
    );
    port (
        clk_i : in std_logic;
        rst_i : in std_logic;
        btn_i : in std_logic;
        btn_o : out std_logic
    );
end entity debounce;

architecture behavioral of debounce is

    type state_type is (WAITING, PRESSED, RELEASED);
    signal current_state, next_state : state_type;
    signal current_press_count, next_press_count : natural := 0;
    signal current_released_count, next_released_count : natural := 0;
    signal synced_btn_i : std_logic := '0';
    signal next_btn_o : std_logic := '0';

begin

    process (clk_i) 
    begin
        
		if rising_edge(clk_i) then
            if rst_i = '1' then
                current_state <= WAITING;
                current_press_count <= 0;
                current_released_count <= 0;
                btn_o <= '0';
            else 
                current_state <= next_state;
                current_press_count <= next_press_count;
                current_released_count <= next_released_count;
                btn_o <= next_btn_o;
            end if;
            synced_btn_i <= btn_i;
        end if;
	end process;

    process (current_state, current_press_count, current_released_count, synced_btn_i)
    begin

        --Defaults
        next_state <= current_state;
        next_press_count <= current_press_count;
        next_released_count <= current_released_count;
        next_btn_o <= '0';


        case current_state is

            when WAITING => --waiting for a button press
                if synced_btn_i = '1' then
                    next_state <= PRESSED;
                    next_btn_o <= '1';
                else
                    next_state <= WAITING;
                end if;

            when PRESSED => -- button was pressed wait for stable
                
                if current_press_count = Btn_period then
                    --after counter check button state
                    if synced_btn_i = '1' then
                        next_state <= PRESSED;
                        
                    else
                        next_state <= RELEASED;
                    end if;
                    next_press_count <= 0;
                else
                    next_press_count <= current_press_count + 1;
                end if;

            when RELEASED => -- button was released wait for stable

                if current_released_count = Btn_period then
                    --after counter check button state if its still bouncing stay in the release state
                    if synced_btn_i = '1' then
                        next_state <= RELEASED;
                    else
                        next_state <= WAITING;
                    end if;
                    next_released_count <= 0;
                else
                    next_released_count <= current_released_count + 1;
                end if;

            when others =>
                next_state <= WAITING;

        end case;
    end process;

end architecture behavioral;