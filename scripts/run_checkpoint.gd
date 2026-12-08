extends Node

## The run's checkpoint: which level to start at when the player resumes.
##
## It lives outside the run scene on purpose. Resuming reloads scenes/main.tscn,
## so anything held inside the run would be gone by the time the level manager
## asks what level to build. This node survives that reload.
##
## Level 1 always sets a checkpoint like every other level, so dying on level 1
## puts the player back at the start of level 1 and nothing is a special case.

## The level to start at. 1 until a level is cleared.
var level: int = 1

## True while a resume is in flight, so the level manager knows to start at
## `level` instead of resetting to 1.
var resuming: bool = false


func _ready() -> void:
	# Autoloads are built before the first scene, so there is nothing to restore.
	pass


## Called by the level manager the moment a level is cleared: the next level is
## what the player comes back to.
func set_checkpoint(next_level: int) -> void:
	level = maxi(next_level, 1)


## A brand new run from the main menu starts at level 1 with nothing banked.
func reset() -> void:
	level = 1
	resuming = false


## Dying: remember where to go back to and mark the reload as a resume.
func arm_resume() -> void:
	resuming = true


## Read by the level manager on the first frame of a run, then cleared, so a
## later normal start cannot inherit it.
func take_resume_level() -> int:
	if not resuming:
		return 0
	resuming = false
	return level
