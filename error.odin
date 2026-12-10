package odinships

import "core:fmt"
import "core:net"
import "core:os"

Protocol_Error :: struct {}
Connection_Closed_Error :: struct {}

App_Error :: union {
	os.Error,
	net.Network_Error,
	net.TCP_Recv_Error,
	net.TCP_Send_Error,
	net.Accept_Error,
	net.Listen_Error,
	net.Dial_Error,
	Protocol_Error,
	Connection_Closed_Error,
}

usage_error :: proc() {
	fmt.eprintln("Usage: odinships [local | server | client]")
	os.exit(2)
}

app_error :: proc(err: App_Error) {
	switch e in err {
	case Protocol_Error:
		fmt.eprintln("Protocol error")
	case Connection_Closed_Error:
		fmt.eprintln("Connection closed unexpectedly")
	case os.Error:
		fmt.eprintfln("OS error: %v", e)
	case net.Network_Error,
	     net.TCP_Recv_Error,
	     net.TCP_Send_Error,
	     net.Accept_Error,
	     net.Listen_Error,
	     net.Dial_Error:
		fmt.eprintfln("Network error: %v", e)
	}
	os.exit(1)
}
