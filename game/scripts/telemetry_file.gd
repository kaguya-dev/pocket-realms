class_name TelemetryFile
extends RefCounted
## The one file with everything playtesters agreed to share: user://pocketrealms-playtest-AB12.prdata.
## A row of small blocks, each packed and checked by itself, so a crash or a broken spot costs only that block.
## New ones are only ever added at the end. tidy() joins them at the next start and keeps the file under its
## limit: fine detail goes first, oldest first, sums stay. The format is explained in tools/telemetry/FORMAT.md.

const NAME := "pocketrealms-playtest-"
const ALPHA := "pocketrealms-alpha-"      ## a private test version's file: ordinary versions never take it for theirs
const TYPE := ".prdata"
const LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"      ## none that look alike
const MAGIC := "PRDATA1\n"
const HEAD := 16                ## MAGIC and eight letters: the number of this installation
const BLOCK := 24               ## bytes before every packed block
const MARK := 0x425250F5        ## begins every block: F5 "PRB"
const SUMS := 1                 ## JSON lines, kept
const DETAIL := 2               ## packed records, thinned out when the file is full
const PICTURE := 3             ## one WebP picture and a line about it, from private test versions only
const LOOSE := 1                ## flag: fresh, to be joined with its neighbours
const THIN := 2                 ## flag: the fine records are gone
const RANK := 2                 ## how far to shift the flags of a picture for its rank: 0 quiet, 1 a moment, 2 a fall or a note
const BIGGEST := 1 << 18        ## bytes in one block, unpacked
const JOINED := 1 << 16
const STAYS := 16              ## records with a smaller number are the fine ones
const LIST := 200               ## entries of one list in the sums

static var limit := 5_000_000
static var prefix := NAME
static var _door := Mutex.new()      ## pictures come from other threads than the rest

# --- Where it is ---------------------------------------------------------------------

## The file of this installation, or "" if there is none yet.
static func find(folder := "user://") -> String:
	for file in DirAccess.get_files_at(folder):
		if file.begins_with(prefix) and (file.ends_with(TYPE) or file.ends_with(TYPE + ".new")):
			var path := folder.path_join(file.trim_suffix(".new"))
			if not FileAccess.file_exists(path):       # stopped between two files
				DirAccess.rename_absolute(path + ".new", path)
			return path
	return ""

static func new_number() -> String:
	var out := ""
	for byte in Crypto.new().generate_random_bytes(8):
		out += LETTERS[byte % LETTERS.length()]
	return out

## Begins a file with a fresh number. Returns its path.
static func begin(folder := "user://", path := "") -> String:
	var number := new_number()
	if path == "":
		path = folder.path_join(prefix + number.left(4) + TYPE)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_buffer((MAGIC + number).to_ascii_buffer())
	return path

static func is_ours(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() >= HEAD and file.get_buffer(8) == MAGIC.to_ascii_buffer()

static func size_of(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ) if path != "" else null
	return file.get_length() if file else 0

# --- Blocks --------------------------------------------------------------------------

static func pack(kind: int, flags: int, session: int, raw: PackedByteArray) -> PackedByteArray:
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var out := PackedByteArray()
	out.resize(BLOCK)
	out.encode_u32(0, MARK)
	out.encode_u8(4, kind)
	out.encode_u8(5, flags)
	out.encode_u32(8, session)
	out.encode_u32(12, packed.size())
	out.encode_u32(16, raw.size())
	out.append_array(packed)
	var check := _check(out)
	for i in 4:
		out[20 + i] = check[i]
	return out

## Four bytes over everything but the mark and themselves.
static func _check(block: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_MD5)
	hash.update(block.slice(4, 20))
	hash.update(block.slice(BLOCK))
	return hash.finish().slice(0, 4)

## The block at `pos` as {kind, flags, session, size, bytes}, or {} if there is none in one piece.
static func _read(file: FileAccess, pos: int) -> Dictionary:
	file.seek(pos)
	var bytes := file.get_buffer(BLOCK)
	if bytes.size() < BLOCK or bytes.decode_u32(0) != MARK:
		return {}
	var packed := bytes.decode_u32(12)
	if packed > BIGGEST or bytes.decode_u32(16) > BIGGEST or pos + BLOCK + packed > file.get_length():
		return {}
	bytes.append_array(file.get_buffer(packed))
	if bytes.slice(20, 24) != _check(bytes):
		return {}
	return {"kind": bytes[4], "flags": bytes[5], "session": bytes.decode_u32(8), "size": bytes.decode_u32(16), "bytes": bytes}

static func _unpack(block: Dictionary) -> PackedByteArray:
	return block.bytes.slice(BLOCK).decompress(block.size, FileAccess.COMPRESSION_ZSTD) if block.size > 0 else PackedByteArray()

## Where the next mark is, for going on behind a broken spot.
static func _next_mark(file: FileAccess, from: int) -> int:
	while from < file.get_length():
		file.seek(from)
		var part := file.get_buffer(1 << 14)
		var at := part.find(0xF5)
		while at != -1 and at + 4 <= part.size():
			if part.decode_u32(at) == MARK:
				return from + at
			at = part.find(0xF5, at + 1)
		if part.size() < 1 << 14:
			break
		from += part.size() - 3
	return file.get_length()

## Calls `each` with every good block, one at a time. Returns how many broken spots there were.
static func walk(path: String, each: Callable) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	var broken := 0
	var pos := HEAD
	while file and pos < file.get_length():
		var block := _read(file, pos)
		if block.is_empty():
			broken += 1
			pos = _next_mark(file, pos + 1)
			continue
		each.call(block)
		pos += block.bytes.size()
	return broken

## A picture: [length][JSON about it][WebP].
static func pack_picture(session: int, about: Dictionary, webp: PackedByteArray, rank: int) -> PackedByteArray:
	var raw := PackedByteArray()
	var words := JSON.stringify(neat(about)).to_utf8_buffer()
	put(raw, words.size())
	raw.append_array(words)
	raw.append_array(webp)
	return pack(PICTURE, rank << RANK, session, raw) if raw.size() < BIGGEST - 4096 else PackedByteArray()

# --- Writing -------------------------------------------------------------------------

## Adds blocks at the end, never beyond the limit. Whatever a crash cut off before stays there and is skipped.
static func append(path: String, blocks: PackedByteArray) -> bool:
	_door.lock()
	var good := _append(path, blocks)
	_door.unlock()
	return good

static func _append(path: String, blocks: PackedByteArray) -> bool:
	if not is_ours(path):
		return false
	if size_of(path) + blocks.size() > limit:
		tidy(path)
		if size_of(path) + blocks.size() > limit:
			return false
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		return false
	file.seek_end()
	return file.store_buffer(blocks)

## Joins the loose blocks of every session. If the file is nearly full, steps make room, oldest first: (4) quiet
## pictures, (5) other moments, (1) the fine records, (2) all detail, (6) falls and notes, and (3) only if
## sums alone fill the file, the oldest sums. Without pictures there are only 1, 2 and 3.
static func tidy(path: String) -> void:
	_door.lock()
	_tidy(path)
	_door.unlock()

static func _tidy(path: String) -> void:
	var loose := [0, 0]
	var had := size_of(path)
	walk(path, func(block):
		loose[0] += block.flags & LOOSE
		loose[1] += int(block.kind == PICTURE))
	if loose[0] > 2:
		_rewrite(path, 0, 0)
	for step in [4, 5, 1, 2, 6, 3] if loose[1] else [1, 2, 3]:
		var over := size_of(path) - (limit - limit / 5)
		if had < limit - limit / 10 or over <= 0:
			return
		_rewrite(path, step, over)

## Writes the whole file anew beside the old one and then takes its place, one block in memory at a time.
static func _rewrite(path: String, step: int, over: int) -> void:
	var from := FileAccess.open(path, FileAccess.READ)
	if from == null:
		return
	var length := from.get_length()
	var out := FileAccess.open(path + ".new", FileAccess.WRITE)
	if out == null:
		return
	out.store_buffer(from.get_buffer(HEAD))
	from = null
	var left := [over]
	var joint := Joint.new(out)
	walk(path, func(block: Dictionary):
		if step == 0:
			joint.take(block)
			return
		var bytes: PackedByteArray = block.bytes
		if left[0] > 0:
			if step == 1 and block.kind == DETAIL and not block.flags & THIN:
				bytes = pack(DETAIL, (block.flags & ~LOOSE) | THIN, block.session, thinned(_unpack(block)))
			elif step == 2 and block.kind == DETAIL or step == 3 or step > 3 and block.kind == PICTURE and block.flags >> RANK == step - 4:
				bytes = PackedByteArray()
			left[0] -= block.bytes.size() - bytes.size()
		out.store_buffer(bytes))
	joint.finish()
	var good := out.get_error() == OK
	out.close()
	# Another window of the game may have added something meanwhile; then this waits for another time.
	if not good or size_of(path) != length or DirAccess.rename_absolute(path + ".new", path) != OK:
		DirAccess.remove_absolute(path + ".new")

## Collects the loose blocks of one session.
class Joint:
	var _out: FileAccess
	var _session := 0
	var _sum := {}
	var _detail := PackedByteArray()

	func _init(out: FileAccess) -> void: _out = out

	func take(block: Dictionary) -> void:
		if block.kind == PICTURE:      # already as small as it gets
			_out.store_buffer(block.bytes)
			return
		if block.session != _session or not block.flags & LOOSE:
			finish()
			_session = block.session
		if not block.flags & LOOSE:
			_out.store_buffer(block.bytes)
			return
		var raw: PackedByteArray = TelemetryFile._unpack(block)
		if block.kind == SUMS:
			var part: Variant = JSON.parse_string(raw.get_string_from_utf8())
			if part is Dictionary:
				TelemetryFile.add(_sum, part)
		else:
			if _detail.size() + raw.size() > JOINED:
				_write_detail()
			_detail.append_array(raw)

	func finish() -> void:
		if _sum:
			_out.store_buffer(TelemetryFile.pack(SUMS, 0, _session, JSON.stringify(TelemetryFile.neat(_sum)).to_utf8_buffer()))
			_sum = {}
		_write_detail()

	func _write_detail() -> void:
		if _detail:
			_out.store_buffer(TelemetryFile.pack(DETAIL, 0, _session, _detail))
			_detail = PackedByteArray()

# --- Sums ----------------------------------------------------------------------------

## Adds one part of a session to another: numbers add up, "max_..." keeps the bigger one, lists get longer,
## words and everything under "is" are replaced.
static func add(into: Dictionary, part: Dictionary, facts := false) -> void:
	for key: String in part:
		var new: Variant = part[key]
		var old: Variant = into.get(key)
		if new is Dictionary:
			if not old is Dictionary:
				old = {}
				into[key] = old
			add(old, new, facts or key == "is")
		elif facts or old == null or typeof(old) in [TYPE_STRING, TYPE_BOOL] or new is String:
			into[key] = new
		elif new is Array and old is Array:
			if old.size() < LIST:
				old.append_array(new)
		elif (new is float or new is int) and (old is float or old is int):
			into[key] = maxf(old, new) if key.begins_with("max_") else old + new

## Whole numbers without ".0" and others with two digits: shorter.
static func neat(value: Variant) -> Variant:
	if value is float:
		return int(value) if value == floorf(value) and absf(value) < 1e15 else snappedf(value, 0.01) if is_finite(value) else 0
	if value is Dictionary:
		var out := {}
		for key in value:
			out[key] = neat(value[key])
		return out
	if value is Array:
		return value.map(neat)
	return value

# --- Records -------------------------------------------------------------------------

## A signed whole number in as few bytes as it needs, seven bits each.
static func put(out: PackedByteArray, value: int) -> void:
	value = (value << 1) ^ (value >> 63)
	while value > 127:
		out.append(value & 127 | 128)
		value >>= 7
	out.append(value)

## The number at at[0], which moves on behind it.
static func take(from: PackedByteArray, at: Array) -> int:
	var out := 0
	var shift := 0
	while at[0] < from.size() and shift < 63:
		var byte := from[at[0]]
		at[0] += 1
		out |= (byte & 127) << shift
		shift += 7
		if byte < 128:
			break
	return (out >> 1) ^ -(out & 1)

## One stretch of detail: [length][seconds since the start][mission][words...][records...]
static func chunk(seconds: int, run: int, words: PackedStringArray, records: PackedByteArray) -> PackedByteArray:
	var inside := PackedByteArray()
	put(inside, seconds)
	put(inside, run)
	put(inside, words.size())
	for word in words:
		var letters := word.to_utf8_buffer()
		put(inside, letters.size())
		inside.append_array(letters)
	inside.append_array(records)
	var out := PackedByteArray()
	put(out, inside.size())
	out.append_array(inside)
	return out

## The chunks in a detail block, without the records of the kinds below STAYS.
static func thinned(raw: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	var at := [0]
	while at[0] < raw.size():
		var size := take(raw, at)
		var end: int = at[0] + size
		if size <= 0 or end > raw.size():
			break
		var start: int = at[0]
		take(raw, at)
		take(raw, at)
		for i in take(raw, at):
			var letters := take(raw, at)
			at[0] += letters
		var inside := raw.slice(start, at[0])
		while at[0] < end:
			var from: int = at[0]
			var kind := take(raw, at)
			take(raw, at)
			var length := take(raw, at)
			at[0] += maxi(length, 0)
			if kind >= STAYS:
				inside.append_array(raw.slice(from, at[0]))
		at[0] = end
		put(out, inside.size())
		out.append_array(inside)
	return out

## Everything there is about each session, for tests and for showing: {session: sums}, chunks and broken spots.
static func read_all(path: String) -> Dictionary:
	var out := {"sums": {}, "chunks": [], "broken": 0, "blocks": 0, "thin": 0, "raw": PackedByteArray(), "pictures": []}
	out.broken = walk(path, func(block: Dictionary):
		var raw := _unpack(block)
		out.blocks += 1
		if block.kind == PICTURE:
			var at := [0]
			var size := take(raw, at)
			out.pictures.append({"session": block.session, "rank": block.flags >> RANK, "about": JSON.parse_string(raw.slice(at[0], at[0] + size).get_string_from_utf8()), "webp": raw.slice(at[0] + size)})
			return
		out.thin += int(block.flags & THIN > 0)
		out.raw.append_array(raw)
		if block.kind == SUMS:
			var part: Variant = JSON.parse_string(raw.get_string_from_utf8())
			if part is Dictionary:
				add(out.sums.get_or_add(block.session, {}), part)
		else:
			out.chunks.append([block.session, raw]))
	return out
