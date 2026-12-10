// todo: support persistance

package odinships

import "core:fmt"
import "core:os"
import "core:slice"

GRID_SIZE :: 10
MAX_ROUNDS :: GRID_SIZE * GRID_SIZE
PADDING :: 5
MAX_SHIP_SIZE :: 5

@(rodata)
ship_sizes: [Ship_Class]int = {
	.PatrolBoat = 2,
	.Submarine  = 3,
	.Destroyer  = 3,
	.Battleship = 4,
	.Carrier    = MAX_SHIP_SIZE,
}

@(rodata)
ship_runes: [Ship_Class]rune = {
	.PatrolBoat = 'P',
	.Submarine  = 'S',
	.Destroyer  = 'D',
	.Battleship = 'B',
	.Carrier    = 'C',
}

Orientation :: enum {
	Vertical = 1,
	Horizontal,
}

Ship_Class :: enum {
	Carrier = 1,
	Battleship,
	Submarine,
	Destroyer,
	PatrolBoat,
}

Cell :: [2]int

Grid :: [GRID_SIZE][GRID_SIZE]rune

Ship :: struct {
	placed: bool,
	class:  Ship_Class,
	cell:   Cell,
	orient: Orientation,
}

Fleet :: [Ship_Class]Ship

Player :: struct {
	idx:   int,
	fleet: Fleet,
	shots: [dynamic; MAX_ROUNDS]Cell,
}

Game :: struct {
	player1: Player,
	player2: Player,
}

cls :: proc() {
	fmt.print("\x1b[2J\x1b[H")
}

init :: proc() -> Game {
	return {player1 = {idx = 1}, player2 = {idx = 2}}
}

wait_for_input :: proc() {
	buffer: [256]byte
	os.read(os.stdin, buffer[:])
}

start :: proc() {
	cls()
	fmt.println("Welcome to odinships - a battleships terminal game!")
	fmt.println("Press enter to start")
	wait_for_input()
	cls()
}

ship_at :: proc(fleet: Fleet, cell: Cell) -> (Ship, bool) {
	for ship in fleet {
		if !ship.placed do continue
		dx := cell.x - ship.cell.x
		dy := cell.y - ship.cell.y
		size := ship_sizes[ship.class]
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
	for _ in 0 ..< 4 * GRID_SIZE + 2 - len(s1) / 2 - len(s2) / 2 + PADDING {
		fmt.print(" ")
	}
	fmt.println(s2)
}

print_padding :: proc() {
	for _ in 0 ..< PADDING {
		fmt.print(" ")
	}
}

print_fleet_row :: proc(row: [GRID_SIZE]rune, y: int) {
	fmt.printf("%v ", y)
	for x in 0 ..< GRID_SIZE {
		fmt.printf("| %v ", row[x])
	}
	fmt.print("|")
}

print_fleet_grid :: proc(shooter: Grid, opponent: Grid, show_opponent := false) {
	if show_opponent {
		print_titles()
	}
	print_column_labels()
	if show_opponent {
		print_padding()
		print_column_labels()
	}
	fmt.println()
	print_hline()
	if show_opponent {
		print_padding()
		print_hline()
	}
	fmt.println()
	for y in 0 ..< GRID_SIZE {
		print_fleet_row(shooter[y], y)
		if show_opponent {
			print_padding()
			print_fleet_row(opponent[y], y)
		}
		fmt.println()
		print_hline()
		if show_opponent {
			print_padding()
			print_hline()
		}
		fmt.println()
	}
}

player_grid :: proc(shooter: Player, opponent: ^Player, reveal_ships := true) -> (res: Grid) {
	for y in 0 ..< GRID_SIZE {
		for x in 0 ..< GRID_SIZE {
			res[y][x] = cell_rune(shooter, opponent, {x, y}, reveal_ships)
		}
	}
	return res
}

print_fleet_players :: proc(shooter: ^Player, opponent: ^Player, show_opponent := false) {
	shooter_runes := player_grid(shooter^, opponent)
	opponent_runes := player_grid(opponent^, shooter, reveal_ships = false)
	print_fleet_grid(shooter_runes, opponent_runes, show_opponent)
}

print_fleet :: proc {
	print_fleet_players,
	print_fleet_grid,
}

read_input :: proc(
	prompt: string,
	parse: proc(bytes: []byte) -> ($T, bool),
) -> (
	res: T,
	err: App_Error,
) {
	buffer: [256]byte
	fmt.printf(prompt)
	for {
		n := os.read(os.stdin, buffer[:]) or_return
		parsed, ok := parse(buffer[:n - 1])
		if !ok {
			fmt.print("Invalid input. Try again: ")
			continue
		}
		return parsed, nil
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
	for i in 0 ..< ship_sizes[ship.class] {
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

cell_in_bounds :: proc(cell: Cell) -> bool {
	return 0 <= cell.x && cell.x < GRID_SIZE && 0 <= cell.y && cell.y < GRID_SIZE
}

can_place_ship :: proc(ship: Ship, fleet: Fleet) -> bool {
	for cell in ship_cells(ship) {
		if !cell_in_bounds(cell) do return false
		_, occupied := ship_at(fleet, cell)
		if occupied do return false
	}
	return true
}

place_fleet :: proc(shooter: ^Player, opponent: ^Player) -> App_Error {
	for &ship, class in shooter.fleet {
		fmt.printfln("Player %v: place your fleet!", shooter.idx)
		print_fleet(shooter, opponent)
		size := ship_sizes[class]
		fmt.printfln("Ship class: %v", class)
		fmt.printfln("Ship size: %v", size)
		for {
			cell := read_input("Enter ship location (e.g. b4): ", parse_cell) or_return
			orient := read_input("Enter ship orientation (v/h): ", parse_orient) or_return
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
	return nil
}

handoff :: proc() {
	fmt.println("Press enter to hand over to the next player")
	wait_for_input()
	cls()
	fmt.println("Press enter to start your turn")
	wait_for_input()
	cls()
}

print_legend :: proc() {
	fmt.println("o - miss")
	fmt.println("X - hit")
	fmt.println("# - sunk")
}

make_shot :: proc(shooter: ^Player, opponent: ^Player) -> App_Error {
	print_fleet(shooter, opponent, show_opponent = true)
	fmt.printfln("Player %v: make your shot!", shooter.idx)
	for {
		cell := read_input("Enter shot location (e.g. b4): ", parse_cell) or_return
		if slice.contains(shooter.shots[:], cell) {
			fmt.println("You've already shot there. Try again.")
			continue
		}
		append(&shooter.shots, cell)
		break
	}
	cls()
	print_fleet(shooter, opponent, show_opponent = true)
	print_legend()
	return nil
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

run :: proc() -> App_Error {
	game := init()
	start()
	shooter, opponent := &game.player1, &game.player2
	place_fleet(shooter, opponent) or_return
	handoff()
	place_fleet(opponent, shooter) or_return
	handoff()
	for {
		make_shot(shooter, opponent) or_return
		if is_winner(shooter, opponent^) {
			end(shooter^)
			break
		}
		shooter, opponent = opponent, shooter
		handoff()
	}
	return nil
}
