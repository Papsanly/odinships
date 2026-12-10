package odinships

import "core:mem"
import "core:net"
import "core:reflect"

SERVER_PORT :: 8050

Message :: enum byte {
	Error,
	Ok,
	Wait,
	Continue,
	Won,
	Lost,
}

send_data :: proc(conn: net.TCP_Socket, data: ^$T) -> App_Error {
	net.send_tcp(conn, mem.ptr_to_bytes(data)) or_return
	return nil
}

// todo: fix not all bytes being received
recv_data :: proc(conn: net.TCP_Socket, data: ^$T) -> (int, App_Error) {
	buffer := mem.ptr_to_bytes(data)
	n := net.recv_tcp(conn, buffer) or_return
	if n == 0 do return 0, Connection_Closed_Error{}
	return n, nil
}

send_message :: proc(conn: net.TCP_Socket, m: Message) -> App_Error {
	net.send_tcp(conn, {byte(m)}) or_return
	return nil
}

recv_message :: proc(conn: net.TCP_Socket) -> (res: Message, err: App_Error) {
	buffer: [1]byte
	n := net.recv_tcp(conn, buffer[:]) or_return
	if n == 0 {
		return nil, Connection_Closed_Error{}
	}
	message := Message(buffer[0])
	if !reflect.enum_value_has_name(message) {
		return nil, Protocol_Error{}
	}
	return message, nil
}
