package odinships

import "core:fmt"
import "core:os"

SHIPS_COUNT :: 5
GRID_SIZE :: 10
MAX_ROUNDS :: GRID_SIZE * GRID_SIZE

Orientation :: enum {
	None,
	Vertical,
	Horizontal,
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

read_input :: proc(prompt: string, parse: proc(bytes: []byte) -> ($T, bool)) -> T {
	bytes: [256]byte
	fmt.printf(prompt)
	for {
		n, err := os.read(os.stdin, bytes[:])
		if err != nil {
			fmt.print("Input reading error. Try again: ")
			continue
		}
		res, ok := parse(bytes[:n - 1])
		if !ok {
			fmt.print("Input format error. Try again: ")
			continue
		}
		return res
	}
}

parse_loc :: proc(bytes: []byte) -> ([2]int, bool) {
	if len(bytes) != 2 || bytes[0] < 'a' || bytes[0] > 'j' || bytes[1] < '0' || bytes[1] > '9' {
		return {}, false
	}
	x := int(bytes[0] - 'a')
	y := int(bytes[1] - '0')
	return {x, y}, true
}

parse_orient :: proc(bytes: []byte) -> (Orientation, bool) {
	if len(bytes) != 1 || (bytes[0] != 'v' && bytes[0] != 'h') {
		return .None, false
	}
	return .Vertical if bytes[0] == 'v' else .Horizontal, true
}

place_fleet :: proc(player: ^Player) {
	ship_sizes := SHIP_SIZES
	fmt.printfln("Player %v: place your fleet!", player.idx)
	for class, i in ShipClass {
		if class == .None {
			continue
		}
		show_fleet(player.fleet)
		size := ship_sizes[class]
		fmt.printfln("Ship class: %v", class)
		fmt.printfln("Ship size: %v", size)
		loc := read_input("Enter ship location (e.g. b4): ", parse_loc)
		orient := read_input("Enter ship orientation (v/h): ", parse_orient)
		player.fleet[i - 1] = {class, loc, orient}
	}
}

start_round :: proc(round: int) {
	fmt.printfln("Round %v", round)
}

make_shot :: proc(player: ^Player) {
	// todo
}

get_winner :: proc(game: Game) -> (Player, bool) {
	// todo
	return {}, false
}

end :: proc(winner: Player) {
	fmt.printfln("Congratulations to player %v. You won!", winner.idx)
}

run :: proc(game: ^Game) {
	start()
	place_fleet(&game.player1)
	place_fleet(&game.player2)
	for round in 0 ..< MAX_ROUNDS {
		start_round(round)
		make_shot(&game.player1)
		make_shot(&game.player2)
		if winner, ok := get_winner(game^); ok {
			end(winner)
			break
		}
	}
}

main :: proc() {
	game := init()
	run(&game)
}
