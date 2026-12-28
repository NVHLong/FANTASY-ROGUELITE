extends Node
## Shared WebGL2 DeviceOrientation (Gyroscope) reader for Hero/Skin card parallax.
## - Initializes a single JS bridge once (guarded by window.__voTiltReady) — ZERO per-frame eval().
## - Throttles orientation updates (~28 Hz) in JS and pushes normalized tilt via JavaScriptBridge callback.
## - Supports iOS 13+ Safari DeviceOrientationEvent.requestPermission() inside real DOM user gestures.
## - Calibrates neutral hold angle via recalibrate(), maps +-16 deg -> [-1, 1] with 0.03 deadzone & smooth LPF.
## - Safe no-op returning Vector2.ZERO on Desktop / non-web builds (0 errors, 0 warnings).

signal status_changed

const MAX_ANGLE_DEG := 16.0
const DEADZONE := 0.03
const SMOOTH_SPEED := 10.0

var enabled := true
var has_sensor_data := false
var needs_permission := false
var permission_state := "unsupported" # unsupported | prompt | granted | denied | active

var _raw_beta := 0.0
var _raw_gamma := 0.0
var _origin_beta := 0.0
var _origin_gamma := 0.0
var _calibrated := false

var _target_tilt := Vector2.ZERO
var _smoothed_tilt := Vector2.ZERO

# Strong references kept alive for WebGL2 JS callbacks (prevents GC)
var _js_orient_cb: Variant = null
var _js_perm_cb: Variant = null
var _js_tilt_api: Variant = null
var _web_ready := false


func _ready() -> void:
	if OS.has_feature("web") and ClassDB.class_exists(&"JavaScriptBridge"):
		_init_web_bridge()


func _process(delta: float) -> void:
	var goal := _target_tilt if (enabled and has_sensor_data) else Vector2.ZERO
	if _smoothed_tilt.distance_squared_to(goal) < 0.000001:
		_smoothed_tilt = goal
		return
	var alpha := 1.0 - exp(-SMOOTH_SPEED * delta)
	_smoothed_tilt = _smoothed_tilt.lerp(goal, alpha)


func is_active() -> bool:
	return enabled and has_sensor_data


func get_tilt() -> Vector2:
	return _smoothed_tilt if is_active() else Vector2.ZERO


func should_show_tilt_button() -> bool:
	if not _web_ready:
		return false
	return needs_permission or has_sensor_data


func get_button_label() -> String:
	if needs_permission and permission_state != "granted" and permission_state != "active":
		return "TILT" if permission_state != "denied" else "TILT OFF"
	return "TILT ON" if enabled else "TILT OFF"


func is_button_active_visual() -> bool:
	if needs_permission and permission_state != "granted" and permission_state != "active":
		return false
	return enabled and has_sensor_data


func recalibrate() -> void:
	if has_sensor_data:
		_origin_beta = _raw_beta
		_origin_gamma = _raw_gamma
		_calibrated = true
		_target_tilt = Vector2.ZERO
	else:
		_calibrated = false
		_target_tilt = Vector2.ZERO


func arm_ios_gesture(active: bool) -> void:
	if not _web_ready or _js_tilt_api == null:
		return
	_js_tilt_api.setGestureArmed(active)


func toggle_or_request() -> void:
	if not _web_ready:
		return
	if needs_permission and permission_state != "granted" and permission_state != "active":
		if _js_tilt_api != null:
			_js_tilt_api.requestPermission()
		recalibrate()
		status_changed.emit()
		return
	enabled = not enabled
	if enabled:
		recalibrate()
	status_changed.emit()


func _init_web_bridge() -> void:
	_js_orient_cb = JavaScriptBridge.create_callback(_on_js_orientation)
	_js_perm_cb = JavaScriptBridge.create_callback(_on_js_permission)
	var win := JavaScriptBridge.get_interface("window")
	if win == null:
		return
	win.__voTiltOnOrient = _js_orient_cb
	win.__voTiltOnPerm = _js_perm_cb

	var js := """
	(function() {
		if (!window.__voTiltReady) {
			window.__voTiltReady = true;
			var hasReqPerm = (typeof DeviceOrientationEvent !== 'undefined' && typeof DeviceOrientationEvent.requestPermission === 'function');
			var isTouchLike = (typeof window !== 'undefined') && (
				('ontouchstart' in window) ||
				(typeof navigator !== 'undefined' && navigator.maxTouchPoints > 0) ||
				(window.matchMedia && window.matchMedia('(pointer: coarse)').matches)
			);
			var isIOS = (typeof navigator !== 'undefined') && (/iPad|iPhone|iPod/.test(navigator.userAgent || '') || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1));
			var state = {
				listening: false,
				gestureArmed: false,
				needsPerm: Boolean(hasReqPerm && (isIOS || isTouchLike)),
				hasReqPerm: hasReqPerm,
				supported: (typeof window !== 'undefined' && 'DeviceOrientationEvent' in window),
				permState: 'unsupported',
				lastPushMs: 0,
				lastBeta: null,
				lastGamma: null,
				eventCount: 0
			};
			if (!state.supported) {
				state.permState = 'unsupported';
			} else if (state.needsPerm) {
				state.permState = 'prompt';
			} else {
				state.permState = 'granted';
			}

			function onOrient(ev) {
				if (ev == null) return;
				var b = ev.beta;
				var g = ev.gamma;
				if (typeof b !== 'number' || typeof g !== 'number' || !isFinite(b) || !isFinite(g)) return;
				state.lastBeta = b;
				state.lastGamma = g;
				state.eventCount++;
				var now = (typeof performance !== 'undefined' && performance.now) ? performance.now() : Date.now();
				if (state.eventCount > 1 && (now - state.lastPushMs) < 34) return;
				state.lastPushMs = now;
				if (window.__voTiltOnOrient) {
					try { window.__voTiltOnOrient(b, g); } catch (e) {}
				}
			}

			function attachListener() {
				if (state.listening) return;
				state.listening = true;
				window.addEventListener('deviceorientation', onOrient, true);
			}

			function notifyPerm(p) {
				state.permState = p;
				if (window.__voTiltOnPerm) {
					try { window.__voTiltOnPerm(p, state.needsPerm ? 1 : 0); } catch (e) {}
				}
			}

			function requestPerm() {
				if (!state.supported) {
					notifyPerm('unsupported');
					return;
				}
				if (!state.hasReqPerm) {
					attachListener();
					notifyPerm('granted');
					return;
				}
				if (state.permState === 'granted') {
					attachListener();
					notifyPerm('granted');
					return;
				}
				try {
					var res = DeviceOrientationEvent.requestPermission();
					if (res && typeof res.then === 'function') {
						res.then(function(r) {
							if (r === 'granted') {
								attachListener();
								notifyPerm('granted');
							} else {
								notifyPerm('denied');
							}
						}).catch(function() {
							notifyPerm('prompt');
						});
					}
				} catch (e) {
					notifyPerm('prompt');
				}
			}

			function onGesture() {
				if (!state.gestureArmed || !state.needsPerm) return;
				if (state.permState === 'granted' || state.permState === 'denied') return;
				requestPerm();
			}

			// Always attach passive listener when supported (iOS 13+ simply withholds events until requestPermission resolves 'granted',
			// while Android Chrome & desktop/Playwright immediately deliver real/simulated DeviceOrientationEvents).
			if (state.supported) {
				attachListener();
			}
			if (state.needsPerm) {
				window.addEventListener('touchend', onGesture, { passive: true });
				window.addEventListener('pointerup', onGesture, { passive: true });
			}

			window.__voTilt = {
				requestPermission: requestPerm,
				setGestureArmed: function(flag) { state.gestureArmed = !!flag; },
				getState: function() { return state; }
			};
		}
		var st = window.__voTilt.getState();
		if (window.__voTiltOnPerm) {
			try { window.__voTiltOnPerm(st.permState, st.needsPerm ? 1 : 0); } catch (e) {}
		}
	})();
	"""
	JavaScriptBridge.eval(js, true)
	_js_tilt_api = JavaScriptBridge.get_interface("__voTilt")
	_web_ready = (_js_tilt_api != null)


func _on_js_permission(args: Array) -> void:
	if args.size() < 2:
		return
	var p := str(args[0])
	var needs := int(args[1]) != 0
	var changed := (permission_state != p) or (needs_permission != needs)
	permission_state = p
	needs_permission = needs
	if p == "granted":
		enabled = true
	if changed:
		status_changed.emit()


func _on_js_orientation(args: Array) -> void:
	if args.size() < 2:
		return
	var beta := float(args[0])
	var gamma := float(args[1])
	if is_nan(beta) or is_inf(beta) or is_nan(gamma) or is_inf(gamma):
		return

	_raw_beta = beta
	_raw_gamma = gamma
	var first_sample := not has_sensor_data
	has_sensor_data = true
	if permission_state != "active":
		permission_state = "active"
		first_sample = true

	if not _calibrated:
		_origin_beta = beta
		_origin_gamma = gamma
		_calibrated = true
		_target_tilt = Vector2.ZERO
	else:
		var d_gamma := wrapf(gamma - _origin_gamma, -180.0, 180.0)
		var d_beta := wrapf(beta - _origin_beta, -180.0, 180.0)
		var nx := _apply_deadzone(clampf(d_gamma / MAX_ANGLE_DEG, -1.0, 1.0))
		var ny := _apply_deadzone(clampf(d_beta / MAX_ANGLE_DEG, -1.0, 1.0))
		_target_tilt = Vector2(nx, ny)

	if first_sample:
		status_changed.emit()


static func _apply_deadzone(v: float) -> float:
	var a := absf(v)
	if a <= DEADZONE:
		return 0.0
	return signf(v) * ((a - DEADZONE) / (1.0 - DEADZONE))
