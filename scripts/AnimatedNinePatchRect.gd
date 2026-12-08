## A custom variant of NinePatchRect that supports animation via a spritesheet texture.

class_name AnimatedNinePatchRect extends NinePatchRect

@export_category("Playback")
@export var fps:int = 30 ## Frames per second.
## Whether or not the animation is playing. [br]
## Setting this to [code]true[/code] will make the animation play automatically.
@export var playing:bool = true
## Play the animation in reverse.[br]
## Automatically toggles when the animation finishes if [param loop_mode] is set to [param PING_PONG].
@export var reversed:bool = false
enum loop_modes {
	ONE_SHOT, ## When the animation finishes, it will automatically stop playing.
	LOOP, ## When the animation ends, automatically replay the animation from the start.
	PING_PONG ## When either side of the animation finishes,
	}
@export var loop_mode:loop_modes = loop_modes.LOOP
## What frame the animation starts from. Typically keep this at [code]0[/code].
@export var starting_frame:int = 0 

@export_category("Spritesheet Setup")
## How many actual frames the spritesheet texture has. Many spritesheets have blank "frames". Typically don't include those in the frame count.[br][br]
## To easily find the frame count without counting them all: type [br][br]
## [code]( [Horizontal slices] * [Vertical slices] ) - [Blank frames] [/code][br]
## If you didn't know you can do calculations directly inside a number input, now you do!
@export var frames:int = 1
## [code]X[/code] is how many columns (Horizontal frames)  the spritesheet has,[br]
## [code]Y[/code] is how many rows (Vertical frames) the spritesheet has.
@export var slices:Vector2i = Vector2i(1,1)
## Margins is how many pixels thick the gap/border around the edges of the spritesheet is.
@export var margins:int = 0
## Gap size is how many pixels thick the gap between each of the frames is.
@export var gap_size:int = 0

var image_size:Vector2i = Vector2i(self.texture.get_size())
var gapless:bool = true
var cur_frame:int = 0
var cur_column:int = 0
var cur_row:int = 0
var passed_time:float = 0.0


## Returns [code]true[/code] if [param margins] and [param gap_size] are both set to [code]0[/code]. Otherwise, returns [code]false[/code]. [br]
## Does not check the texture itself. [br][br]
## Gapless is a thing to optimize performance by only including gap logic in the calculation IF there are gaps.
func detect_gapless()->void:
	if margins == 0 && gap_size == 0:
		gapless = true
	else:
		gapless = false
		
## Calculates what the current texture should be based on the given frame[br]
## Lord Jesus please make my brain work and actually figure this out without AI in Jesus name amen
func calculate_sprite(frame)->void:
	if gapless == true:
		cur_column = frame % slices.x
		cur_row = frame / slices.x
		region_rect.position.x = cur_column * int(region_rect.size.x)
		region_rect.position.y = cur_row * int(region_rect.size.y) # Alright Grok helped me with the row part i was stumped
	else:
		cur_column = frame % slices.x
		cur_row = frame / slices.x
		region_rect.position.x = cur_column * int(region_rect.size.x) + (cur_column * gap_size) + margins
		region_rect.position.y = cur_row * int(region_rect.size.y) + (cur_row * gap_size) + margins
		
	

func play(start_frame:int = -1)->void:
	playing = true
	if start_frame >= 0: cur_frame = start_frame
	else:
		if reversed == true: cur_frame = frames - 1
	while playing == true:
		var last_time:float = Time.get_ticks_msec()
		var time_til_next:float = 1.0 / float(fps)
		if reversed == false:
			match loop_mode:
				loop_modes.LOOP:
					if passed_time >= time_til_next:
						passed_time = fmod(passed_time, time_til_next)
						cur_frame = (cur_frame + 1) % frames
						calculate_sprite(cur_frame)
				loop_modes.ONE_SHOT:
					if cur_frame < (frames - 1):
						if passed_time >= time_til_next:
							passed_time = fmod(passed_time, time_til_next)
							cur_frame += 1
							calculate_sprite(cur_frame)
					else:
						playing = false
						return
				loop_modes.PING_PONG:
					if cur_frame < (frames - 1):
						if passed_time >= time_til_next:
							passed_time = fmod(passed_time, time_til_next)
							cur_frame += 1
							calculate_sprite(cur_frame)
					else:
						if passed_time >= time_til_next:
							calculate_sprite(cur_frame)
							reversed = true
		else:
			match loop_mode:
				
				loop_modes.LOOP:
					if passed_time >= time_til_next:
						passed_time = fmod(passed_time, time_til_next)
						if cur_frame > 0:
							cur_frame -= 1
						else: cur_frame = frames - 1
						calculate_sprite(cur_frame)
						
				loop_modes.ONE_SHOT:
					if cur_frame > 0:
						if passed_time >= time_til_next:
							passed_time = fmod(passed_time, time_til_next)
							cur_frame -= 1
							calculate_sprite(cur_frame)
					else:
						playing = false
						calculate_sprite(cur_frame + 1)
						return
						
				loop_modes.PING_PONG:
					if cur_frame > 0:
						if passed_time >= time_til_next:
							passed_time = fmod(passed_time, time_til_next)
							if cur_frame > 0:
								cur_frame -= 1
							else: cur_frame = frames - 1
							calculate_sprite(cur_frame)
					else:
						if passed_time >= time_til_next:
							calculate_sprite(cur_frame)
							reversed = false
		await get_tree().process_frame
		var delta = (Time.get_ticks_msec() - last_time) * 0.001
		passed_time += delta
		

func _ready() -> void:
	detect_gapless()
	play()
	self.texture_changed.connect(detect_gapless)
