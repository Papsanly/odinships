package odinships

import "core:fmt"
import "core:os"

GRID_SIZE :: 10
MAX_ROUNDS :: GRID_SIZE * GRID_SIZE

Orientation :: enum {
	Vertical = 1,
	Horizontal,
}

ShipClass :: enum {
	Carrier = 1,
	Battleship,
	Submarine,
	Destroyer,
	PatrolBoat,
}

MAX_SHIP_SIZE :: 5

SHIP_SIZES: [ShipClass]int : {
	.PatrolBoat = 2,
	.Submarine = 3,
	.Destroyer = 3,
	.Battleship = 4,
	.Carrier = MAX_SHIP_SIZE,
}

SHIP_CHARS: [ShipClass]rune : {
	.PatrolBoat = 'P',
	.Submarine = 'S',
	.Destroyer = 'D',
	.Battleship = 'B',
	.Carrier = 'C',
}

Ship :: struct {
	placed: bool,
	class:  ShipClass,
	loc:    [2]int,
	orient: Orientation,
}

Fleet :: [ShipClass]Ship

Player :: struct {
	idx:   int,
	fleet: Fleet,
	shots: [dynamic; MAX_ROUNDS][2]int,
}

Game :: struct {
	player1: Player,
	player2: Player,
}

ship_size_from_ship :: proc(ship: Ship) -> int {
	ship_sizes := SHIP_SIZES
	return ship_sizes[ship.class]
}

ship_size_from_class :: proc(class: ShipClass) -> int {
	ship_sizes := SHIP_SIZES
	return ship_sizes[class]
}

ship_size :: proc {
	ship_size_from_class,
	ship_size_from_ship,
}

init :: proc() -> Game {
	return {player1 = {idx = 1}, player2 = {idx = 2}}
}

start :: proc() {
	fmt.println("Welcome to odinships - a battleships terminal game")
}

print_hline :: proc(show_labels := false) {
	if show_labels {
		fmt.print("  ")
		for i in 0 ..< GRID_SIZE {
			fmt.printf("  %v ", 'a' + rune(i))
		}
		fmt.println()
	}
	fmt.print("  ")
	for _ in 0 ..< 4 * GRID_SIZE + 1 {
		fmt.print("-")
	}
	fmt.println()
}

ship_at :: proc(fleet: Fleet, loc: [2]int) -> (Ship, bool) {
	for ship in fleet {
		if !ship.placed do continue
		dx := loc.x - ship.loc.x
		dy := loc.y - ship.loc.y
		size := ship_size(ship)
		if (ship.orient == .Vertical && dx == 0 && dy >= 0 && dy < size) ||
		   (ship.orient == .Horizontal && dy == 0 && dx >= 0 && dx < size) {
			return ship, true
		}
	}
	return {}, false
}

// todo: support rendering of shot cells
show_fleet :: proc(fleet: Fleet) {
	ship_chars := SHIP_CHARS
	print_hline(show_labels = true)
	for y in 0 ..< GRID_SIZE {
		fmt.printf("%v ", y)
		for x in 0 ..< GRID_SIZE {
			ship, occupied := ship_at(fleet, {x, y})
			char := ship_chars[ship.class] if occupied else ' '
			fmt.printf("| %v ", char)
		}
		fmt.print("|\n")
		print_hline()
	}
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
		return nil, false
	}
	return .Vertical if bytes[0] == 'v' else .Horizontal, true
}

ship_cells :: proc(ship: Ship) -> [dynamic; MAX_SHIP_SIZE][2]int {
	res: [dynamic; MAX_SHIP_SIZE][2]int
	for i in 0 ..< ship_size(ship) {
		loc: [2]int
		if ship.orient == .Vertical {
			loc = {ship.loc.x, ship.loc.y + i}
		} else {
			loc = {ship.loc.x + i, ship.loc.y}
		}
		append(&res, loc)
	}
	return res
}

has_common_element :: proc(array1: []$T, array2: []T) -> bool {
	for item1 in array1 {
		for item2 in array2 {
			if item1 == item2 do return true
		}
	}
	return false
}

ship_intersects :: proc(ship: Ship, fleet: Fleet) -> bool {
	size := ship_size(ship)
	if (ship.orient == .Vertical && ship.loc.y + size > GRID_SIZE) ||
	   (ship.orient == .Horizontal && ship.loc.x + size > GRID_SIZE) {
		return true
	}
	cells := ship_cells(ship)
	for other in fleet {
		if !other.placed do continue
		other_cells := ship_cells(other)
		if has_common_element(cells[:], other_cells[:]) do return true
	}
	return false
}

place_fleet :: proc(player: ^Player) {
	fmt.printfln("Player %v: place your fleet!", player.idx)
	for &ship, class in player.fleet {
		show_fleet(player.fleet)
		size := ship_size(class)
		fmt.printfln("Ship class: %v\nShip size: %v", class, size)
		for {
			loc := read_input("Enter ship location (e.g. b4): ", parse_loc)
			orient := read_input("Enter ship orientation (v/h): ", parse_orient)
			new_ship := Ship{true, class, loc, orient}
			if ship_intersects(new_ship, player.fleet) {
				fmt.println("Invalid location. Try again.")
				continue
			}
			ship = new_ship
			break
		}
	}
	fmt.printfln("Player %v fleet:", player.idx)
	show_fleet(player.fleet)
}

make_shot :: proc(shooter: ^Player, opponent: ^Player) {
	// todo
}

is_winner :: proc(shooter: Player, opponent: Player) -> bool {
	// todo
	return false
}

end :: proc(winner: Player) {
	fmt.printfln("Congratulations to player %v. You won!", winner.idx)
}

run :: proc(game: ^Game) {
	start()
	place_fleet(&game.player1)
	place_fleet(&game.player2)
	shooter, opponent := &game.player1, &game.player2
	for {
		make_shot(shooter, opponent)
		if is_winner(shooter^, opponent^) {
			end(shooter^)
			break
		}
		shooter, opponent = opponent, shooter
	}
}

main :: proc() {
	game := init()
	run(&game)
}
