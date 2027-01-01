package main

import rl "vendor:raylib"

import "core:fmt"
import "core:math"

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

CLOTH_SEGMENTS :: 125
CLOTH_POINTS :: CLOTH_SEGMENTS + 1


TIE_POINT_A :: 20
TIE_POINT_B :: 105

Cloth_Point :: struct {
	position: rl.Vector2,
	previous: rl.Vector2,
}

make_cloth :: proc() -> [CLOTH_POINTS]Cloth_Point {
	cloth: [CLOTH_POINTS]Cloth_Point

	for i in 0 ..< CLOTH_POINTS {
		t := f32(i) / f32(CLOTH_SEGMENTS)
		x := 250 + t * 300
		y := 180 + 240 * (1 - (2 * t - 1) * (2 * t - 1))

		cloth[i] = Cloth_Point {
			position = rl.Vector2{x, y},
			previous = rl.Vector2{x, y},
		}
	}

	return cloth
}

update_cloth :: proc(cloth: ^[CLOTH_POINTS]Cloth_Point, dt: f32) {
	gravity: f32 = 900
	rest_length: f32 = 5.5

	for i in 1 ..< CLOTH_SEGMENTS {
		point := &cloth[i]

		old_position := point.position

		velocity_x := (point.position.x - point.previous.x) * 0.99
		velocity_y := (point.position.y - point.previous.y) * 0.99

		point.position.x += velocity_x
		point.position.y += velocity_y + gravity * dt * dt
		point.previous = old_position
	}

	for _ in 0 ..< 8 {
		cloth[0].position = rl.Vector2{250, 180}
		cloth[CLOTH_SEGMENTS].position = rl.Vector2{550, 180}
		for i in 0 ..< CLOTH_SEGMENTS {
			a := &cloth[i]
			b := &cloth[i + 1]

			dx := b.position.x - a.position.x
			dy := b.position.y - a.position.y
			distance := math.sqrt(dx * dx + dy * dy)

			if distance > 0 {
				difference := (distance - rest_length) / distance
				correction_x := dx * difference
				correction_y := dy * difference

				if i == 0 {
					b.position.x -= correction_x
					b.position.y -= correction_y
				} else if i + 1 == CLOTH_SEGMENTS {
					a.position.x += correction_x
					a.position.y += correction_y
				} else {
					a.position.x += correction_x * 0.5
					a.position.y += correction_y * 0.5
					b.position.x -= correction_x * 0.5
					b.position.y -= correction_y * 0.5
				}
			}
		}
	}
}

collide_ball_with_cloth :: proc(ball: ^Ball, cloth: ^[CLOTH_POINTS]Cloth_Point) {
	for i in 0 ..< CLOTH_SEGMENTS {
		a := cloth[i].position
		b := cloth[i + 1].position

		sx := b.x - a.x
		sy := b.y - a.y
		length_sq := sx * sx + sy * sy

		if length_sq == 0 {
			continue
		}

		t := ((ball.position.x - a.x) * sx + (ball.position.y - a.y) * sy) / length_sq
		t = math.max(0, math.min(1, t))

		closest_x := a.x + t * sx
		closest_y := a.y + t * sy
		dx := ball.position.x - closest_x
		dy := ball.position.y - closest_y
		distance := math.sqrt(dx * dx + dy * dy)

		if distance < ball.radius {
			nx, ny: f32
			if distance > 0 {
				nx = dx / distance
				ny = dy / distance
			} else {
				nx = 0
				ny = -1
			}

			overlap := ball.radius - distance
			ball.position.x += nx * overlap
			ball.position.y += ny * overlap


			press := overlap * 0.35
			cloth[i].position.y += press
			cloth[i + 1].position.y += press

			speed_into_cloth := ball.velocity.x * nx + ball.velocity.y * ny
			if speed_into_cloth < 0 {
				ball.velocity.x -= 1.6 * speed_into_cloth * nx
				ball.velocity.y -= 1.6 * speed_into_cloth * ny
			}
		}
	}
}

main :: proc() {
	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, WINDOW_TITLE)
	rl.SetTargetFPS(WINDOW_FPS)

	gravity: f32 = 900


	balls := [2]Ball {
		{
			position = rl.Vector2{400, 255},
			velocity = rl.Vector2{0, 0},
			radius = 45,
			color = rl.RAYWHITE,
		},
		{
			position = rl.Vector2{410, 255},
			velocity = rl.Vector2{0, 0},
			radius = 45,
			color = rl.RAYWHITE,
		},
	}


	selected: int = -1
	cloth := make_cloth()
	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()
		mouse := rl.GetMousePosition()

		if rl.IsMouseButtonPressed(rl.MouseButton.LEFT) {
			selected = -1

			for i in 0 ..< len(balls) {
				if rl.CheckCollisionPointCircle(mouse, balls[i].position, balls[i].radius) {
					selected = i
					break
				}
			}
		}

		if selected >= 0 && rl.IsMouseButtonDown(rl.MouseButton.LEFT) {
			balls[selected].position = mouse
			balls[selected].velocity = rl.Vector2{0, 0}
		}

		if rl.IsMouseButtonReleased(rl.MouseButton.LEFT) {
			selected = -1
		}

		for i in 0 ..< len(balls) {
			if i == selected {
				continue
			}
			ball := &balls[i]

			ball.velocity.y += gravity * dt
			ball.position.y += ball.velocity.y * dt

			floor_y: f32 = f32(WINDOW_HEIGHT) - ball.radius
			if ball.position.y > floor_y {
				ball.position.y = floor_y
				ball.velocity.y *= -0.8
			}
		}

		update_cloth(&cloth, dt)

		for i in 0 ..< len(balls) {
			collide_ball_with_cloth(&balls[i], &cloth)
		}

		rl.BeginDrawing()
		rl.ClearBackground({0, 0, 0, 255})

		for ball in balls {
			rl.DrawCircleV(ball.position, ball.radius, ball.color)
		}

		for i in 0 ..< len(balls) {
			for j in i + 1 ..< len(balls) {
				a := &balls[i]
				b := &balls[j]

				if rl.CheckCollisionCircles(a.position, a.radius, b.position, b.radius) {
					dx := b.position.x - a.position.x
					dy := b.position.y - a.position.y
					distance := math.sqrt(dx * dx + dy * dy)

					nx, ny: f32
					if distance > 0 {
						nx = dx / distance
						ny = dy / distance
					} else {
						nx = 1
						ny = 0
					}

					overlap := a.radius + b.radius - distance
					a.position.x -= nx * overlap * 0.5
					a.position.y -= ny * overlap * 0.5
					b.position.x += nx * overlap * 0.5
					b.position.y += ny * overlap * 0.5

					relative_x := b.velocity.x - a.velocity.x
					relative_y := b.velocity.y - a.velocity.y
					approach_speed := relative_x * nx + relative_y * ny

					if approach_speed < 0 {
						restitution: f32 = 0.8
						impulse := -(1 + restitution) * approach_speed * 0.5

						a.velocity.x -= impulse * nx
						a.velocity.y -= impulse * ny
						b.velocity.x += impulse * nx
						b.velocity.y += impulse * ny
					}
				}
			}
		}

		for i in 0 ..< CLOTH_SEGMENTS {
			rl.DrawLineV(cloth[i].position, cloth[i + 1].position, rl.DARKGRAY)
		}

		update_cloth(&cloth, dt)

		for i in 0 ..< len(balls) {
			collide_ball_with_cloth(&balls[i], &cloth)
		}
		rl.EndDrawing()
	}

	rl.CloseWindow()
}
