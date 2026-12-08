extends Node

## Which game you are playing. Set by the main menu before the run scene loads,
## read by main.gd, so one scene serves both the campaign and survival.

const CAMPAIGN := 0
const SURVIVAL := 1

var mode: int = CAMPAIGN


func is_survival() -> bool:
	return mode == SURVIVAL
