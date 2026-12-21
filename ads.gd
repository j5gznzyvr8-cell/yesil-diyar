extends Node
## Ödüllü reklamlar (Google AdMob, Poing Studios eklentisi). Eklentiyi GitHub derlemesi indirir;
## eklenti yoksa main.gd bu dosyayı hiç yüklemez ve oyun reklamsız çalışır.
## Reklam yalnızca oyuncu isteyip düğmeye basınca gösterilir.

## Yayına çıkana kadar true kalmalı: Google'ın test reklamları gösterilir.
## Gerçek reklamlara kendin tıklarsan AdMob hesabı kapanabilir.
const TEST_ADS := true

const UNITS := {"Android": "ca-app-pub-9762526867974155/8400753554", "iOS": "ca-app-pub-9762526867974155/3148426878"}
const TEST_UNITS := {"Android": "ca-app-pub-3940256099942544/5224354917", "iOS": "ca-app-pub-3940256099942544/1712485313"}

const EXPIRE := 3000.0      # reklam bir saatte bayatlar; 50 dakikada yenilenir

var sdk_on := false
var loading := false
var showing := false
var earned := false
var ad: RewardedAd = null
var loader: RewardedAdLoader = null
var ad_t := 0.0
var load_t := 0.0
var retry_t := -1.0
var retry_n := 0
var close_t := -1.0
var on_done := Callable()


func _ready() -> void:
	_start.call_deferred()


## Bilgisayarda ve GitHub denemesinde eklentinin sahte reklamı kullanılır
func _unit() -> String:
	var os := OS.get_name()
	if os != "Android" and os != "iOS":
		os = "Android" if OS.has_feature("editor") else ""
	if os == "":
		return ""
	var u: Dictionary = TEST_UNITS if TEST_ADS else UNITS
	return str(u[os])


# ------------------------------------------------------------ izin (Avrupa ve iPhone)
func _start() -> void:
	if _unit() == "":
		return
	if not Engine.has_singleton("PoingGodotAdMobConsentInformation"):
		_init_sdk()
		return
	MobileAds.set_ios_app_pause_on_background(true)
	UserMessagingPlatform.consent_information.update(ConsentRequestParameters.new(), _consent_updated, _consent_failed)


func _consent_updated() -> void:
	var ci: ConsentInformation = UserMessagingPlatform.consent_information
	if ci.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED and ci.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(_form_loaded, _consent_failed)
	else:
		_after_consent()


func _form_loaded(form: ConsentForm) -> void:
	form.show(_form_closed)


func _form_closed(_e: FormError) -> void:
	_after_consent()


func _consent_failed(_e: FormError) -> void:
	_after_consent()


## İzin gerekiyorsa ve verilmediyse gerçek reklam istenmez
func _after_consent() -> void:
	var st: int = UserMessagingPlatform.consent_information.get_consent_status()
	if TEST_ADS or st == ConsentInformation.ConsentStatus.NOT_REQUIRED or st == ConsentInformation.ConsentStatus.OBTAINED:
		_init_sdk()


## Avrupa'daki oyuncular iznini sonradan değiştirebilmeli (Hakkında ekranındaki düğme)
func privacy_needed() -> bool:
	if not Engine.has_singleton("PoingGodotAdMobConsentInformation"):
		return false
	var st: int = UserMessagingPlatform.consent_information.get_privacy_options_requirement_status()
	return st == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy() -> void:
	UserMessagingPlatform.show_privacy_options_form(_form_closed)


# ------------------------------------------------------------ yükleme
func _init_sdk() -> void:
	if sdk_on:
		return
	sdk_on = true
	retry_t = 15.0      # hazır haberi gelmezse yine de dene
	var l := OnInitializationCompleteListener.new()
	l.on_initialization_complete = _sdk_ready
	MobileAds.initialize(l)


func _sdk_ready(_s: InitializationStatus) -> void:
	var cfg := RequestConfiguration.new()
	cfg.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_PG
	MobileAds.set_request_configuration(cfg)
	_load_ad()


func _load_ad() -> void:
	if not sdk_on or loading or showing or ad != null:
		return
	loading = true
	load_t = 0.0
	retry_t = -1.0
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = _loaded
	cb.on_ad_failed_to_load = _load_failed
	loader = RewardedAdLoader.new()
	loader.load(_unit(), AdRequest.new(), cb)


func _loaded(a: RewardedAd) -> void:
	loading = false
	retry_n = 0
	ad = a
	ad_t = 0.0
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = _dismissed
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = _show_failed


## İnternet yoksa ya da reklam bulunamazsa giderek seyrelen aralıklarla yeniden dener
func _load_failed(_e: LoadAdError) -> void:
	loading = false
	retry_n += 1
	retry_t = minf(30.0 * pow(2.0, float(retry_n - 1)), 600.0)


func _process(dt: float) -> void:
	if close_t >= 0.0:
		close_t -= dt
		if close_t < 0.0:
			_finish()
		return
	if showing:
		return
	if ad != null:
		ad_t += dt
		if ad_t > EXPIRE:
			ad.destroy()
			ad = null
			_load_ad()
	elif loading:
		load_t += dt
		if load_t > 90.0:
			loading = false
			retry_t = 30.0
	elif retry_t >= 0.0:
		retry_t -= dt
		if retry_t < 0.0:
			_load_ad()


# ------------------------------------------------------------ gösterme
func available() -> bool:
	return ad != null and not showing


## Reklamı gösterir; kapanınca cb(true) ödül kazanıldı, cb(false) kazanılmadı
func show_rewarded(cb: Callable) -> void:
	if not available():
		cb.call(false)
		return
	showing = true
	earned = false
	on_done = cb
	var l := OnUserEarnedRewardListener.new()
	l.on_user_earned_reward = _rewarded
	ad.show(l)


func _rewarded(_r: RewardedItem) -> void:
	earned = true


## Ödül haberi kapanıştan az sonra gelebilir; bu yüzden kısa bir süre beklenir
func _dismissed() -> void:
	close_t = 0.4


func _show_failed(_e: AdError) -> void:
	close_t = 0.05


func _finish() -> void:
	close_t = -1.0
	showing = false
	if ad != null:
		ad.destroy()
	ad = null
	loader = null
	var c := on_done
	on_done = Callable()
	_load_ad()
	if c.is_valid():
		c.call(earned)
