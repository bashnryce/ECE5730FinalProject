library ieee;
use ieee.std_logic_1164.all;

entity sound_effects is
    generic (
        CLOCK_HZ          : positive := 50000000;
        DEATH_TONE_1_HZ   : positive := 1000;
        DEATH_TONE_1_MS   : positive := 100;

        DEATH_TONE_2_HZ   : positive := 600;
        DEATH_TONE_2_MS   : positive := 200
    );
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        ball_died  : in  std_logic;
        buzzer_pwm : out std_logic
    );
end entity sound_effects;

architecture rtl of sound_effects is
    type sound_state_t is (IDLE, DEATH_TONE_1, DEATH_TONE_2);

    function max_value(left_value : natural; right_value : natural)
        return natural is
    begin
        if left_value > right_value then
            return left_value;
        end if;
        return right_value;
    end function;

    --CLOCK_HZ is divisible by 1000 so you can measure it in milliseconds
    constant TONE_1_HALF_PERIOD : positive := CLOCK_HZ / (2 * DEATH_TONE_1_HZ);
    constant TONE_2_HALF_PERIOD : positive := CLOCK_HZ / (2 * DEATH_TONE_2_HZ);
    constant TONE_1_DURATION : positive := (CLOCK_HZ / 1000) * DEATH_TONE_1_MS;
    constant TONE_2_DURATION : positive := (CLOCK_HZ / 1000) * DEATH_TONE_2_MS;
    constant MAX_HALF_PERIOD : positive := max_value(TONE_1_HALF_PERIOD, TONE_2_HALF_PERIOD);
    constant MAX_DURATION : positive := max_value(TONE_1_DURATION, TONE_2_DURATION);

    signal sound_state : sound_state_t := IDLE;
    signal ball_died_previous : std_logic := '0';
    signal phase_counter : natural range 0 to MAX_HALF_PERIOD - 1 := 0;
    signal duration_counter : natural range 0 to MAX_DURATION - 1 := 0;
    signal buzzer_reg : std_logic := '0';
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                sound_state <= IDLE;
                ball_died_previous <= '0';
                phase_counter <= 0;
                duration_counter <= 0;
                buzzer_reg <= '0';
            else
                ball_died_previous <= ball_died;

                case sound_state is
                    when IDLE =>
                        phase_counter <= 0;
                        duration_counter <= 0;
                        buzzer_reg <= '0';

                        if ball_died = '1' and
                           ball_died_previous = '0' then
                            sound_state <= DEATH_TONE_1;
                        end if;

                    when DEATH_TONE_1 =>
                        if duration_counter = TONE_1_DURATION - 1 then
                            sound_state <= DEATH_TONE_2;
                            duration_counter <= 0;
                            phase_counter <= 0;
                            buzzer_reg <= '0';
                        else
                            duration_counter <= duration_counter + 1;
                            if phase_counter = TONE_1_HALF_PERIOD - 1 then
                                phase_counter <= 0;
                                buzzer_reg <= not buzzer_reg;
                            else
                                phase_counter <= phase_counter + 1;
                            end if;
                        end if;

                    when DEATH_TONE_2 =>
                        if duration_counter = TONE_2_DURATION - 1 then
                            sound_state <= IDLE;
                            duration_counter <= 0;
                            phase_counter <= 0;
                            buzzer_reg <= '0';
                        else
                            duration_counter <= duration_counter + 1;
                            if phase_counter = TONE_2_HALF_PERIOD - 1 then
                                phase_counter <= 0;
                                buzzer_reg <= not buzzer_reg;
                            else
                                phase_counter <= phase_counter + 1;
                            end if;
                        end if;
                end case;
            end if;
        end if;
    end process;

    buzzer_pwm <= buzzer_reg;
end architecture rtl;
