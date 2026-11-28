package odinships

import "core:fmt"
import "core:os"
import "core:slice"

GRID_SIZE :: 10
MAX_ROUNDS :: GRID_SIZE * GRID_SIZE
FLEETS_PADDING :: 5
MAX_SHIP_SIZE :: 5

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

SHIP_SIZES: [ShipClass]int : {
	.PatrolBoat = 2,
	.Submarine = 3,
	.Destroyer = 3,
	.Battleship = 4,
	.Carrier = MAX_SHIP_SIZE,
}

SHIP_RUNES: [ShipClass]rune : {
	.PatrolBoat = 'P',
	.Submarine = 'S',
	.Destroyer = 'D',
	.Battleship = 'B',
	.Carrier = 'C',
}

Cell :: [2]int

Ship :: struct {
	placed: bool,
	class:  ShipClass,
	cell:   Cell,
	orient: Orientation,
}

Fleet :: [ShipClass]Ship

Player :: struct {
	idx:   int,
	fleet: Fleet,
	shots: [dynamic; MAX_ROUNDS]Cell,
}

Game :: struct {
	player1: Player,
	player2: Player,
}

stdin_buff: [256]byte

cls :: proc() {
	fmt.print("\x1b[2J\x1b[H")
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
	cls()
	fmt.println("Welcome to odinships - a battleships terminal game!")
}

ship_at :: proc(fleet: Fleet, cell: Cell) -> (Ship, bool) {
	for ship in fleet {
		if !ship.placed do continue
		dx := cell.x - ship.cell.x
		dy := cell.y - ship.cell.y
		size := ship_size(ship)
		if (ship.orient == .Vertical && dx == 0 && dy >= 0 && dy < size) ||
		   (ship.orient == .Horizontal && dy == 0 && dx >= 0 && dx < size) {
			return ship, true
		}
	}
	return {}, false
}

cell_shot :: proc(shots: []Cell, cell: Cell) -> bool {
	return slice.contains(shots, cell)
}

ship_sunk :: proc(ship: Ship, shots: []Cell) -> bool {
	cells := ship_cells(ship)
	for cell in cells {
		if !cell_shot(shots, cell) {
			return false
		}
	}
	return true
}

cell_rune :: proc(shooter: Player, opponent: ^Player, cell: Cell, reveal_ships: bool) -> rune {
	ship_runes := SHIP_RUNES
	shots := opponent.shots[:]
	ship, occupied := ship_at(shooter.fleet, cell)
	already_shot := cell_shot(shots, cell)
	if !occupied && already_shot do return 'o'
	if !occupied do return ' '
	if !already_shot && reveal_ships do return ship_runes[ship.class]
	if !already_shot do return ' '
	if ship_sunk(ship, shots) do return '#'
	return 'X'
}

print_column_labels :: proc() {
	fmt.print("  ")
	for i in 0 ..< GRID_SIZE {
		fmt.printf("  %v ", 'a' + rune(i))
	}
	fmt.print(" ")
}

print_hline :: proc() {
	fmt.print("  ")
	for _ in 0 ..< 4 * GRID_SIZE + 1 {
		fmt.print("-")
	}
}

print_titles :: proc() {
	s1 := "You"
	s2 := "Opponent"
	for _ in 0 ..< 2 * GRID_SIZE + 2 - len(s1) / 2 {
		fmt.print(" ")
	}
	fmt.print(s1)
	for _ in 0 ..< 4 * GRID_SIZE + 2 - len(s1) / 2 - len(s2) / 2 + FLEETS_PADDING {
		fmt.print(" ")
	}
	fmt.println(s2)
}

print_fleets_padding :: proc() {
	for _ in 0 ..< FLEETS_PADDING {
		fmt.print(" ")
	}
}

print_fleet_row :: proc(shooter: Player, opponent: ^Player, y: int, reveal_ships: bool) {
	fmt.printf("%v ", y)
	for x in 0 ..< GRID_SIZE {
		fmt.printf("| %v ", cell_rune(shooter, opponent, {x, y}, reveal_ships))
	}
	fmt.print("|")
}

print_fleet :: proc(shooter: ^Player, opponent: ^Player, show_opponent := false) {
	if show_opponent {
		print_titles()
	}
	print_column_labels()
	if show_opponent {
		print_fleets_padding()
		print_column_labels()
	}
	fmt.println()
	print_hline()
	if show_opponent {
		print_fleets_padding()
		print_hline()
	}
	fmt.println()
	for y in 0 ..< GRID_SIZE {
		print_fleet_row(shooter^, opponent, y, reveal_ships = true)
		if show_opponent {
			print_fleets_padding()
			print_fleet_row(opponent^, shooter, y, reveal_ships = false)
		}
		fmt.println()
		print_hline()
		if show_opponent {
			print_fleets_padding()
			print_hline()
		}
		fmt.println()
	}
}

read_input :: proc(prompt: string, parse: proc(bytes: []byte) -> ($T, bool)) -> T {
	fmt.printf(prompt)
	for {
		n, err := os.read(os.stdin, stdin_buff[:])
		if err != nil {
			fmt.print("Input reading error. Try again: ")
			continue
		}
		res, ok := parse(stdin_buff[:n - 1])
		if !ok {
			fmt.print("Invalid format. Try again: ")
			continue
		}
		return res
	}
}

parse_cell :: proc(bytes: []byte) -> (Cell, bool) {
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

ship_cells :: proc(ship: Ship) -> [dynamic; MAX_SHIP_SIZE]Cell {
	res: [dynamic; MAX_SHIP_SIZE]Cell
	for i in 0 ..< ship_size(ship) {
		cell: Cell
		if ship.orient == .Vertical {
			cell = {ship.cell.x, ship.cell.y + i}
		} else {
			cell = {ship.cell.x + i, ship.cell.y}
		}
		append(&res, cell)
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

can_place_ship :: proc(ship: Ship, fleet: Fleet) -> bool {
	size := ship_size(ship)
	if (ship.orient == .Vertical && ship.cell.y + size > GRID_SIZE) ||
	   (ship.orient == .Horizontal && ship.cell.x + size > GRID_SIZE) {
		return false
	}
	cells := ship_cells(ship)
	for other in fleet {
		if !other.placed do continue
		other_cells := ship_cells(other)
		if has_common_element(cells[:], other_cells[:]) do return false
	}
	return true
}

place_fleet :: proc(shooter: ^Player, opponent: ^Player) {
	for &ship, class in shooter.fleet {
		print_fleet(shooter, opponent)
		size := ship_size(class)
		fmt.printfln("Player %v: place your fleet!", shooter.idx)
		fmt.printfln("Ship class: %v", class)
		fmt.printfln("Ship size: %v", size)
		for {
			cell := read_input("Enter ship location (e.g. b4): ", parse_cell)
			orient := read_input("Enter ship orientation (v/h): ", parse_orient)
			new_ship := Ship{true, class, cell, orient}
			if !can_place_ship(new_ship, shooter.fleet) {
				fmt.println("Invalid location. Try again.")
				continue
			}
			ship = new_ship
			break
		}
		cls()
	}
	fmt.printfln("Player %v fleet:", shooter.idx)
	print_fleet(shooter, opponent)
}

handoff :: proc() {
	fmt.println("Press enter to hand over to the next player")
	os.read(os.stdin, stdin_buff[:])
	cls()
	fmt.println("Press enter to start your turn")
	os.read(os.stdin, stdin_buff[:])
	cls()
}

make_shot :: proc(shooter: ^Player, opponent: ^Player) {
	print_fleet(shooter, opponent, show_opponent = true)
	fmt.printfln("Player %v: make your shot!", shooter.idx)
	for {
		cell := read_input("Enter shot location (e.g. b4): ", parse_cell)
		if slice.contains(shooter.shots[:], cell) {
			fmt.println("You've already shot there. Try again.")
			continue
		}
		append(&shooter.shots, cell)
		break
	}
	cls()
	print_fleet(shooter, opponent, show_opponent = true)
}

is_winner :: proc(shooter: ^Player, opponent: Player) -> bool {
	for ship in opponent.fleet {
		if !ship_sunk(ship, shooter.shots[:]) {
			return false
		}
	}
	return true
}

end :: proc(winner: Player) {
	fmt.printfln("Congratulations to player %v. You won!", winner.idx)
}

run :: proc(game: ^Game) {
	start()
	shooter, opponent := &game.player1, &game.player2
	place_fleet(shooter, opponent)
	handoff()
	place_fleet(opponent, shooter)
	handoff()
	for {
		make_shot(shooter, opponent)
		if is_winner(shooter, opponent^) {
			end(shooter^)
			break
		}
		shooter, opponent = opponent, shooter
		handoff()
	}
}

main :: proc() {
	game := init()
	run(&game)
}
