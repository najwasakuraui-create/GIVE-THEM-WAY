
extends Node2D

var web_move_active = false
var web_stop_active = false
var web_final_stop_active = false

var _js_message_callback

# =========================
# AUDIO ASSETS
# =========================

const SFX_CLICK = preload("res://audio/dragon-studio-pop-402323.mp3")
const SFX_CAR = preload("res://audio/MOBIL LOOP.mp3")
const SFX_POSE = preload("res://audio/oxidvideos-taking-playing-card-2-522516.mp3")
const SFX_PEDESTRIAN = preload("res://audio/PEDESTRIAN.mp3")
const SFX_OUTRO = preload("res://audio/soundshelfstudio-ui-success-chime-513565.mp3")
const SFX_GAMEOVER = preload("res://audio/universfield-fail-trombone-229173.mp3")

var click_sfx: AudioStreamPlayer
var car_sfx: AudioStreamPlayer
var pose_sfx: AudioStreamPlayer
var pedestrian_sfx: AudioStreamPlayer
var outro_sfx: AudioStreamPlayer
var gameover_sfx: AudioStreamPlayer

var car_audio_tween: Tween
var car_audio_wants_play = false


# =========================
# SETTINGS
# =========================

const ROAD_SPEED = 300.0
const CROSSING_DURATION = 1.0
const POSE_WARNING_DISTANCE = 180.0

const TOP_Y = 120.0
const BOTTOM_Y = 420.0

const PEDESTRIAN_TARGETS = [
	500.0,
	300.0,
	500.0
]

# =========================
# INTRO SYSTEM
# =========================

const INTRO1_IMAGE = preload("res://image/ui/intro1.png")
const INTRO2_IMAGE = preload("res://image/ui/intro2.png")

var intro_closed = false
var intro_index = 0
var intro_timer: Timer

@onready var intro_image = $UI/IntroPanel/IntroImage


# ENDING
var ending_index = 0
var ending_closed = false
var ending_timer: Timer

const ENDING_IMAGES = [
	preload("res://image/ui/ending1.png"),
	preload("res://image/ui/ending2.png")
]

@onready var ending_image = $UI/OutroPanel/OutroImage


# =========================
# ASSETS
# =========================

const CAR_TEXTURE = preload("res://image/car/mobil.png")
const ROAD_TEXTURE = preload("res://image/road/road.png")

const PEDESTRIAN1_TEXTURE = preload("res://image/pedestrian/pedestrian1.png")
const PEDESTRIAN2_TEXTURE = preload("res://image/pedestrian/pedestrian2.png")
const PEDESTRIAN3_TEXTURE = preload("res://image/pedestrian/pedestrian3.png")

const POSE1_IMAGE = preload("res://image/poses/pose1.png")
const POSE2_IMAGE = preload("res://image/poses/pose2.png")
const POSE3_IMAGE = preload("res://image/poses/pose3.png")


# =========================
# GAME VARIABLES
# =========================

var game_state = "driving"

var crossing_index = 0
var crossed = [false, false, false]

var active_pedestrian: Sprite2D

var final_stop_triggered = false
var is_finishing = false


# =========================
# POSE CARD VARIABLES
# =========================

var current_pose_card = ""
var pose_tween: Tween


# =========================
# NODE REFERENCES
# =========================

@onready var road = $Road
@onready var car = $Car

@onready var crossing_area = $CrossingArea
@onready var pedestrians = $Pedestrian

@onready var final_stop_zone = $CrossingArea/FinalStopZone
@onready var finish_point = $CrossingArea/FinishPoint

@onready var zones = [
	$CrossingArea/StopZone,
	$CrossingArea/StopZone2,
	$CrossingArea/StopZone3
]

@onready var pedestrian_list = [
	$Pedestrian/Pedestrian1,
	$Pedestrian/Pedestrian2,
	$Pedestrian/Pedestrian3
]

@onready var game_over_panel = $UI/GameOverPanel
@onready var retry_button = $UI/GameOverPanel/RetryButton

@onready var pose_instruction = $UI/PoseInstruction
@onready var pose_image = $UI/PoseInstruction/PoseImage

@onready var trees = [
	$Pohon1,
	$Pohon2,
	$Pohon3,
	$Pohon4,
	$Pohon5
]

@onready var road_objects = [
	$LampuMerah1,
	$LampuMerah2,
	$LampuMerah3,
	$ParkingSign
]

@onready var sky = $BGSky

@onready var intro_panel = $UI/IntroPanel
@onready var outro_panel = $UI/OutroPanel


# =========================
# SETUP SFX
# =========================

func setup_sfx():

	click_sfx = AudioStreamPlayer.new()
	click_sfx.stream = SFX_CLICK
	add_child(click_sfx)

	car_sfx = AudioStreamPlayer.new()
	car_sfx.stream = SFX_CAR

	if car_sfx.stream is AudioStreamMP3:
		car_sfx.stream.loop = true

	car_sfx.volume_db = -40
	add_child(car_sfx)

	pose_sfx = AudioStreamPlayer.new()
	pose_sfx.stream = SFX_POSE
	add_child(pose_sfx)

	pedestrian_sfx = AudioStreamPlayer.new()
	pedestrian_sfx.stream = SFX_PEDESTRIAN
	add_child(pedestrian_sfx)

	outro_sfx = AudioStreamPlayer.new()
	outro_sfx.stream = SFX_OUTRO
	add_child(outro_sfx)

	gameover_sfx = AudioStreamPlayer.new()
	gameover_sfx.stream = SFX_GAMEOVER
	add_child(gameover_sfx)


# =========================
# READY
# =========================

func _ready():

	intro_panel.visible = true
	game_over_panel.visible = false
	outro_panel.visible = false
	pose_instruction.visible = false

	setup_sfx()

	game_state = "intro"

	road.texture = ROAD_TEXTURE
	car.texture = CAR_TEXTURE

	pedestrian_list[0].texture = PEDESTRIAN1_TEXTURE
	pedestrian_list[1].texture = PEDESTRIAN2_TEXTURE
	pedestrian_list[2].texture = PEDESTRIAN3_TEXTURE

	retry_button.pressed.connect(_on_retry_pressed)

	setup_web_bridge()

	# INTRO TIMER
	intro_timer = Timer.new()
	intro_timer.wait_time = 7.0
	intro_timer.one_shot = true
	add_child(intro_timer)

	intro_timer.timeout.connect(next_intro)

	show_intro(0)
	
	ending_timer = Timer.new()
	ending_timer.one_shot = true
	ending_timer.timeout.connect(next_ending)
	add_child(ending_timer)


# =========================
# INTRO
# =========================

func show_intro(index: int):

	intro_index = index

	if intro_index == 0:
		intro_image.texture = INTRO1_IMAGE

	elif intro_index == 1:
		intro_image.texture = INTRO2_IMAGE

	intro_timer.start()


func next_intro():

	if intro_closed:
		return

	if intro_index == 0:
		show_intro(1)

	elif intro_index == 1:
		close_intro()


func close_intro():

	if intro_closed:
		return

	intro_closed = true

	intro_timer.stop()
	intro_panel.visible = false

	game_state = "driving"

	update_pose_card(POSE1_IMAGE, "MOVE")


func _input(event):
	var clicked = false

	if event is InputEventMouseButton:
		clicked = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		clicked = event.pressed

	if not clicked:
		return

	if click_sfx:
		click_sfx.play()

	if game_state == "intro":
		next_intro()
	elif game_state == "ending":
		next_ending()

# =========================
# CAR SFX
# =========================

func update_car_sfx(should_play: bool):

	if car_audio_wants_play == should_play:
		return

	car_audio_wants_play = should_play

	if car_audio_tween and car_audio_tween.is_running():
		car_audio_tween.kill()

	car_audio_tween = create_tween()

	if should_play:

		if not car_sfx.playing:
			car_sfx.volume_db = -40
			car_sfx.play()

		car_audio_tween.tween_property(
			car_sfx,
			"volume_db",
			0.0,
			0.35
		)

	else:

		if not car_sfx.playing:
			return

		car_audio_tween.tween_property(
			car_sfx,
			"volume_db",
			-40.0,
			0.4
		)

		car_audio_tween.tween_callback(car_sfx.stop)


# =========================
# MAIN PROCESS
# =========================

func _process(delta):

	if game_state != "driving":
		update_car_sfx(false)
		return

	var movement = ROAD_SPEED * delta

	var car_front = car.global_position.x + (
		car.texture.get_width() * car.global_scale.x / 2.0
	)

	# =========================
	# AFTER ALL PEDESTRIAN CROSSINGS
	# =========================

	if crossing_index >= zones.size():

		var final_rect = final_stop_zone.get_global_rect()

		var distance_to_start = final_rect.position.x - car_front
		var distance_to_end = final_rect.end.x - car_front

		# FINAL STOP CARD
		if distance_to_start <= POSE_WARNING_DISTANCE:
			update_pose_card(POSE3_IMAGE, "FINAL_STOP")
		else:
			update_pose_card(POSE1_IMAGE, "MOVE")

		# CAR SFX
		update_car_sfx(web_move_active and distance_to_end > 0)

		# MOVE
		if distance_to_end > 0 and web_move_active:

			var move_amount = min(movement, distance_to_end)

			road.position.x -= move_amount
			sky.position.x -= move_amount
			crossing_area.position.x -= move_amount
			pedestrians.position.x -= move_amount

			for tree in trees:
				tree.position.x -= move_amount
				
			for obj in road_objects:
				obj.position.x -= move_amount

		# FINAL STOP
		var inside_final_zone = (
			car_front >= final_rect.position.x
			and car_front <= final_rect.end.x
		)

		if inside_final_zone and web_final_stop_active:
			if not final_stop_triggered:
				start_final_animation()

		return

	# =========================
	# PEDESTRIAN CROSSING
	# =========================

	var zone = zones[crossing_index]
	var rect = zone.get_global_rect()

	# CAR SFX
	update_car_sfx(web_move_active)

	# MOVE
	if web_move_active:

		road.position.x -= movement
		sky.position.x -= movement
		crossing_area.position.x -= movement
		pedestrians.position.x -= movement

		for tree in trees:
			tree.position.x -= movement
			
		for obj in road_objects:
			obj.position.x -= movement

	# Update zone position after road movement
	rect = zone.get_global_rect()

	# GAME OVER
	if car_front > rect.end.x:
		game_over()
		return

	# POSE CARD
	if car_front >= rect.position.x - POSE_WARNING_DISTANCE:
		update_pose_card(POSE2_IMAGE, "STOP")
	else:
		update_pose_card(POSE1_IMAGE, "MOVE")

	# STOP
	if car_front >= rect.position.x and web_stop_active:

		if car_front <= rect.end.x:
			start_crossing()


# =========================
# POSE CARD ANIMATION
# =========================

func update_pose_card(image: Texture2D, card_name: String):

	if current_pose_card == card_name:
		return

	current_pose_card = card_name

	pose_sfx.play()

	pose_image.texture = image
	pose_instruction.visible = true

	if pose_tween and pose_tween.is_running():
		pose_tween.kill()

	pose_instruction.pivot_offset = pose_instruction.size / 2

	pose_instruction.scale = Vector2(0.75, 0.75)
	pose_instruction.modulate.a = 0.0

	pose_tween = create_tween()
	pose_tween.set_parallel(true)

	pose_tween.tween_property(
		pose_instruction,
		"scale",
		Vector2.ONE,
		0.25
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	pose_tween.tween_property(
		pose_instruction,
		"modulate:a",
		1.0,
		0.2
	)


# =========================
# START PEDESTRIAN CROSSING
# =========================

func start_crossing():

	game_state = "crossing"

	update_car_sfx(false)
	pedestrian_sfx.play()

	active_pedestrian = pedestrian_list[crossing_index]

	var target_y = PEDESTRIAN_TARGETS[crossing_index]

	var tween = create_tween()

	tween.tween_property(
		active_pedestrian,
		"position:y",
		target_y,
		CROSSING_DURATION
	)

	tween.finished.connect(finish_crossing)


# =========================
# FINISH PEDESTRIAN CROSSING
# =========================

func finish_crossing():

	crossed[crossing_index] = true

	await get_tree().create_timer(0.5).timeout

	var fade_tween = create_tween()

	fade_tween.tween_property(
		active_pedestrian,
		"modulate:a",
		0.0,
		0.6
	)

	await fade_tween.finished

	active_pedestrian.visible = false

	crossing_index += 1

	game_state = "driving"

	update_pose_card(POSE1_IMAGE, "MOVE")

	if crossing_index >= zones.size():
		print("All crossings completed!")


# =========================
# GAME OVER
# =========================

func game_over():

	if game_state == "game_over":
		return

	game_state = "game_over"

	update_car_sfx(false)

	pose_instruction.visible = false
	current_pose_card = ""

	game_over_panel.visible = true

	gameover_sfx.play()

	print("GAME OVER!")


# =========================
# RETRY
# =========================

func _on_retry_pressed():

	get_tree().reload_current_scene()


# =========================
# FINAL STOP ANIMATION
# =========================

func start_final_animation():

	final_stop_triggered = true
	is_finishing = true

	game_state = "finishing"

	update_car_sfx(false)

	var target_x = finish_point.global_position.x + 3820.0

	var tween = create_tween()

	tween.tween_property(
		car,
		"global_position:x",
		target_x,
		2.0
	)

	tween.finished.connect(finish_game)


# =========================
# WIN
# =========================

func finish_game():
	game_state = "ending"
	ending_closed = false
	ending_index = 0

	update_car_sfx(false)
	pose_instruction.visible = false
	current_pose_card = ""

	outro_sfx.play()
	show_ending(0)

	print("YOU WIN!")

# =========================
# WEB COMMUNICATION
# =========================

func setup_web_bridge():

	if not OS.has_feature("web"):
		return

	var window = JavaScriptBridge.get_interface("window")

	_js_message_callback = JavaScriptBridge.create_callback(
		_on_web_message
	)

	window.addEventListener("message", _js_message_callback)


func _on_web_message(args: Array):

	if args.is_empty():
		return

	var event = args[0]
	var message_string = event.data

	if typeof(message_string) != TYPE_STRING:
		print("INVALID MESSAGE TYPE: ", typeof(message_string))
		return

	var message = JSON.parse_string(message_string)

	if typeof(message) != TYPE_DICTIONARY:
		print("INVALID JSON MESSAGE: ", message_string)
		return

	if message.get("type", "") != "pose":
		return

	var pose = str(message.get("pose", ""))

	web_move_active = pose == "move"
	web_stop_active = pose == "stop"
	web_final_stop_active = pose == "final stop"

	print("POSE RECEIVED: ", pose)

func show_ending(index: int):
	ending_index = index
	ending_image.texture = ENDING_IMAGES[ending_index]
	outro_panel.visible = true

	if ending_index == 0:
		ending_timer.start(7.0)
	else:
		ending_timer.stop()


func next_ending():
	if ending_closed:
		return

	ending_timer.stop()

	if ending_index == 0:
		show_ending(1)
	else:
		# Ending 2 tetap ditampilkan
		ending_timer.stop()


func close_ending():
	ending_closed = true
	ending_timer.stop()
	outro_panel.visible = false
	game_state = "finished"

	print("ENDING FINISHED")
