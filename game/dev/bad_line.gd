class_name BadLine
extends Node
## Development only: a bad network. Packets for port `from` go on to port `to`, late, uneven and
## with some lost, and so do the answers.

var delay := 0.1             ## seconds, each way
var jitter := 0.03
var loss := 0.05
var cut := false            ## nothing gets through any more
var _near := UDPServer.new()
var _links: Array = []       ## [towards the guest, towards the host]
var _late: Array = []        ## [when, socket, packet]
var _to := 0

func open(from: int, to: int) -> void:
	_to = to
	_near.listen(from, "127.0.0.1")

func _process(_delta: float) -> void:
	_near.poll()
	while _near.is_connection_available():
		var far := PacketPeerUDP.new()
		far.connect_to_host("127.0.0.1", _to)
		_links.append([_near.take_connection(), far])
	var now := Time.get_ticks_msec() / 1000.0
	for link in _links:
		for i in 2:
			while link[i].get_available_packet_count() > 0:
				var packet: PackedByteArray = link[i].get_packet()
				if not cut and randf() >= loss:
					_late.append([now + delay + randf_range(-jitter, jitter), link[1 - i], packet])
	for i in range(_late.size() - 1, -1, -1):
		if _late[i][0] <= now:
			_late[i][1].put_packet(_late[i][2])
			_late.remove_at(i)
