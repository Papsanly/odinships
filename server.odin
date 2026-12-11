package odinships

import "core:fmt"
import "core:net"
import "core:slice"
import "core:sync"
import "core:thread"

Server_Player :: struct {
	using player: Player,
	conn:         net.TCP_Socket,
	source:       net.Endpoint,
}

Server_Game :: struct {
	listener: net.TCP_Socket,
	player1:  Server_Player,
	player2:  Server_Player,
}

Place_Fleet_Task :: struct {
	shooter:  ^Server_Player,
	opponent: ^Server_Player,
	err:      App_Error,
	finished: ^int,
}

server_recv_input :: proc(
	conn: net.TCP_Socket,
	parse: proc(bytes: []byte) -> ($T, bool),
) -> (
	res: T,
	err: App_Error,
) {
	buffer: [256]byte
	for {
		// todo: receive length prefixed packets
		n := net.recv_tcp(conn, buffer[:]) or_return
		if n == 0 do return {}, Connection_Closed_Error{}
		parsed, ok := parse(buffer[:n])
		if !ok {
			send_message(conn, .Error) or_return
			continue
		}
		send_message(conn, .Ok) or_return
		return parsed, nil
	}
}

server_place_fleet :: proc(shooter: ^Server_Player, opponent: ^Server_Player) -> App_Error {
	for &ship, class in shooter.fleet {
		grid := player_grid(shooter, opponent)
		send_data(shooter.conn, &grid) or_return
		for {
			cell := server_recv_input(shooter.conn, parse_cell) or_return
			orient := server_recv_input(shooter.conn, parse_orient) or_return
			new_ship := Ship{true, class, cell, orient}
			if !can_place_ship(new_ship, shooter.fleet) {
				send_message(shooter.conn, .Error) or_return
				continue
			}
			send_message(shooter.conn, .Ok) or_return
			ship = new_ship
			break
		}
	}
	grid := player_grid(shooter, opponent)
	send_data(shooter.conn, &grid) or_return
	return nil
}

server_take_shot :: proc(shooter: ^Server_Player, opponent: ^Server_Player) -> App_Error {
	shooter_grid := player_grid(shooter, opponent)
	opponent_grid := player_grid(opponent, shooter, reveal_ships = false)
	send_data(shooter.conn, &shooter_grid) or_return
	send_data(shooter.conn, &opponent_grid) or_return
	for {
		cell := server_recv_input(shooter.conn, parse_cell) or_return
		if slice.contains(shooter.shots[:], cell) {
			send_message(shooter.conn, .Error) or_return
			continue
		}
		send_message(shooter.conn, .Ok) or_return
		append(&shooter.shots, cell)
		break
	}
	new_opponent_grid := player_grid(opponent, shooter, reveal_ships = false)
	send_data(shooter.conn, &shooter_grid) or_return
	send_data(shooter.conn, &new_opponent_grid) or_return
	return nil
}

server_place_fleet_task :: proc(task: ^Place_Fleet_Task) {
	task.err = server_place_fleet(task.shooter, task.opponent)
	if task.err != nil do return
	if sync.atomic_add(task.finished, 1) == 0 {
		task.err = send_message(task.shooter.conn, .Wait)
	}
}

server_place_fleet_parallel :: proc(
	player1: ^Server_Player,
	player2: ^Server_Player,
) -> App_Error {
	finished := 0
	task1 := Place_Fleet_Task{player1, player2, nil, &finished}
	task2 := Place_Fleet_Task{player2, player1, nil, &finished}
	thread1 := thread.create_and_start_with_poly_data(&task1, server_place_fleet_task)
	thread2 := thread.create_and_start_with_poly_data(&task2, server_place_fleet_task)
	thread.destroy(thread1)
	thread.destroy(thread2)
	if task1.err != nil do return task1.err
	if task2.err != nil do return task2.err
	send_message(player1.conn, .Continue) or_return
	send_message(player2.conn, .Continue) or_return
	return nil
}

server_init :: proc() -> (res: Server_Game, err: App_Error) {
	endpoint := net.Endpoint{net.IP4_Any, SERVER_PORT}
	listener := net.listen_tcp(endpoint) or_return
	fmt.printfln("Listening on TCP: %s", net.endpoint_to_string(endpoint))

	conn1, source1 := net.accept_tcp(listener) or_return
	fmt.printfln("Player 1 connected [%v]", net.endpoint_to_string(source1))
	send_message(conn1, .Wait) or_return

	conn2, source2 := net.accept_tcp(listener) or_return
	fmt.printfln("Player 2 connected [%v]", net.endpoint_to_string(source2))
	send_message(conn1, .Continue) or_return
	send_message(conn2, .Continue) or_return

	player1 := Server_Player{Player{idx = 1}, conn1, source1}
	player2 := Server_Player{Player{idx = 2}, conn2, source2}
	return {listener, player1, player2}, nil
}

server_destroy :: proc(game: Server_Game) {
	net.close(game.listener)
	fmt.println("Listener stopped")
	net.close(game.player1.conn)
	fmt.printfln("Connection closed to player 1 [%v]", net.endpoint_to_string(game.player1.source))
	net.close(game.player2.conn)
	fmt.printfln("Connection closed to player 2 [%v]", net.endpoint_to_string(game.player2.source))
}

server_run :: proc() -> App_Error {
	server := server_init() or_return
	defer server_destroy(server)
	shooter, opponent := &server.player1, &server.player2
	server_place_fleet_parallel(shooter, opponent) or_return
	for {
		send_message(shooter.conn, .Continue) or_return
		send_message(opponent.conn, .Wait) or_return
		server_take_shot(shooter, opponent) or_return
		send_message(opponent.conn, .Continue) or_return
		if is_winner(shooter, opponent^) {
			send_message(shooter.conn, .Won) or_return
			send_message(opponent.conn, .Lost) or_return
			break
		} else {
			send_message(shooter.conn, .Continue) or_return
			send_message(opponent.conn, .Continue) or_return
		}
		shooter, opponent = opponent, shooter
	}
	return nil
}
