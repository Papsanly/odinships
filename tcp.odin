package odinships

import "core:fmt"
import "core:net"
import "core:os"

ParseError :: struct {}

EchoError :: union {
	net.Network_Error,
	net.Accept_Error,
	net.TCP_Recv_Error,
	net.TCP_Send_Error,
	os.Error,
	ParseError,
}

tcp_echo_server :: proc(ip: string, port: int) -> (err: EchoError) {
	local_addr := ok_or(EchoError(ParseError{}), net.parse_ip4_address(ip)) or_return
	endpoint := net.Endpoint{local_addr, port}
	listener := net.listen_tcp(endpoint) or_return
	defer {
		net.close(listener)
		fmt.println("Listener stopped")
	}
	fmt.printfln("Listening on TCP: %s", net.endpoint_to_string(endpoint))
	conn, source := net.accept_tcp(listener) or_return
	defer {
		net.close(conn)
		fmt.println("Closed connection")
	}
	fmt.printfln("Connected to %s", net.endpoint_to_string(source))
	buffer: [256]u8
	bytes_recv := net.recv_tcp(conn, buffer[:]) or_return
	received := buffer[:bytes_recv]
	fmt.printfln("Server received [%d bytes]: %s", len(received), received)
	bytes_sent := net.send_tcp(conn, received) or_return
	sent := received[:bytes_sent]
	fmt.printfln("Server sent [%d bytes]: %s", len(sent), sent)
	return
}

tcp_echo_client :: proc(ip: string, port: int) -> (err: EchoError) {
	local_addr := ok_or(EchoError(ParseError{}), net.parse_ip4_address(ip)) or_return
	conn := net.dial_tcp(local_addr, port) or_return
	defer {
		net.close(conn)
		fmt.println("Closed connection")
	}
	buffer: [256]u8
	fmt.print("Message: ")
	n := os.read(os.stdin, buffer[:]) or_return
	data := buffer[:n]
	bytes_sent := net.send_tcp(conn, data) or_return
	sent := data[:bytes_sent]
	fmt.printfln("Client sent [%d bytes]: %s", len(sent), sent)
	bytes_recv := net.recv_tcp(conn, buffer[:]) or_return
	received := buffer[:bytes_recv]
	fmt.printfln("Client received [%d bytes]: %s", len(received), received)
	return
}
