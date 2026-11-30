package odinships

import "core:fmt"
import "core:os"

ok_or :: proc(failure: $F, value: $T, ok: bool) -> (T, F) {
	if !ok do return value, failure
	return value, nil
}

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
		err: EchoError
		if mode == "server" {
			err = tcp_echo_server(ip, port)
		} else {
			err = tcp_echo_client(ip, port)
		}
		if err != nil {
			fmt.eprintfln("Echo Error: %v", err)
			os.exit(1)
		}
	}
}
