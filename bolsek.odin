package main

import rl "vendor:raylib"

import "core:fmt"

// window
WINDOW_WIDTH :: 900
WINDOW_HEIGHT :: 600
WINDOW_TITLE :: "Bolsek"
WINDOW_FPS :: 60


Ball :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	radius:   f32,
	color:    rl.Color,
}

main :: proc() {
	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, WINDOW_TITLE)
	rl.SetTargetFPS(WINDOW_FPS)

	gravity: f32 = 900

	balls := [2]Ball {
		{
			position = rl.Vector2{400, 255},
			velocity = rl.Vector2{0, 0},
			radius = 50,
			color = rl.RAYWHITE,
		},
		{
			position = rl.Vector2{500, 255},
			velocity = rl.Vector2{0, 0},
			radius = 50,
			color = rl.RAYWHITE,
		},
	}


	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()

		for i in 0 ..< len(balls) {
			ball := &balls[i]

			ball.velocity.y += gravity * dt
			ball.position.y += ball.velocity.y * dt

			floor_y: f32 = f32(WINDOW_HEIGHT) - ball.radius
			if ball.position.y > floor_y {
				ball.position.y = floor_y
				ball.velocity.y *= -0.8
			}
		}

		rl.BeginDrawing()
		rl.ClearBackground({0, 0, 0, 255})

		for ball in balls {
			rl.DrawCircleV(ball.position, ball.radius, ball.color)
		}
		rl.EndDrawing()
	}

	rl.CloseWindow()
}
