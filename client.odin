package odinships

import "core:fmt"
import "core:net"
import "core:os"

client_send_input :: proc(conn: net.TCP_Socket, prompt: string) -> App_Error {
	fmt.print(prompt)
	buffer: [256]byte
	for {
		n := os.read(os.stdin, buffer[:]) or_return
		when ODIN_OS == .Windows {
			read := buffer[:n - 2]
		} else {
			read := buffer[:n - 1]
		}
		send_len_prefixed(conn, read) or_return
		message := recv_message(conn) or_return
		if message == .Error {
			fmt.print("Invalid input. Try again: ")
			continue
		} else if message != .Ok {
			return Protocol_Error{}
		}
		return nil
	}
}

client_print_fleet :: proc(conn: net.TCP_Socket, show_opponent := false) -> App_Error {
	shooter_grid := recv_data(Grid, conn) or_return
	opponent_grid: Grid
	if show_opponent {
		opponent_grid = recv_data(Grid, conn) or_return
	}
	print_fleet(shooter_grid, opponent_grid, show_opponent)
	return nil
}

client_place_fleet :: proc(conn: net.TCP_Socket) -> App_Error {
	for class in Ship_Class {
		cls()
		fmt.println("Place your fleet!")
		client_print_fleet(conn) or_return
		size := ship_sizes[class]
		fmt.printfln("Ship class: %v", class)
		fmt.printfln("Ship size: %v", size)
		for {
			client_send_input(conn, "Enter ship location (e.g. b4): ") or_return
			client_send_input(conn, "Enter ship orientation (v/h): ") or_return
			can_place := recv_message(conn) or_return
			if can_place == .Error {
				fmt.println("Invalid location. Try again.")
				continue
			} else if can_place != .Ok {
				return Protocol_Error{}
			}
			break
		}
	}
	cls()
	fmt.println("Your fleet:")
	client_print_fleet(conn) or_return
	return nil
}

client_take_shot :: proc(conn: net.TCP_Socket) -> App_Error {
	cls()
	fmt.println("Take your shot!")
	client_print_fleet(conn, show_opponent = true) or_return
	for {
		client_send_input(conn, "Enter shot location (e.g. b4): ") or_return
		can_shot := recv_message(conn) or_return
		if can_shot == .Error {
			fmt.println("You've already shot there. Try again.")
			continue
		} else if can_shot != .Ok {
			return Protocol_Error{}
		}
		break
	}
	cls()
	print_legend()
	client_print_fleet(conn, show_opponent = true) or_return
	return nil
}

client_end :: proc(conn: net.TCP_Socket, state: Message) -> App_Error {
	if state == .Won {
		fmt.println("Congratulations! You won!")
	} else if state == .Lost {
		cls()
		print_legend()
		client_print_fleet(conn, show_opponent = true) or_return
		fmt.println("You lost :(")
	} else {
		return Protocol_Error{}
	}
	return nil
}

wait_for_opponent :: proc(conn: net.TCP_Socket, action: string) -> (waited: bool, err: App_Error) {
	m := recv_message(conn) or_return
	if m == .Wait {
		waited = true
		fmt.printfln("Waiting for opponent to %v...", action)
		m = recv_message(conn) or_return
	}
	if m != .Continue do err = Protocol_Error{}
	return waited, err
}

client_start :: proc() {
	cls()
	fmt.println("Welcome to odinships - a battleships terminal game! (tcp client)")
}

client_init :: proc() -> (res: net.TCP_Socket, err: App_Error) {
	buffer: [256]byte
	client_start()
	fmt.print("Enter server host: ")
	n := os.read(os.stdin, buffer[:]) or_return
	when ODIN_OS == .Windows {
		server_address := string(buffer[:n - 2])
	} else {
		server_address := string(buffer[:n - 1])
	}
	conn := net.dial_tcp(server_address, SERVER_PORT) or_return
	fmt.printfln("Connected to %v:%v", server_address, SERVER_PORT)
	return conn, nil
}

client_destroy :: proc(conn: net.TCP_Socket) {
	net.close(conn)
	fmt.println("Connection closed")
}

client_run :: proc() -> App_Error {
	conn := client_init() or_return
	defer client_destroy(conn)
	wait_for_opponent(conn, "connect") or_return
	client_place_fleet(conn) or_return
	wait_for_opponent(conn, "place their fleet") or_return
	for {
		waited := wait_for_opponent(conn, "take their shot") or_return
		if !waited {
			client_take_shot(conn) or_return
		}
		game_state := recv_message(conn) or_return
		if game_state != .Continue {
			client_end(conn, game_state) or_return
			break
		}
	}
	return nil
}
