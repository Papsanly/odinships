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

Mode :: enum {
	Local,
	Server,
	Client,
}

parse_args :: proc() -> Mode {
	if len(os.args) != 2 {
		usage_error()
	}
	mode := os.args[1]
	switch mode {
	case "local":
		return .Local
	case "server":
		return .Server
	case "client":
		return .Client
	case:
		usage_error()
	}
	unreachable()
}


main :: proc() {
	mode := parse_args()
	if mode == .Local {
		game := init()
		run(&game)
	} else {
		ip := "127.0.0.1"
		port := 8050
		err: EchoError
		if mode == .Server {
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
