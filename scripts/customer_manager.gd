extends Node

## ควบคุมลูกค้าในร้าน (GDD หัวข้อ 6): จังหวะการมาใช้ CustomerFlow, ประเภทและข้อเสนอใช้ Customer
## ตำแหน่งทั้งหมดอ่านจาก Marker3D: CustomerSpawn, CustomerStandN, ShelfN


var flow: CustomerFlow = CustomerFlow.new()
## ลูกค้าที่อยู่ในร้าน (null = ไม่มี)
var npc: CustomerNPC = null
## ฉากโลก (ตั้งจาก main)
var world: Node3D = null


func _process(delta: float) -> void:
	if world == null:
		return
	var has_sign: bool = bool(GameState.upgrades["shop_sign"])
	# ไฟดับ = ลูกค้าใหม่ไม่เข้าร้าน (GDD 16.2)
	var pcs: int = 0 if GameState.is_blackout() else GameState.occupied_shelf_slots().size()
	if flow.tick_spawn(delta, pcs, has_sign):
		spawn_customer()
	if npc != null and flow.tick_wait(delta):
		# รอครบ 20 วินาที ผู้เล่นไม่มาคุย
		npc.walk_out()


## ให้ลูกค้าใหม่ปรากฏที่ CustomerSpawn แล้วเดินไปหน้าชั้นที่มีเครื่องแบบสุ่ม
func spawn_customer() -> CustomerNPC:
	var slot: int = CustomerFlow.pick_shelf(GameState.occupied_shelf_slots(), GameState.rng)
	if slot < 0:
		flow.customer_left()
		return null
	flow.present = true
	var pc: Dictionary = GameState.shelves[slot]
	var type_id: String = Customer.random_type(GameState.rng)
	var offer: int = Customer.make_offer(type_id, PCBuild.is_gaming(pc), GameState.fair_price(pc), GameState.rng)
	var spawn: Marker3D = world.get_marker("CustomerSpawn")
	var stand: Marker3D = world.get_marker("CustomerStand%d" % (slot + 1))
	var shelf: Marker3D = world.get_marker("Shelf%d" % (slot + 1))
	var n: CustomerNPC = CustomerNPC.new()
	n.name = "Customer"
	n.setup(type_id, slot, offer, stand.global_position, shelf.global_position, spawn.global_position)
	n.position = world.to_local(spawn.global_position)
	world.add_child(n)
	n.arrived.connect(_on_arrived)
	n.left_shop.connect(_on_left)
	# ลูกค้าเริ่มเดินจาก CustomerSpawn = เสียงประตูเปิด
	Sound.play_sfx("door_open")
	npc = n
	return n


## เปิด/ปิดหน้าต่างข้อเสนอ (ระหว่างเปิด เวลารอหยุดนับ)
func set_talking(on: bool) -> void:
	flow.set_talking(on)


## ขายเครื่องให้ลูกค้าในราคาที่เสนอ คืนจำนวนเงิน (0 = ขายไม่ได้)
func sell() -> int:
	if npc == null:
		return 0
	var price: int = npc.offer
	var slot: int = npc.shelf_slot
	if not GameState.sell_pc(slot, price):
		return 0
	flow.stop_waiting()
	npc.walk_out()
	return price


## ไม่ขาย: ลูกค้าเดินกลับ
func decline() -> void:
	if npc == null:
		return
	flow.stop_waiting()
	npc.walk_out()


func _on_arrived() -> void:
	flow.start_waiting()


func _on_left() -> void:
	# ลูกค้าถึง CustomerSpawn แล้วหายไป = เสียงประตูปิด
	Sound.play_sfx("door_close")
	npc = null
	flow.customer_left()


## ไฟดับ: ลูกค้าที่อยู่ในร้านเดินออกทันที
func on_blackout() -> void:
	if npc != null:
		flow.stop_waiting()
		npc.walk_out()


## ปิดร้าน: ลูกค้าหายไปทันที และเริ่มนับเวลาคนต่อไปใหม่
func clear() -> void:
	if npc != null:
		npc.queue_free()
		npc = null
	flow.customer_left()
