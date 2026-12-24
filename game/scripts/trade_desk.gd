class_name TradeDesk
extends Node
## Opens the trade window in the lobby when a friend asks, and tells how it ended.

var _lobby: Node

func _init(lobby: Node) -> void: _lobby = lobby
