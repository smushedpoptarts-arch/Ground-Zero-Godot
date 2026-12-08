extends Node2D

## LIT lighting addon is removed from this project: its receiver shader fails to
## compile on GL Compatibility ("undefined variable screen_uv_to_sdf") and turned
## every sprite it touched black. This node stays in the scene as a no-op so the
## rest of the project keeps its node paths; nothing here lights anything.
