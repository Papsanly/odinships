package odinships

import "core:os"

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
	err: App_Error
	switch mode {
	case .Local:
		err = run()
	case .Server:
		err = server_run()
	case .Client:
		err = client_run()
	}
	if err != nil {
		app_error(err)
	}
}
