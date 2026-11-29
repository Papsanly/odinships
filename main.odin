package odinships

import "core:fmt"
import "core:os"

usage_error :: proc() {
	fmt.eprintln("Usage: odinships [local | server | client]")
	os.exit(2)
}

main :: proc() {
	if len(os.args) != 2 {
		usage_error()
	}
	mode := os.args[1]
	if mode != "local" && mode != "server" && mode != "client" {
		usage_error()
	}
	if mode == "local" {
		game := init()
		run(&game)
	} else {
		ip := "127.0.0.1"
		port := 8050
		if mode == "server" {
			tcp_echo_server(ip, port)
		} else {
			tcp_echo_client(ip, port)
		}
	}
}
