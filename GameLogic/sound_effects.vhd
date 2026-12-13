library ieee;
use ieee.std_logic_1164.all;

entity sound_effects is
    generic (
        CLOCK_HZ          : positive := 50000000;
        PADDLE_TONE_HZ    : positive := 1500;
        PADDLE_TONE_MS    : positive := 70;
        WALL_TONE_HZ      : positive := 1200;
        WALL_TONE_MS      : positive := 50;
        BRICK_TONE_HZ     : positive := 2000;
        BRICK_TONE_MS     : positive := 40;
        DEATH_TONE_1_HZ   : positive := 1000;
        DEATH_TONE_1_MS   : positive := 100;
        DEATH_TONE_2_HZ   : positive := 600;
        DEATH_TONE_2_MS   : positive := 200
    );
    port (
        clk             : in  std_logic;
        rst             : in  std_logic;
        ball_hit_paddle : in  std_logic;
        ball_hit_wall   : in  std_logic;
        ball_hit_brick  : in  std_logic;
        ball_died       : in  std_logic;
        buzzer_pwm      : out std_logic
    );
end entity sound_effects;

architecture rtl of sound_effects is
    type sound_state_t is (
        IDLE,
        PADDLE_TONE,
        WALL_TONE,
        BRICK_TONE,
        DEATH_TONE_1,
        DEATH_TONE_2
    );

    function max_value(left_value : natural; right_value : natural)
        return natural is
    begin
        if left_value > right_value then
            return left_value;
        end if;
        return right_value;
    end function;

    constant PADDLE_HALF_PERIOD : positive := CLOCK_HZ / (2 * PADDLE_TONE_HZ);
    constant WALL_HALF_PERIOD : positive := CLOCK_HZ / (2 * WALL_TONE_HZ);
    constant BRICK_HALF_PERIOD : positive := CLOCK_HZ / (2 * BRICK_TONE_HZ);
    constant DEATH_1_HALF_PERIOD : positive := CLOCK_HZ / (2 * DEATH_TONE_1_HZ);
    constant DEATH_2_HALF_PERIOD : positive := CLOCK_HZ / (2 * DEATH_TONE_2_HZ);

    constant PADDLE_DURATION : positive := (CLOCK_HZ / 1000) * PADDLE_TONE_MS;
    constant WALL_DURATION : positive := (CLOCK_HZ / 1000) * WALL_TONE_MS;
    constant BRICK_DURATION : positive := (CLOCK_HZ / 1000) * BRICK_TONE_MS;
    constant DEATH_1_DURATION : positive := (CLOCK_HZ / 1000) * DEATH_TONE_1_MS;
    constant DEATH_2_DURATION : positive := (CLOCK_HZ / 1000) * DEATH_TONE_2_MS;

    constant MAX_HALF_PERIOD : positive := max_value(
        max_value(
            max_value(PADDLE_HALF_PERIOD, WALL_HALF_PERIOD),
            max_value(BRICK_HALF_PERIOD, DEATH_1_HALF_PERIOD)
        ),
        DEATH_2_HALF_PERIOD
    );
    constant MAX_DURATION : positive := max_value(
        max_value(
            max_value(PADDLE_DURATION, WALL_DURATION),
            max_value(BRICK_DURATION, DEATH_1_DURATION)
        ),
        DEATH_2_DURATION
    );

    signal sound_state : sound_state_t := IDLE;
    signal ball_hit_paddle_previous : std_logic := '0';
    signal ball_hit_wall_previous : std_logic := '0';
    signal ball_hit_brick_previous : std_logic := '0';
    signal ball_died_previous : std_logic := '0';
    signal active_half_period : positive range 1 to MAX_HALF_PERIOD := PADDLE_HALF_PERIOD;
    signal active_duration : positive range 1 to MAX_DURATION := PADDLE_DURATION;
    signal phase_counter : natural range 0 to MAX_HALF_PERIOD - 1 := 0;
    signal duration_counter : natural range 0 to MAX_DURATION - 1 := 0;
    signal buzzer_reg : std_logic := '0';
begin
    process (sound_state)
    begin
        case sound_state is
            when PADDLE_TONE =>
                active_half_period <= PADDLE_HALF_PERIOD;
                active_duration <= PADDLE_DURATION;
            when WALL_TONE =>
                active_half_period <= WALL_HALF_PERIOD;
                active_duration <= WALL_DURATION;
            when BRICK_TONE =>
                active_half_period <= BRICK_HALF_PERIOD;
                active_duration <= BRICK_DURATION;
            when DEATH_TONE_1 =>
                active_half_period <= DEATH_1_HALF_PERIOD;
                active_duration <= DEATH_1_DURATION;
            when DEATH_TONE_2 =>
                active_half_period <= DEATH_2_HALF_PERIOD;
                active_duration <= DEATH_2_DURATION;
            when IDLE =>
                active_half_period <= PADDLE_HALF_PERIOD;
                active_duration <= PADDLE_DURATION;
        end case;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                sound_state <= IDLE;
                ball_hit_paddle_previous <= '0';
                ball_hit_wall_previous <= '0';
                ball_hit_brick_previous <= '0';
                ball_died_previous <= '0';
                phase_counter <= 0;
                duration_counter <= 0;
                buzzer_reg <= '0';
            else
                ball_hit_paddle_previous <= ball_hit_paddle;
                ball_hit_wall_previous <= ball_hit_wall;
                ball_hit_brick_previous <= ball_hit_brick;
                ball_died_previous <= ball_died;

                case sound_state is
                    when IDLE =>
                        phase_counter <= 0;
                        duration_counter <= 0;
                        buzzer_reg <= '0';

                        if ball_died = '1' and ball_died_previous = '0' then
                            sound_state <= DEATH_TONE_1;
                        elsif ball_hit_paddle = '1' and
                              ball_hit_paddle_previous = '0' then
                            sound_state <= PADDLE_TONE;
                        elsif ball_hit_brick = '1' and
                              ball_hit_brick_previous = '0' then
                            sound_state <= BRICK_TONE;
                        elsif ball_hit_wall = '1' and
                              ball_hit_wall_previous = '0' then
                            sound_state <= WALL_TONE;
                        end if;

                    when others =>
                        if duration_counter = active_duration - 1 then
                            if sound_state = DEATH_TONE_1 then
                                sound_state <= DEATH_TONE_2;
                            else
                                sound_state <= IDLE;
                            end if;
                            duration_counter <= 0;
                            phase_counter <= 0;
                            buzzer_reg <= '0';
                        else
                            duration_counter <= duration_counter + 1;
                            if phase_counter = active_half_period - 1 then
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
