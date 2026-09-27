package odinships

SHIPS_COUNT :: 5
GRID_SIZE :: 10
MAX_TURNS :: GRID_SIZE * GRID_SIZE

Orientation :: enum {
	None,
	Vertical,
	Horizonal,
}

ShipClass :: enum {
	None,
	Carrier,
	Submarine,
	Destroyer,
	Battleship,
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
	fleet: Fleet,
	shots: [MAX_TURNS][2]int,
}

Game :: struct {
	player1: Player,
	player2: Player,
}

main :: proc() {

}
