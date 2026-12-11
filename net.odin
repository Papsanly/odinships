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

recv_exact :: proc(conn: net.TCP_Socket, buffer: []byte) -> App_Error {
	for received := 0; received < len(buffer); {
		n := net.recv_tcp(conn, buffer[received:]) or_return
		if n == 0 do return Connection_Closed_Error{}
		received += n
	}
	return nil
}

send_len_prefixed :: proc(conn: net.TCP_Socket, buffer: []byte) -> App_Error {
	net.send_tcp(conn, {byte(len(buffer))}) or_return
	net.send_tcp(conn, buffer) or_return
	return nil
}

recv_len_prefixed :: proc(conn: net.TCP_Socket, buffer: []byte) -> (n: int, err: App_Error) {
	n = net.recv_tcp(conn, buffer[:1]) or_return
	if n == 0 do return n, Connection_Closed_Error{}
	n = int(buffer[0])
	recv_exact(conn, buffer[:n]) or_return
	return n, nil
}

send_data :: proc(conn: net.TCP_Socket, data: ^$T) -> App_Error {
	net.send_tcp(conn, mem.ptr_to_bytes(data)) or_return
	return nil
}

recv_data :: proc($T: typeid, conn: net.TCP_Socket) -> (res: T, err: App_Error) {
	data: T
	buffer := mem.ptr_to_bytes(&data)
	recv_exact(conn, buffer) or_return
	return data, nil
}

send_message :: proc(conn: net.TCP_Socket, m: Message) -> App_Error {
	net.send_tcp(conn, {byte(m)}) or_return
	return nil
}

recv_message :: proc(conn: net.TCP_Socket) -> (res: Message, err: App_Error) {
	buffer: [1]byte
	n := net.recv_tcp(conn, buffer[:]) or_return
	if n == 0 do return nil, Connection_Closed_Error{}
	message := Message(buffer[0])
	if !reflect.enum_value_has_name(message) do return nil, Protocol_Error{}
	return message, nil
}
