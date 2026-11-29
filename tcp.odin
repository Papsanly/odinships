package odinships

import "core:fmt"
import "core:net"
import "core:os"

tcp_echo_server :: proc(ip: string, port: int) {
	local_addr, ok := net.parse_ip4_address(ip)
	if !ok {
		fmt.println("Failed to parse IP address")
		return
	}
	endpoint := net.Endpoint{local_addr, port}
	listener, listen_err := net.listen_tcp(endpoint)
	if listen_err != nil {
		fmt.printfln("Failed to listen on TCP: %v", listen_err)
		return
	}
	fmt.printfln("Listening on TCP: %s", net.endpoint_to_string(endpoint))
	conn, source, accept_err := net.accept_tcp(listener)
	if accept_err != nil {
		fmt.printfln("Failed to accept TCP connection: %v", accept_err)
		return
	}
	fmt.printfln("Connected to %s", net.endpoint_to_string(source))
	buffer: [256]u8
	bytes_recv, recv_err := net.recv_tcp(conn, buffer[:])
	if recv_err != nil {
		fmt.printfln("Failed to receive data: %v", recv_err)
	}
	received := buffer[:bytes_recv]
	fmt.printfln("Server received [%d bytes]: %s", len(received), received)
	bytes_sent, send_err := net.send_tcp(conn, received)
	if send_err != nil {
		fmt.printfln("Failed to send data: %v", send_err)
	}
	sent := received[:bytes_sent]
	fmt.printfln("Server sent [%d bytes]: %s", len(sent), sent)
	net.close(conn)
	net.close(listener)
	fmt.println("Closed socket")
}

tcp_echo_client :: proc(ip: string, port: int) {
	local_addr, ok := net.parse_ip4_address(ip)
	if !ok {
		fmt.println("Failed to parse IP address")
		return
	}
	sock, dial_err := net.dial_tcp(local_addr, port)
	if dial_err != nil {
		fmt.printfln("Failed to connect to server: %v", dial_err)
		return
	}
	buffer: [256]u8
	n, read_err := os.read(os.stdin, buffer[:])
	if read_err != nil {
		fmt.printfln("Failed to read data: %v", read_err)
		return
	}
	data := buffer[:n]
	bytes_sent, send_err := net.send_tcp(sock, data)
	if send_err != nil {
		fmt.printfln("Failed to send data: %v", send_err)
		return
	}
	sent := data[:bytes_sent]
	fmt.printfln("Client sent [%d bytes]: %s", len(sent), sent)
	bytes_recv, recv_err := net.recv_tcp(sock, buffer[:])
	if recv_err != nil {
		fmt.printfln("Failed to receive data: %v", recv_err)
		return
	}
	received := buffer[:bytes_recv]
	fmt.printfln("Client received [%d bytes]: %s", len(received), received)
	net.close(sock)
}
