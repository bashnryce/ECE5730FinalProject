# FPGA Brick Breaker

# Rendering Design

## VGA Output

The `vga_renderer` module generates a 640 × 480 VGA image using a 25 MHz pixel clock from the 50 MHz board clock. It counts through 800 pixels per line and 525 lines per frame; horizontal and vertical sync are active low. The visible image starts at horizontal count 144 and vertical count 35.

## Brick Field

The `brick_types_pkg.vhd` package defines the brick grid and shared state type. The grid has 30 rows and 80 columns of 8 × 8 px half-bricks, covering the upper 240 px of the display. Each state bit is 1 when its half brick is active and 0 when it has been cleared. Two adjacent half-bricks form a 16 × 8 px brick.

The `brick_state.vhd` module stores the current grid. An active-high `rst` restores the initial layout, which currently has all half-bricks active. A `clear_valid` request clears the half-brick at `clear_row` and `clear_half_col`.

The renderer receives the current grid as `brick_state`. It maps each visible pixel to its 8 × 8 px half brick, draws active brick pixels red, and leaves cleared bricks and the background black. One-pixel white-colored mortar lines separate the bricks, and their vertical alignment shifts by 8 px on alternating rows to create the staggered pattern.


The `vga_renderer` module generates a 640 × 480 VGA image using a 25 MHz pixel clock from the 50 MHz board clock. It counts through 800 pixels per line and 525 lines per frame; horizontal and vertical sync are active low. The visible image starts at horizontal count 144 and vertical count 35.


## Brick Field

The `brick_types_pkg.vhd` package defines the brick grid and shared state type. The grid has 30 rows and 80 columns of 8 × 8 px half-bricks, covering the upper 240 px of the display. Each state bit is 1 when its half brick is active and 0 when it has been cleared. Two adjacent half-bricks form a 16 × 8 px brick.

The `brick_state.vhd` module stores the current grid. An active-high `rst` restores the initial layout, which currently has all half-bricks active. A `clear_valid` request clears the half-brick at `clear_row` and `clear_half_col`.

The renderer receives the current grid as `brick_state`. It maps each visible pixel to its 8 × 8 px half brick, draws active brick pixels red, and leaves cleared bricks and the background black. One-pixel white-colored mortar lines separate the bricks, and their vertical alignment shifts by 8 px on alternating rows to create the staggered pattern.


# Game Logic Design

## General Design considerations and assumptions

1. All coordinates will be for the top left corner of the object, as centers are not well defined for objects that are even pixels wide or long.
   1. This includes the screen itself, pixel (0,0) shall be the top left corner of the screen.
2. game tick pulses will be 1 clk cycle high on the 50MHz clock and output at a rate matching the screen refresh (60Hz).
3. For module notes please use a header in the .vhd file to detail usage and assumptions. Example from ball.vhd below
```
------------------------------------------------------
-- USAGE:   
--          to input a new velocity command set the values and strobe vel_valid_i
--          rst - sets the ball back to starting position and velocity
--          enable - allows the ball to update or not
--          update - the game tick strobe, assuming here that it is just one clk tick
-- ASSUMPTION: 
--          update input is the game tick which is only high for one clock tick, goes high for one clk at 60Hz
------------------------------------------------------
```

## 1. Project Requirements

### Game Components
- **Ball:** 10 × 10 px
- **Paddle:** 40 × 5 px
- **Bricks:** 16 × 8 px, with mortar (two 8 × 8 px half-bricks)
- **Brick ROM:** Stores the initial brick layout.
- **Reset Button:** Resets the game state.
- **New Ball Button:** Launches a new ball.
  - Player starts with 5 balls.
  - When all 5 balls are lost, the game ends.
  - No dedicated game-over screen is required.

### Sound Effects
Four unique sound effects:
1. Ball hits paddle.
2. Ball hits wall or ceiling.
3. Brick breaks.
4. Ball dies.

---

## 2. Module Architecture

### Ball Module

Updates the ball's position and maintains its current velocity.

**Inputs**
- `clk` – System clock.
- `enable` – Allows the ball to move. (used to disable movement on game reset and no new ball pushed)
- `rst` – Resets ball to its starting position and velocity (new ball button)
- `velocity_update` – New XY velocity from the Collision Manager. 

**Outputs**
- `position` – Ball position (XY coordinates of the upper left corner of the ball).
- `current_velocity` – Current XY velocity.

### Paddle Module

Converts the ADC pot value to a pixel position

**Inputs**
- `clk` – System clock.
- `rst` – Reset signal, sets paddle to middle of screen
- `position` – New paddle position, input from potentiometer

**Outputs**
- `position` – Current paddle position.

### Brick ROM Module

Stores the initial brick layout as an 80 × 30-bit 2D array representing the half-brick states. Each half-brick is 8 × 8 px.

**Inputs**
- `clk` – System clock.
- `rst` – Reset signal, set all bricks as active
- `ROM request` – Request to output the current state

**Outputs**
- `brick_state` – 2D array containing the current brick states.

### Collision Manager Module

Handles all collision detection and response. Takes the current game state and calculates changes to the brick array and ball velocity.

**Inputs**
- `clk` – System clock.
- `rst` – Reset signal.
- `ball_position` – Current ball position.
- `ball_velocity` – Current ball velocity.
- `paddle_position` – Current paddle position.
- `brick_state` – Current brick state array.

**Outputs**
- `brick_state` – Updated brick state array.
- `ball_velocity` – Updated ball velocity after rebounds.
- `ball_died` – Indicates that the ball has been lost. 
- `ball_hit_wall` – Indicates collision with a wall or ceiling.
- `ball_hit_paddle` – Indicates collision with the paddle.
- `ball_hit_brick` – Indicates collision with a brick.

### Sound Effects Module

Generates the appropriate sound using a PWM output connected to a buzzer.

**Inputs**
- `clk` – System clock (50 MHz)
- `rst` – Active-high reset
- `ball_died` – Rising edge starts the ball-lost sound.
- `ball_hit_wall` – Indicates collision with a wall or ceiling.
- `ball_hit_paddle` – Indicates collision with the paddle.
- `ball_hit_brick` – Indicates collision with a brick.

**Outputs**
- `buzzer_pwm` – PWM signal to the buzzer.

### Top-Level Game State Machine

Manages the overall game state, including the number of remaining balls, launching new balls, and resetting the game.

**Inputs**
- `clk` – System clock.
- `rst` – Reset button.
- `new_ball_button` – Player request to launch a new ball.
- `ball_died` – Signal from the Collision Manager.

**Outputs**
- `ball_rst` – Resets the ball to its starting position and velocity.
- `ball_enable` – Enables or disables ball movement.

---

## 3. Collision Manager Design

The Collision Manager is responsible for determining whether a collision will occur during the next time step and calculating the appropriate response.

### NEW design

The paddle collision should count if it pass the top y level of pixels for the paddle ~460 y and if it is between the bounds of the ends in x. This avoids any phasing through of the ball because of the 5px width of the paddle and 8px travel distance of the ball.

Psuedocode 
  Walk the next time step in the x direction, if it collides with a brick reflect the x velocity
  Next walk the y time step from the end of the x time step, if it collides reflect the y velocity 
  Remove any bricks that overlapped in the collision.
  ```
  process(clk)

    if risingedge(clk) then
      next_x = ball posx + velx
     
      
      -- check left and right for x collisions
      for pixel in posy to posy + 10 -- check the left line of the ball starting at top left and going down the side for the current y level with x time step
       
        --if pixel is ontop of a brick pixel remove the brick and reflect x and break
        horline = pixel mod 8 -- gives you the horizontal row you should be in
        vertline = nextx mod 8 
        if brick_state(horline,vertline) = '1' then
          velx <= -velx
          brick_state(horline,vertline) <= '0';
          brick_sound_out <= '1'
          break loop;
        end if;
      end loop;

      -- do this for the  right line of the ball, just do the same but with next_x+10 

      -- now enact the y time step and check the top and bottom (this is additive on the x time step)
       next_y = ball posy + vely
      -- top line check
      for x_pixel in next_x to next_x +10 
        horline = next_y mod 8
        vertline = pixel mod 8
        if brick_state(horline,vertline) = '1' then
        vely <= -vely
        brick_state(horline, vertline) <= '0'
        brick_sound_out <= '1'
        break
      end loop;

      -- do the same for the bottom line 

      --Now check paddle collisions 
      if next_x >= paddle posx and next_x <= paddleposx + 40 then -- check left bound and right bound 
        if next_y <= top of paddle (~460) then
          -- collision occurs now check where
          ball_hit_paddle_sound <= '1';
          x_diff = next_x - paddlex;
          case x_diff
            when x_diff < 5 
              velocity = -7,4
            when x_diff < 15
              velocity = -4,7
            ...
          end case
        end if;
      end if;

      --Now check wall and roof collisions 
      --left wall and right wall
      if next_x <= 0 then
        velx <= -velx
        wall sound
      if next_x >= 630
        velx <= -velx
        wall sound
        
      -- roof collision
      if next_y < 0
        vely <= -vely
        wall sound

    -- Check floor collision
      if next_y > 470 and not ( next_x >= paddle posx and next_x <= paddleposx + 40) then if low to hit floor and not on the paddle x pos
        output die sound
        output ball disable (stop moving, statemachine will reset on new ball button press)
        
      
        
    end if;
  ```
  

### OLD Design Collision Detection

1. **Predict the next position**
   - Calculate where the ball will be during the next time step using its current position and velocity.

2. **Determine whether a collision occurs**
   - Check whether the ball intersects a wall, paddle, or brick.

3. **Determine the collision direction**
   - Identify which side or corner of the ball collided with the object.
   - Vertical surface collision: invert X velocity.
   - Horizontal surface collision: invert Y velocity.

4. **Update brick states**
   - Check the relevant ball corners against the brick array.
   - Delete any bricks that have been hit.

5. **Update ball velocity**
   - Calculate the appropriate rebound velocity.
   - For paddle collisions, determine the rebound angle based on the ball's position relative to the paddle's center.

6. **Generate collision events**
   - Assert the appropriate collision signals for the Sound Effects module.
   - Assert `ball_died` if the ball passes the bottom boundary.

### Pixel Ray-Tracing Approach

Use the ball's corners to simplify collision detection.

- **Active corner:** The corner in the direction of travel. Use this corner to detect the primary collision and determine the rebound direction.
- **Side corners:** Check these for collisions with nearby bricks that may need to be deleted.

The active corner determines whether the ball hit a vertical or horizontal surface. Side-corner checks allow the ball to break adjacent bricks.

### Velocity Constraints

Ball velocity components must be whole numbers. The magnitude of the velocity vector should remain approximately 8 pixels per time step.

---

## 4. Possible Ball Velocities

The following velocity combinations provide approximately constant speed. (based off a pixel circle of radius 8)

| X Velocity | Y Velocity |
|:---:|:---:|
| 8 | 0 |
| 8 | 1 |
| 8 | 2 |
| 7 | 3 |
| 7 | 4 |
| 6 | 5 |
| 5 | 6 |
| 4 | 7 |
| 3 | 7 |
| 2 | 8 |
| 1 | 8 |
| 0 | 8 |

These values represent the positive quadrant. Negative values can be used to represent the other directions.

---

## 5. Paddle Rebound Zones

Divide the paddle into zones to determine the ball's rebound angle based on the horizontal position of the collision.

- The center zone produces a vertical rebound.
- Zones farther from the center produce progressively more horizontal rebound angles.
- The selected rebound velocity must come from the predefined velocity table.
- Start with zones of pixels left to right of paddle of 0-5 pixels with velocity xy = (-7,4) then 5-15 (-4,7) 15-25 (0,8) 25-35 (4,7) 35-40 (7,4)


