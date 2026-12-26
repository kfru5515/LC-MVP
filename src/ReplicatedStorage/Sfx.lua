-- ModuleScript | 위치: ReplicatedStorage > Sfx
-- 효과음·배경음악 (클라이언트 전용). 새 오디오 API(AudioPlayer → Wire → AudioDeviceOutput / AudioEmitter)를 쓴다.
--   Sfx.play2D("coin")              : 내 화면에서만 (UI, 레벨업 등)
--   Sfx.play3D("slash", position)   : 그 자리에서 나는 소리 (멀수록 작게)
--   Sfx.setBgm("town" | "field" | nil) : 배경음악 바꾸기 (천천히 교차)
-- 소리 바꾸기: 아래 SOUNDS / BGM 표의 id만 고치면 된다.
-- (모두 Creator Store 무료 오디오: APM Music / Pro Sound Effects / Daily Sounds)

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Sfx = {}

-- 이름 = { id, 볼륨, 재생속도, 재생구간(초, 생략 시 끝까지) }
local SOUNDS = {
	slash = { 9126283592, 0.7, 1.0 }, -- 검: 휘두르기
	thrust = { 9120718279, 0.55, 1.35, 0.9 }, -- 창: 찌르기
	bow = { 9126284289, 0.6, 1.6 }, -- 활: 시위 놓기
	fan = { 9126283272, 0.6, 0.75 }, -- 부채: 바람
	-- 악기: 현 튕기기. 예전 긴 화음(9039611645, 3.5초)은 연타·스킬이 겹치면 시끄러워서
	--   짧고 부드러운 하프 단음 셋으로 바꿨다 (AudioClient가 셋 중 하나를 골라 튼다)
	pluck_a = { 95248490728253, 0.45, 1.0, 1.1 },
	pluck_b = { 123291467199662, 0.45, 1.0, 1.1 },
	pluck_e = { 123289843214717, 0.45, 1.0, 1.1 },
	spin = { 9120718279, 0.6, 0.9, 1.0 }, -- 회전 공격
	hit = { 9120888980, 0.8, 1.0 }, -- 몬스터 맞음
	hurt = { 9119330371, 0.8, 1.0 }, -- 내가(플레이어가) 맞음
	cast = { 9114157694, 0.55, 1.1, 1.2 }, -- 스킬 시전
	song = { 123289843214717, 0.5, 0.9, 1.4 }, -- 악사 스킬: 하프 두 음 (AudioClient가 song2를 조금 뒤에 겹친다)
	song2 = { 95248490728253, 0.4, 1.12, 1.4 },
	levelup = { 9125585534, 0.8, 1.0, 3.5 }, -- 레벨업: 징
	death = { 9125585534, 0.7, 0.7, 4 }, -- 사망: 낮은 징
	coin = { 130378474223829, 0.6, 1.0 }, -- 금전 줍기
	pickup = { 106984966606682, 0.7, 1.0 }, -- 아이템 줍기
	click = { 106623224876186, 0.6, 1.0 }, -- 창 열기/닫기
	page = { 133458134586635, 0.5, 1.3, 0.7 }, -- 지도 펼치기
	error = { 91501650514390, 0.4, 1.0 }, -- 안 되는 동작
	neigh = { 86618141775037, 0.6, 1.0 }, -- 말 울음 (탈것 부를 때)
	hoof_a = { 91818002697421, 0.4, 1.0 }, -- 말발굽 (달릴 때 걸음마다, 두 소리를 번갈아)
	hoof_b = { 127936513647272, 0.4, 1.0 },
	-- 몬스터·보스 스킬 (MonsterAnim): Pro Sound Effects (Roblox 라이선스)
	-- 사람 무인의 기합 (인간형 보스·비무 상대가 초식을 쓸 때. 짐승 포효 대신): Pro Sound Effects "Video Game Effects — Fight Vocals"
	kiai1 = { 9120415730, 0.7, 1.0 },
	kiai2 = { 9120415788, 0.7, 1.0 },
	kiai3 = { 9120416464, 0.7, 1.0 },
	kiai4 = { 9120416959, 0.7, 1.0 },
	punch = { 9120419283, 0.75, 1.0, 1.0 }, -- 주먹·장법이 꽂히는 둔탁한 소리
	roar = { 9113980319, 0.75, 1.0, 2.6 }, -- 거대 짐승 포효 (스킬 시작·큰 몬스터가 처음 노릴 때)
	boom = { 9125484526, 0.9, 1.0, 2.4 }, -- 묵직한 충격음 (내려찍기·폭발이 닿는 순간)
	rumble = { 9113169432, 0.7, 1.0, 3.2 }, -- 멀리서 울리는 굉음 (혈우·해체대법 같은 큰 술법)
	whoosh = { 9120716440, 0.75, 1.0, 1.4 }, -- 묵직한 바람 가르는 소리 (회전베기·검강)
}
Sfx.SOUNDS = SOUNDS

-- 전체 음량 배율 (소리가 크면 이 두 값만 줄이면 된다)
local MASTER_SFX = 0.5
local MASTER_BGM = 0.4
Sfx.MASTER_SFX, Sfx.MASTER_BGM = MASTER_SFX, MASTER_BGM

-- 배경음악 (반복 재생). 두 번째 값 = 곡별 음량 (MASTER_BGM이 더 곱해진다)
local BGM = {
	town = { 1837116223, 0.35 }, -- 낙양성 안: APM "Guzheng" (고쟁 독주, 잔잔한 분위기)
	field = { 121313056401224, 0.32 }, -- 성 밖 필드: "Mist Over The Forbidden Garden" (동양풍 잔잔한 곡)
}
Sfx.BGM = BGM

-- 환경음 (반복 재생, 배경음악 아래에 깔린다). AudioClient가 날씨·시각에 맞춰 세기(0~1)를 정한다.
-- 두 번째 값 = 최대 음량 (MASTER_BGM이 더 곱해진다). Pro Sound Effects 무료 효과음.
local AMBIENT = {
	rain = { 9112856881, 0.9 }, -- 빗소리
	night = { 9117114470, 0.45 }, -- 밤 풀벌레
	birds = { 9112749254, 0.3 }, -- 낮 새소리
}
Sfx.AMBIENT = AMBIENT

local MAX_3D_DIST = 120
local started = false
local output -- AudioDeviceOutput
local pool2D = {} -- [이름] = { players, next }
local voices3D = {} -- { att, emitter, player, busyUntil }
local nextVoice = 1
local bgmPlayers = {}
local ambPlayers = {}
local currentBgm = nil
local muted = false -- 모든 소리
local bgmMuted = false -- 배경 음악만 (설정 창)

local function asset(id)
	return "rbxassetid://" .. tostring(id)
end

local function wire(src, dst, parent)
	local w = Instance.new("Wire")
	w.SourceInstance = src
	w.TargetInstance = dst
	w.Parent = parent
	return w
end

local function newPlayer(parent, def)
	local p = Instance.new("AudioPlayer")
	p.Asset = asset(def[1])
	p.Volume = (def[2] or 0.7) * MASTER_SFX
	p.PlaybackSpeed = def[3] or 1
	if def[4] then
		p.PlaybackRegion = NumberRange.new(0, def[4])
	end
	p.Parent = parent
	return p
end

function Sfx.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true

	local folder = Instance.new("Folder")
	folder.Name = "LocalAudio"
	folder.Parent = SoundService

	output = Instance.new("AudioDeviceOutput")
	output.Name = "SfxOutput"
	output.Parent = folder

	-- 2D: 소리마다 플레이어 2개 (같은 소리가 격쳐도 끊기지 않게)
	for name, def in pairs(SOUNDS) do
		local list = {}
		for i = 1, 2 do
			local p = newPlayer(folder, def)
			p.Name = name .. i
			wire(p, output, p)
			list[i] = p
		end
		pool2D[name] = { players = list, next = 1 }
	end

	-- 3D: 자리를 옮겨 가며 쓰는 스피커 8개
	for i = 1, 8 do
		local att = Instance.new("Attachment")
		att.Name = "SfxVoice" .. i
		att.Parent = workspace.Terrain
		local em = Instance.new("AudioEmitter")
		em.Parent = att
		pcall(function()
			em:SetDistanceAttenuation({ [0] = 1, [25] = 0.7, [70] = 0.25, [MAX_3D_DIST] = 0 })
		end)
		local p = Instance.new("AudioPlayer")
		p.Parent = att
		wire(p, em, p)
		voices3D[i] = { att = att, player = p, busyUntil = 0 }
	end

	-- 배경음악
	for name, def in pairs(BGM) do
		local p = Instance.new("AudioPlayer")
		p.Name = "Bgm_" .. name
		p.Asset = asset(def[1])
		p.Looping = true
		p.Volume = 0
		p:SetAttribute("TargetVolume", def[2] * MASTER_BGM)
		p.Parent = folder
		wire(p, output, p)
		bgmPlayers[name] = p
	end

	-- 환경음: 처음엔 소리 없이 재생해 두고 세기만 바꾼다
	for name, def in pairs(AMBIENT) do
		local p = Instance.new("AudioPlayer")
		p.Name = "Amb_" .. name
		p.Asset = asset(def[1])
		p.Looping = true
		p.Volume = 0
		p.Parent = folder
		wire(p, output, p)
		ambPlayers[name] = { player = p, max = def[2] * MASTER_BGM, level = 0 }
	end

	-- 3D 소리를 듣는 귀: SoundService.DefaultListenerLocation = Camera 로 두어 엔진이 카메라에 만든다.
	-- (혹시 없으면 직접 만든다)
	task.delay(3, function()
		local cam = workspace.CurrentCamera
		if cam and not cam:FindFirstChildWhichIsA("AudioListener", true) then
			local l = Instance.new("AudioListener")
			l.Parent = cam
			wire(l, output, l)
		end
	end)
end

function Sfx.play2D(name, speedMul)
	if muted or not started then
		return
	end
	local slot = pool2D[name]
	if not slot then
		return
	end
	local p = slot.players[slot.next]
	slot.next = slot.next % #slot.players + 1
	local def = SOUNDS[name]
	p.PlaybackSpeed = (def[3] or 1) * (speedMul or 1)
	p.TimePosition = 0
	p:Play()
end

function Sfx.play3D(name, position, speedMul, volumeMul)
	if muted or not started or typeof(position) ~= "Vector3" then
		return
	end
	local def = SOUNDS[name]
	if not def then
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - position).Magnitude > MAX_3D_DIST then
		return
	end
	-- 비어 있는 스피커, 없으면 가장 오래된 것을 다시 쓴다
	local now = os.clock()
	local v
	for i = 1, #voices3D do
		local c = voices3D[(nextVoice + i - 2) % #voices3D + 1]
		if c.busyUntil <= now then
			v = c
			break
		end
	end
	if not v then
		v = voices3D[nextVoice]
	end
	nextVoice = nextVoice % #voices3D + 1
	local p = v.player
	p:Stop()
	local a = asset(def[1])
	if p.Asset ~= a then
		p.Asset = a
	end
	p.Volume = (def[2] or 0.7) * (volumeMul or 1) * MASTER_SFX
	p.PlaybackSpeed = (def[3] or 1) * (speedMul or 1)
	p.PlaybackRegion = def[4] and NumberRange.new(0, def[4]) or NumberRange.new(0, 60000)
	v.att.WorldPosition = position
	p.TimePosition = 0
	p:Play()
	v.busyUntil = now + (def[4] or 1.5) / p.PlaybackSpeed
end

-- 배경음악 교차 (name = nil 이면 끄기)
local FADE = TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
function Sfx.setBgm(name)
	if name == currentBgm then
		return
	end
	currentBgm = name
	for n, p in pairs(bgmPlayers) do
		if n == name and not muted and not bgmMuted then
			if not p.IsPlaying then
				p.TimePosition = 0
				p:Play()
			end
			TweenService:Create(p, FADE, { Volume = p:GetAttribute("TargetVolume") or 0.3 }):Play()
		else
			local t = TweenService:Create(p, FADE, { Volume = 0 })
			t:Play()
			t.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and currentBgm ~= n then
					p:Stop()
				end
			end)
		end
	end
end

-- 환경음 세기 (0~1). 자주 불러도 된다: 목표 쪽으로 조금씩 다가간다 (dt = 지난 호출 뒤 시간)
function Sfx.setAmbience(name, level, dt)
	local a = ambPlayers[name]
	if not a then
		return
	end
	level = muted and 0 or math.clamp(level or 0, 0, 1)
	a.level += (level - a.level) * math.min(1, (dt or 0.5) * 0.8)
	if math.abs(a.level - level) < 0.01 then
		a.level = level
	end
	local p = a.player
	p.Volume = a.level * a.max
	if a.level > 0.005 then
		if not p.IsPlaying then
			p.TimePosition = math.random() * 20
			p:Play()
		end
	elseif p.IsPlaying then
		p:Stop()
	end
end

function Sfx.setMuted(on)
	if muted == on then
		return
	end
	local keep = currentBgm
	if on then
		Sfx.setBgm(nil)
		muted = true
		currentBgm = keep -- 다시 켜면 이 곡으로
	else
		muted = false
		currentBgm = nil
		Sfx.setBgm(keep)
	end
end

-- 배경 음악만 끄기/켜기 (효과음·환경음은 그대로). 설정 창(SettingsUI)이 쓴다
function Sfx.setBgmMuted(on)
	on = on == true
	if bgmMuted == on then
		return
	end
	local keep = currentBgm
	bgmMuted = on
	currentBgm = nil
	if on then
		Sfx.setBgm(keep) -- 같은 곡이라도 다시 불러 소리를 줄여 끈다
		currentBgm = keep
	else
		Sfx.setBgm(keep)
	end
end

function Sfx.isMuted()
	return muted
end

---------------------------------------------------------------------
-- 외침 (초식 이름을 소리 내어 외친다): AudioTextToSpeech(로블록스 음성 합성)
--   Sfx.speak(text, part, opts)  : part(머리)에서 나는 소리. opts = { voice = "2", pitch = 1, volume = 1 }
--   Sfx.preloadSpeech(text, voice): 미리 불러 둔다 (부르는 데 0.4초쯤 걸린다)
--   불러 둔 것은 다시 쓴다. 처음 외칠 때 0.5초 안에 못 부르면 이번엔 건너뛰고 다음부터 외친다
--   state: "new" → "queued"(줄 섬) → "loading" → "ok" | "fail"
---------------------------------------------------------------------
local speech = {} -- [voice .. "|" .. text] = { tts, state = "new" | "queued" | "loading" | "ok" | "fail" }
local speechFolder
local SPEECH_MAX_DIST = 95

local function speechEntry(text, voice)
	voice = voice or "2"
	local key = voice .. "|" .. text
	local e = speech[key]
	if e then
		return e
	end
	if not speechFolder then
		speechFolder = Instance.new("Folder")
		speechFolder.Name = "LocalSpeech"
		speechFolder.Parent = SoundService
	end
	local ok, tts = pcall(Instance.new, "AudioTextToSpeech")
	if not ok then
		e = { state = "fail" }
		speech[key] = e
		return e
	end
	tts.Text = text
	tts.VoiceId = voice
	tts.Parent = speechFolder
	e = { tts = tts, state = "new", key = key }
	speech[key] = e
	return e
end

-- 불러오기 줄: 한꺼번에 많이 부르면 로블록스가 막는다(429). 하나씩 0.35초 간격으로,
-- 막히면 30초 쉬었다가 다시. 지금 외칠 것(urgent)은 줄 맨 앞으로
local loadQueue, loaderRunning, pauseUntil = {}, false, 0
local function runLoader()
	if loaderRunning then
		return
	end
	loaderRunning = true
	task.spawn(function()
		while #loadQueue > 0 do
			if os.clock() < pauseUntil then
				task.wait(pauseUntil - os.clock())
			end
			local e = table.remove(loadQueue, 1)
			if e.state == "queued" then
				e.state = "loading"
				local okLoad, status = pcall(function()
					return e.tts:LoadAsync()
				end)
				if okLoad and status == Enum.AssetFetchStatus.Success and e.tts.TimeLength > 0 then
					e.state = "ok"
				else
					e.state = "fail"
					pauseUntil = os.clock() + 30
					task.delay(30, function() -- 잠깐 막혔을 수 있으니 나중에 다시
						if speech[e.key] == e then
							speech[e.key] = nil
							e.tts:Destroy()
						end
					end)
				end
				task.wait(0.35)
			end
		end
		loaderRunning = false
	end)
end
local function request(e, urgent)
	if e.state ~= "new" then
		if urgent and e.state == "queued" then
			-- 이미 줄에 있으면 맨 앞으로
			local i = table.find(loadQueue, e)
			if i then
				table.remove(loadQueue, i)
				table.insert(loadQueue, 1, e)
			end
		end
		return
	end
	e.state = "queued"
	if urgent then
		table.insert(loadQueue, 1, e)
	else
		table.insert(loadQueue, e)
	end
	runLoader()
end

function Sfx.preloadSpeech(text, voice)
	if started and type(text) == "string" and text ~= "" then
		request(speechEntry(text, voice), false)
	end
end

function Sfx.speak(text, part, opts)
	if muted or not started or type(text) ~= "string" or text == "" or typeof(part) ~= "Instance" or not part:IsA("BasePart") then
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - part.Position).Magnitude > SPEECH_MAX_DIST then
		return
	end
	opts = opts or {}
	local e = speechEntry(text, opts.voice)
	request(e, true)
	local asked = os.clock()
	task.spawn(function()
		while (e.state == "loading" or e.state == "queued") and os.clock() - asked < 0.5 do
			task.wait(0.03)
		end
		if e.state ~= "ok" or not part.Parent or muted then
			return
		end
		local tts = e.tts
		-- 머리에 붙은 스피커: 목소리 높낮이(PitchShifter) → Emitter. 몸이 움직여도 따라간다
		local att = Instance.new("Attachment")
		att.Name = "SpeechVoice"
		att.Parent = part
		local em = Instance.new("AudioEmitter")
		em.Parent = att
		pcall(function()
			em:SetDistanceAttenuation({ [0] = 1, [20] = 0.8, [55] = 0.35, [SPEECH_MAX_DIST] = 0 })
		end)
		local fader = Instance.new("AudioFader")
		fader.Volume = 1.6 * (opts.volume or 1) * MASTER_SFX
		fader.Parent = att
		local src = tts
		local pitch = opts.pitch or 1
		if math.abs(pitch - 1) > 0.01 then
			local sh = Instance.new("AudioPitchShifter")
			sh.Pitch = pitch
			sh.Parent = att
			wire(tts, sh, att)
			src = sh
		end
		wire(src, fader, att)
		wire(fader, em, att)
		tts.TimePosition = 0
		tts:Play()
		task.delay(tts.TimeLength + 0.4, function()
			att:Destroy()
		end)
	end)
end

return Sfx
