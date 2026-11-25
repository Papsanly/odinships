package odinships

import "core:fmt"
import "core:os"

SHIPS_COUNT :: 5
GRID_SIZE :: 10
MAX_ROUNDS :: GRID_SIZE * GRID_SIZE

Orientation :: enum {
	None,
	Vertical,
	Horizonal,
}

ShipClass :: enum {
	None,
	Carrier,
	Battleship,
	Submarine,
	Destroyer,
	PatrolBoat,
}

SHIP_SIZES: [ShipClass]int : {
	.None = 0,
	.PatrolBoat = 2,
	.Submarine = 3,
	.Destroyer = 3,
	.Battleship = 4,
	.Carrier = 5,
}

Ship :: struct {
	class:  ShipClass,
	loc:    [2]int,
	orient: Orientation,
}

Fleet :: [SHIPS_COUNT]Ship

Player :: struct {
	idx:   int,
	fleet: Fleet,
	shots: [dynamic; MAX_ROUNDS][2]int,
}

Game :: struct {
	player1: Player,
	player2: Player,
}

init :: proc() -> Game {
	return {player1 = {idx = 1}, player2 = {idx = 2}}
}

start :: proc() {
	fmt.println("Welcome to odinships - a battleships terminal game")
}

show_fleet :: proc(fleet: Fleet) {
	// todo
}

read_loc :: proc() -> [2]int {
	bytes: [256]byte
	for {
		n, err := os.read(os.stdin, bytes[:])
		if err != nil {
			fmt.print("Input reading error. Try again: ")
			continue
		}
		if n != 3 || bytes[0] < 'a' || bytes[0] > 'j' || bytes[1] < '0' || bytes[1] > '9' {
			fmt.print("Input format error. Correct format example: a0. Try again: ")
			continue
		}
		x := int(bytes[0] - 'a')
		y := int(bytes[1] - '0')
		return {x, y}
	}
}

place_fleet :: proc(player: ^Player) {
	fmt.printfln("Player %v: Place your fleet!", player.idx)
	for size, class in SHIP_SIZES {
		if class == .None {
			continue
		}
		show_fleet(player.fleet)
		fmt.printf("Enter location for %s (size %v): ", class, size)
		loc := read_loc()
		// todo
	}
}

start_round :: proc(round: int) {
	// todo
}

make_shot :: proc(player: ^Player) {
	// todo
}

get_winner :: proc(game: Game) -> Maybe(Player) {
	// todo
}

end :: proc(winner: Player) {
	// todo
}

run :: proc(game: ^Game) {
	start()
	place_fleet(&game.player1)
	place_fleet(&game.player2)
	for round in 0 ..< MAX_ROUNDS {
		start_round(round)
		make_shot(&game.player1)
		make_shot(&game.player2)
		if winner, ok := get_winner(game^).?; ok {
			end(winner)
			break
		}
	}
}

main :: proc() {
	game := init()
	run(&game)
}
