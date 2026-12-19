extends Node
## 音频管理：BGM 单轨 + SFX 池（资源不存在时静默跳过）

const BGM_DIR := "res://assets/audio/bgm/"
const SFX_DIR := "res://assets/audio/sfx/"

var _bgm: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _bgm_name := ""
var _cache: Dictionary = {}


func _ready() -> void:
	_bgm = AudioStreamPlayer.new()
	_bgm.name = "BgmPlayer"
	_bgm.volume_db = -10.0
	add_child(_bgm)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer%d" % i
		p.volume_db = -6.0
		add_child(p)
		_sfx_pool.append(p)


func _load_stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	_cache[path] = s
	return s


func play_bgm(file_name: String, loop: bool = true, volume_db: float = -10.0) -> void:
	if DisplayServer.get_name() == "headless":
		return  # 无头模式不实际播放（避免退出时音频资源泄漏误报）
	if _bgm_name == file_name and _bgm.playing:
		return
	var s := _load_stream(BGM_DIR + file_name)
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		s.loop = loop
	elif s is AudioStreamMP3:
		s.loop = loop
	_bgm.stream = s
	_bgm.volume_db = volume_db
	_bgm_name = file_name
	_bgm.play()


func stop_bgm() -> void:
	_bgm.stop()
	_bgm_name = ""


func play_sfx(file_name: String, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var s := _load_stream(SFX_DIR + file_name)
	if s == null:
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = s
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


func _exit_tree() -> void:
	if _bgm != null:
		_bgm.stop()
		_bgm.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
	_cache.clear()
