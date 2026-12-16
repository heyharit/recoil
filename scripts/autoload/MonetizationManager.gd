extends Node

## Ethical Hybrid Monetization & Ad/IAP Bridge for RECOIL
## - Zero ads on Stages 01-08 (Campaign onboarding) and never in VS multiplayer or Retry/Undo.
## - Rewarded Ads: +2 Hints (after 3 daily free), Daily Streak Saver, 15-Min Theme Trial.
## - Paced Interstitials: >= 180s cooldown, post-clear only ("NEXT STAGE ->"), skipped for RECOIL PRO.
## - IAP: RECOIL PRO ($2.99) unlocks all themes + unlimited hints + 0 ads; Ink Collector Pack ($0.99).

signal entitlements_changed()
signal hints_changed(remaining: int)
signal ad_overlay_requested(kind: String, placement: String, detail: String, callback: Callable)

const SKU_PRO: String = "recoil_pro_unlock"
const SKU_COLLECTOR_PACK: String = "recoil_collector_ink_pack"
const INTERSTITIAL_COOLDOWN_SEC: int = 180
const ONBOARDING_AD_FREE_STAGES: int = 8
const THEME_TRIAL_SEC: int = 900
const DAILY_FREE_HINTS: int = 3
const REWARD_HINTS_GRANT: int = 2

## Fill these real AdMob unit IDs before Google Play production release:
var admob_app_id: String = ""
var admob_rewarded_unit_id: String = ""
var admob_interstitial_unit_id: String = ""

var _last_interstitial_unix: int = 0
var _billing_plugin: Object = null
var _admob_plugin: Object = null
var _pending_reward_cb: Callable = Callable()
var _pending_reward_placement: String = ""
var _pending_interstitial_cb: Callable = Callable()

func _ready() -> void:
	ensure_daily_hint_reset()
	_detect_native_plugins()

func _detect_native_plugins() -> void:
	if Engine.has_singleton("GodotPlayBilling"):
		_billing_plugin = Engine.get_singleton("GodotPlayBilling")
		if _billing_plugin.has_signal("purchases_updated"):
			_billing_plugin.connect("purchases_updated", _on_play_purchases_updated)
		if _billing_plugin.has_signal("connected"):
			_billing_plugin.connect("connected", func(): _billing_plugin.call("queryPurchases", "inapp"))
		if _billing_plugin.has_method("startConnection"):
			_billing_plugin.call("startConnection")
	if Engine.has_singleton("PoingGodotAdMob"):
		_admob_plugin = Engine.get_singleton("PoingGodotAdMob")

func is_native_billing_ready() -> bool:
	return _billing_plugin != null

func is_native_ads_ready() -> bool:
	return _admob_plugin != null and not admob_rewarded_unit_id.is_empty()

func is_pro() -> bool:
	return SaveProgress.is_pro

func has_collector_pack() -> bool:
	return SaveProgress.is_pro or SaveProgress.collector_pack_owned

func is_theme_trial_active(tid: String) -> bool:
	if SaveProgress.trial_theme_id != tid or tid.is_empty():
		return false
	return int(Time.get_unix_time_from_system()) < SaveProgress.trial_expires_unix

func get_trial_remaining_sec(tid: String) -> int:
	if not is_theme_trial_active(tid):
		return 0
	return maxi(0, SaveProgress.trial_expires_unix - int(Time.get_unix_time_from_system()))

func is_theme_unlocked(theme_dict: Dictionary) -> bool:
	if is_pro():
		return true
	var tid: String = str(theme_dict.get("id", ""))
	if is_theme_trial_active(tid):
		return true
	if str(theme_dict.get("pack", "")) == "collector":
		return SaveProgress.collector_pack_owned
	return SaveProgress.get_total_stars() >= int(theme_dict.get("stars", 0))

func ensure_daily_hint_reset() -> void:
	var today: String = LevelBank.get_daily_date_key()
	if SaveProgress.hint_reset_date != today:
		SaveProgress.hint_reset_date = today
		SaveProgress.free_hints_remaining = DAILY_FREE_HINTS
		SaveProgress.save_data()

func get_hints_remaining() -> int:
	if is_pro():
		return 999
	ensure_daily_hint_reset()
	return maxi(0, SaveProgress.free_hints_remaining)

func can_use_free_hint() -> bool:
	return is_pro() or get_hints_remaining() > 0

func consume_hint() -> bool:
	if is_pro():
		return true
	ensure_daily_hint_reset()
	if SaveProgress.free_hints_remaining <= 0:
		return false
	SaveProgress.free_hints_remaining -= 1
	SaveProgress.save_data()
	hints_changed.emit(SaveProgress.free_hints_remaining)
	return true

func should_show_interstitial(lvl_idx: int, play_mode: int) -> bool:
	if is_pro():
		return false
	# Keep Stages 01-08 (indices 0..7) strictly ad-free and never interrupt VS multiplayer
	if play_mode == 0 and lvl_idx < ONBOARDING_AD_FREE_STAGES:
		return false
	if play_mode == 5:
		return false
	var now: int = int(Time.get_unix_time_from_system())
	if _last_interstitial_unix > 0 and (now - _last_interstitial_unix) < INTERSTITIAL_COOLDOWN_SEC:
		return false
	return true

func trigger_post_stage_interstitial(lvl_idx: int, play_mode: int, on_closed: Callable) -> bool:
	if not is_native_ads_ready():
		if on_closed.is_valid():
			on_closed.call()
		return false
	if not should_show_interstitial(lvl_idx, play_mode):
		if on_closed.is_valid():
			on_closed.call()
		return false
	_last_interstitial_unix = int(Time.get_unix_time_from_system())
	_pending_interstitial_cb = on_closed
	_admob_plugin.call("show_interstitial")
	return true

func request_rewarded_ad(placement: String, on_reward: Callable, detail: String = "") -> void:
	_pending_reward_placement = placement
	_pending_reward_cb = on_reward
	if _admob_plugin != null and not admob_rewarded_unit_id.is_empty():
		_admob_plugin.call("show_rewarded_ad")
		return
	if DisplayServer.get_name() != "headless" and ad_overlay_requested.get_connections().size() > 0:
		ad_overlay_requested.emit("rewarded", placement, detail, on_reward)
	else:
		complete_rewarded_ad(placement, on_reward)

func complete_rewarded_ad(placement: String, callback: Callable = Callable()) -> void:
	var cb := callback if callback.is_valid() else _pending_reward_cb
	_pending_reward_cb = Callable()
	if placement == "hints":
		SaveProgress.free_hints_remaining += REWARD_HINTS_GRANT
		SaveProgress.save_data()
		hints_changed.emit(get_hints_remaining())
	elif placement == "streak_saver":
		SaveProgress.activate_streak_saver(LevelBank.get_daily_date_key())
	if cb.is_valid():
		cb.call()

func start_theme_trial(tid: String) -> void:
	SaveProgress.trial_theme_id = tid
	SaveProgress.trial_expires_unix = int(Time.get_unix_time_from_system()) + THEME_TRIAL_SEC
	InkTheme.set_theme_id(tid)
	SaveProgress.save_data()
	entitlements_changed.emit()

func purchase_pro() -> bool:
	if _billing_plugin != null and _billing_plugin.has_method("purchase"):
		_billing_plugin.call("purchase", SKU_PRO)
		return true
	SaveProgress.is_pro = true
	SaveProgress.collector_pack_owned = true
	SaveProgress.save_data()
	entitlements_changed.emit()
	hints_changed.emit(get_hints_remaining())
	return true

func purchase_collector_pack() -> bool:
	if _billing_plugin != null and _billing_plugin.has_method("purchase"):
		_billing_plugin.call("purchase", SKU_COLLECTOR_PACK)
		return true
	SaveProgress.collector_pack_owned = true
	SaveProgress.save_data()
	entitlements_changed.emit()
	return true

func restore_purchases() -> void:
	if _billing_plugin != null and _billing_plugin.has_method("queryPurchases"):
		_billing_plugin.call("queryPurchases", "inapp")
	SaveProgress.save_data()
	entitlements_changed.emit()
	hints_changed.emit(get_hints_remaining())

func _on_play_purchases_updated(purchases: Array) -> void:
	for p in purchases:
		if not (p is Dictionary):
			continue
		var skus: Variant = p.get("skus", [])
		var is_purchased: bool = int(p.get("purchase_state", 0)) == 1
		if not is_purchased:
			continue
		if skus is Array:
			if skus.has(SKU_PRO):
				SaveProgress.is_pro = true
				SaveProgress.collector_pack_owned = true
			if skus.has(SKU_COLLECTOR_PACK):
				SaveProgress.collector_pack_owned = true
	SaveProgress.save_data()
	entitlements_changed.emit()
	hints_changed.emit(get_hints_remaining())
