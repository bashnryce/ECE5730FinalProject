# FPGA Brick Breaker

# Rendering Design

Nolan put your notes here.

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
- `ball_died`
- `ball_hit_wall`
- `ball_hit_paddle`
- `ball_hit_brick`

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

### Collision Detection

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


