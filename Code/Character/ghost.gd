extends CharacterBody2D


const SPEED = 300.0
const JUMP_VELOCITY = -600.0
const POGO_VELOCITY := -500.0
const GRAVITY := 1100
const FALL_GRAVITY := 1700

const dashSpeed := 900.0
const dashTime := 0.2
const dashCooldown := 0.5

const jumpTime := 0.1

var isAlive = true

var knockback: Vector2 = Vector2.ZERO
var knockbackTimer: float = 0.0

var facing := 1.0
var hitEnemies: Array = []

var canDoubleJump := true
var didDoubleJump := false
var isJumping := false
var jumpTimer := 0.0

var canDash := true
var dashTimer := 0.0
var dashCooldownTimer := 0.0
var dashDirection := 1.0

#Coyote time
@onready var CoyoteTimer: Timer = $CoyoteTimer
var CoyoteTimeActivated: bool = false
var wasonFloor := false

var isDead: bool = false

func _ready() -> void:
	Engine.set_time_scale(1)
	$JumpPoofParticles.one_shot = true
	$FadeCanvasLayer/Black.visible = true
	await get_tree().create_timer(.3).timeout
	$ScreenFade.active = true
	$ScreenFade.play("FadeOut")

func get_current_gravity():
	if velocity.y < 0:
		return GRAVITY
	return FALL_GRAVITY

# extra effects. might use in the future
#func jump():
	#$JumpSplash.visible = true
	#$JumpWoosh.visible = true
	#$JumpSplash.global_position = $GhostSprite2D.global_position + Vector2(0, 16)
	#$JumpWoosh.global_position = $GhostSprite2D.global_position + Vector2(0, -5)
	#$JumpSplash.play("default")
	#$JumpWoosh.play("default")

func startJumpEffects() -> void:
	$JumpTrailParticles.restart()
	$JumpPoofParticles.restart()
	jumpTimer = jumpTime
func stopJumpEffects() -> void:
	$JumpTrailParticles.emitting = false
	$JumpPoofParticles.emitting = false
	jumpTimer = 0.0
	
func playDashAnim() -> void:
	var frames: SpriteFrames = $GhostSprite2D.sprite_frames
	if not frames.has_animation("Dash"):
		return
	var length := frames.get_frame_count("Dash") / frames.get_animation_speed("Dash")
	$GhostSprite2D.play("Dash", length / dashTime)
func hit() -> void:
	if $Invincible.is_stopped():
		$HpBar.hit(1)
		$Invincible.start()
		Engine.set_time_scale(0.1)
		await get_tree().create_timer(0.02).timeout
		Engine.set_time_scale(1)
		if isDead:
			return
		else:
			$TakeDamageParticles.emitting = true
			$ScreenFade.play("flicker")
	
# heals player
func foodPickup():
	$HpBar.heal(2)

# plays death anim
func die() -> void:
	if isDead:
		return
	$ScreenFade.stop()
	isDead = true
	isAlive = false
	stopJumpEffects()
	
	$GhostSprite2D.stop()
	$GhostSprite2D.play("Death")
	await get_tree().create_timer(0.4).timeout
	$ScreenFade.active = true
	$ScreenFade.play("Fade")
	Engine.set_time_scale(1)
	await get_tree().create_timer(.9).timeout
	get_tree().reload_current_scene()
	
func _physics_process(delta: float) -> void:
	if isDead:
		return
		
	if jumpTimer > 0.0:
		jumpTimer -= delta
		if jumpTimer <= 0.0:
			stopJumpEffects()
	#gravity
	if not is_on_floor():
		velocity.y += get_current_gravity() * delta
	
	# jump
	if Input.is_action_just_pressed("Jump"):
		$JumpBufferTime.start()
	if (wasonFloor or not CoyoteTimer.is_stopped()) and not $JumpBufferTime.is_stopped():
		velocity.y = JUMP_VELOCITY
		$JumpBufferTime.stop()
		CoyoteTimer.stop()
		dashTimer = 0.0
		isJumping = true
		didDoubleJump = false
	
		$GhostSprite2D.play("Jump")
		startJumpEffects()
	# double jump
	elif Input.is_action_just_pressed("Jump") and canDoubleJump and not is_on_floor():
		canDoubleJump = false
		didDoubleJump = true
		isJumping = true
		velocity.y = JUMP_VELOCITY
		$JumpBufferTime.stop()
		dashTimer = 0.0
		$GhostSprite2D.stop()
		$GhostSprite2D.play("DoubleJump")
		startJumpEffects()
	
	if Input.is_action_just_released("Jump") and isJumping and velocity.y < 0:
		velocity.y = max(velocity.y, JUMP_VELOCITY / 4)
		isJumping = false
	# Move
	var direction := Input.get_axis("Left", "Right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# dash
	dashCooldownTimer -= delta
	if Input.is_action_just_pressed("Dash") and canDash and dashCooldownTimer <= 0.0:
		canDash = false
		dashTimer = dashTime
		dashCooldownTimer = dashCooldown
		dashDirection = signf(direction) if direction else facing
		playDashAnim()
	if dashTimer > 0.0:
		dashTimer -= delta
		velocity = Vector2(dashDirection * dashSpeed, 0)
			
	#knockback
	if knockbackTimer > 0.0:
		velocity = knockback
		knockbackTimer -= delta
		if knockbackTimer <= 0.0:
			knockback = Vector2.ZERO
	
	move_and_slide()

	if not wasonFloor and is_on_floor():
		$ImpactParticles.restart()
		stopJumpEffects()
			
	if is_on_floor():
		canDoubleJump = true
		canDash = true
		didDoubleJump = false
		isJumping = false

	# attack
	var attacking: bool = $GhostSprite2D.animation.ends_with("Attack") and $GhostSprite2D.is_playing()
	if Input.is_action_just_pressed("Attack") and not attacking:
		if Input.is_action_pressed("ui_up"):
			$GhostSprite2D.play("RunUpAttack" if direction and is_on_floor() else "UpAttack")
		elif Input.is_action_pressed("ui_down") and not is_on_floor():
			$GhostSprite2D.play("DownAttack")
		elif direction and is_on_floor():
			$GhostSprite2D.play("RunAttack")
		else:
			$GhostSprite2D.play("Attack")
		attacking = true
		hitEnemies.clear()
	
	# Turn effect anim player
	if direction and signf(direction) != facing:
		facing = signf(direction)
		if is_on_floor() and not attacking and dashTimer <= 0.0:
			$GhostSprite2D.play("TurnLeft" if facing < 0 else "TurnRight")
	var turning: bool = is_on_floor() and $GhostSprite2D.animation.begins_with("Turn") and $GhostSprite2D.is_playing()
	$GhostSprite2D.flip_h = facing < 0 and not turning
	
	# attack hit
	if attacking:
		var attack_box: Area2D = $Attack/Right if facing > 0 else $Attack/Left
		if $GhostSprite2D.animation.ends_with("UpAttack"):
			attack_box = $Attack/Up
		elif $GhostSprite2D.animation == "DownAttack":
			attack_box = $Attack/Down
		for body in attack_box.get_overlapping_bodies():
			if body.is_in_group("enemy") and not body in hitEnemies:
				hitEnemies.append(body)
				body.hit(1)
				if $GhostSprite2D.animation == "DownAttack":
					velocity.y = POGO_VELOCITY
					canDoubleJump = true
					canDash = true
					didDoubleJump = false
					isJumping = false
		
	# Animations
	if attacking:
		$MoveParticles.emitting = direction != 0 and is_on_floor()
	elif dashTimer > 0.0:
		$MoveParticles.emitting = false
		if $GhostSprite2D.animation != "Dash":
			playDashAnim()
	elif not is_on_floor() and didDoubleJump:
		$MoveParticles.emitting = false
		if $GhostSprite2D.animation != "DoubleJump":
			$GhostSprite2D.animation = "DoubleJump"
			$GhostSprite2D.frame = $GhostSprite2D.sprite_frames.get_frame_count("DoubleJump") - 1
	elif not is_on_floor():
		$MoveParticles.emitting = false
	
		if velocity.y < 0:
			if $GhostSprite2D.animation != "Jump":
				$GhostSprite2D.play("Jump")
		
			if Input.is_action_pressed("Jump") and $GhostSprite2D.frame >= 1:
				$GhostSprite2D.frame = 1
				$GhostSprite2D.pause()
	
			if Input.is_action_just_released("Jump"):
				$GhostSprite2D.frame = 1
				$GhostSprite2D.play("Jump")
		else:
			if $GhostSprite2D.animation != "Jump":
				$GhostSprite2D.play("Jump")
			$GhostSprite2D.frame = 2
			$GhostSprite2D.pause()
	elif direction:
		if not turning:
			$GhostSprite2D.play("Move")
		$MoveParticles.emitting = true
	else:
		if not turning:
			$GhostSprite2D.play("Idle")
		$MoveParticles.emitting = false
	
	if wasonFloor and not is_on_floor() and velocity.y >= 0:
		CoyoteTimer.start()

	wasonFloor = is_on_floor()
	
# knockback on hit
func applyKnockback(direction: Vector2, force: float, knockback_duration: float) -> void:
	knockback = direction * force
	knockbackTimer = knockback_duration
	dashTimer = 0.0
	isJumping = false
