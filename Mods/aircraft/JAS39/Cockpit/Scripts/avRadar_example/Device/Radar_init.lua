dofile(LockOn_Options.script_path .. "command_defs.lua")
dofile(LockOn_Options.script_path .. "utils.lua")
local lock = 0

-- ============================================================
-- RADAR SCAN SETTINGS (plain variables, change the numbers to taste)
-- ============================================================

-- BVR (ACMmode 0). S8 steps through these scan widths (total degrees, left to right)
local bvrWidthSteps = {60, 30, 120}
local bvrStartWidth = 120               -- what the radar starts on, one of the widths above
local scanFollowMargin = 2              -- degrees. When the cursor gets this close to the edge of a narrow scan zone, the zone follows it
local elevationStep = 0.5                -- degrees per press of S3
local scanAzSign = -1                    -- if the scan zone moves the wrong way when you move the cursor, set this to -1
local sttScanWidth = 5                 -- degrees. Scan width shown (RadarWidthRatio) while the radar is in STT. RadarScanAngle follows the STT target
local sttScanHalfHeight = 2.5            -- degrees. In STT the scan zone is this much up and down (+-) around the STT target's elevation
local sttElevationIsRelative = false      -- true: RADAR_STT_ELEVATION is measured from where the antenna points. false: it is already measured from the horizon

-- ACM modes. The scan box sizes and offsets for each mode are in the acmBoxes table further down (searching for acmBoxes finds it).
local acmRangeNM = 10                   -- max range in every ACM mode
local acmAutoLock = true                -- lock the first target seen in an ACM mode

-- Lock safety. If the radar is still "attempting lock" after this long it is sent back to search.
local lockTimeoutSeconds = 0.5
local unlockStepSeconds = 0.3           -- how long to wait for the radar to go back to search before trying the next way of making it
local unlockCommand = 100               -- sent to the radar to drop a lock
local unlockMayPowerCycle = true        -- last resort: switch the radar off and on again

local hideBeyondScopeRange = true       -- contacts past the max range of the scope disappear
--[[
-- Path to your DLL files folder
local dll_path = LockOn_Options.script_path:gsub("([^/]+/[^/]+/)$", "") .. "bin/" -- gsub removes "Cockpit\Script\" from the end


local function load_dll()
	package.cpath = package.cpath .. ";" .. dll_path .. "/?.dll"
	local success, result = pcall(require, "Avionics") -- DLL files name
	if not success then
		print_message_to_user("Avionics DLL failed to load from: " .. dll_path)
	end
	return result
end

local Avionics = load_dll()
print_message_to_user(tostring(Dump(Avionics)))
--]]


-- Variables from avDevice/other globals/init
local updateTimeStep = 1 / 60
make_default_activity(updateTimeStep)

local simpleRadar = GetSelf()



local baseData = get_base_data()


-- Param handles
local radar = {
	-- Standard from avSimpleRadar (CAPITALIZED):
	RADAR_TDC_RANGE             = get_param_handle("RADAR_TDC_RANGE"),          -- =WRITE= TDC range in meters
	RADAR_TDC_AZIMUTH           = get_param_handle("RADAR_TDC_AZIMUTH"),        -- =WRITE= TDC azimuth in radians
	RADAR_TDC_RANGE_CARRET_SIZE = get_param_handle("RADAR_TDC_RANGE_CARRET_SIZE"), -- =WRITE= Range sensitivity of TDC in meters. Larger value: Less range precision needed to lock, default: 6000

	-- STT params moved to the STTContact table below.
	-- RADAR_STT_AZIMUTH   = get_param_handle("RADAR_STT_AZIMUTH"), -- =READ= Azimuth to STT target in radians, normalized with roll
	-- RADAR_STT_ELEVATION = get_param_handle("RADAR_STT_ELEVATION"), -- =READ= Elevation to STT target in radians, normalized with roll
	-- RADAR_STT_RANGE     = get_param_handle("RADAR_STT_RANGE"),  -- =READ= Range to STT target in meters
	-- RADAR_STT_FRIENDLY  = get_param_handle("RADAR_STT_FRIENDLY"), -- =READ= IFF status of target. -1: IFF is off, 0: Hostile or unknown, 1: Friendly

	RADAR_MODE = get_param_handle("RADAR_MODE"),                        -- =READ= 1: Searching, 2: Attempting lock, 3: STT lock
	IFF_INTERROGATOR_STATUS = get_param_handle("IFF_INTERROGATOR_STATUS"), -- =WRITE= 0: IFF off, 1: IFF on

	SCAN_ZONE_ORIGIN_AZIMUTH = get_param_handle("SCAN_ZONE_ORIGIN_AZIMUTH"),  -- =WRITE= Azimuth angle of the radar antenna in radians
	SCAN_ZONE_ORIGIN_ELEVATION = get_param_handle("SCAN_ZONE_ORIGIN_ELEVATION"), -- =WRITE= Elevation angle of the radar antenna in radians

	SCAN_ZONE_VOLUME_AZIMUTH = get_param_handle("SCAN_ZONE_VOLUME_AZIMUTH"),  -- =WRITE= Total scan zone width in radians?
	SCAN_ZONE_VOLUME_ELEVATION = get_param_handle("SCAN_ZONE_VOLUME_ELEVATION"), -- =WRITE= Total scan zone height in radians? (higher value than perfomance.scan_beam will req. the rdr to make multiple sweeps to scan the desired scan area)

	RADAR_PITCH_BANK_STABILIZATION = get_param_handle("RADAR_PITCH_BANK_STABILIZATION"), -- =WRITE= 0: Combined stab. off, 1: Combined stab. on (see below)
	RADAR_PITCH_STABILIZATION      = get_param_handle("RADAR_PITCH_STABILIZATION"),   -- =WRITE= 0: Pitch stab. off, 1: Pitch stab. on - keeps rdr pointed at horizon as A/C pitches (within perfomance.pitch_compensation_limits)
	RADAR_BANK_STABILIZATION       = get_param_handle("RADAR_BANK_STABILIZATION"),    -- =WRITE= 0: Roll stab. off, 1: Roll stab. on - keeps rdr pointed at horizon as A/C rolls (within perfomance.roll_compensation_limits)

	ACQUSITION_ZONE_VOLUME_AZIMUTH = get_param_handle("ACQUSITION_ZONE_VOLUME_AZIMUTH"), -- =WRITE= Azimuthal tolerance of TDC in radians for acquisition (unverified), default: 0.087266 (5 degrees)

	SCAN_VOLUME_CUT_OFF_DISTANCE_MAX = get_param_handle("SCAN_VOLUME_CUT_OFF_DISTANCE_MAX"), -- =WRITE= Max distance for contact in meters (unverified), default: FLT_MAX
	SCAN_VOLUME_CUT_OFF_DISTANCE_MIN = get_param_handle("SCAN_VOLUME_CUT_OFF_DISTANCE_MIN"), -- =WRITE= Min distance for contact in meters (unverified), default: -FLT_MAX

	RADAR_BIT = get_param_handle("RADAR_BIT"), -- Unkown

	CLOSEST_RANGE_RESPONSE = get_param_handle("CLOSEST_RANGE_RESPONSE") -- Unkown, glithces between really large numbers

	-- Custom (camelCase):
}

-- PPI scope (radarScopeMode 1). Everything for it is kept on this table, not in new locals, because the script is close to Lua's limit.
-- Positions are fractions of the full range: x = sin(az) * range / fullRange, y = cos(az) * range / fullRange.
--   xLimit must match ppiR and ppiHalfW in RD_Main_Pages.lua: (ppiHalfW - .03) / ppiR. The cursor and the STT target are stopped at it
--   so they can't leave the display (the other tracks just disappear when they are off it).
radar.ppi = {
	xLimit = (0.80 - 0.03) / 1.50,
	-- The scopes (PPI and B-scope) are a bit longer than the max range line: the top edge is this many times the max range.
	-- Contacts and the cursor can go all the way up to it (the RDR_Main_Pages.lua PPI uses 1.07, the B-scope 1.6 / 1.5).
	topF = 1.065,
	curX = get_param_handle("PPI_Cursor_X"),
	curY = get_param_handle("PPI_Cursor_Y"),
	sttX = get_param_handle("RADAR_STT_PPIX"),
	sttY = get_param_handle("RADAR_STT_PPIY"),
	sttVel = get_param_handle("RADAR_STT_PPIVelvec")
}

local contacts = {}
for n = 1, 99 do
	local i
	local contactSTR

	if n < 10 then
		i = "_0" .. n .. "_"
	else
		i = "_" .. n .. "_"
	end

	contactSTR = "RADAR_CONTACT" .. i

	contacts[n] = {
		-- Standard from avSimpleRadar (CAPITALIZED):
		AZIMUTH = get_param_handle(contactSTR .. "AZIMUTH"), -- Azimuth of the contact in radians
		ELEVATION = get_param_handle(contactSTR .. "ELEVATION"), -- Elevation of the contact in radians
		FRIENDLY = get_param_handle(contactSTR .. "FRIENDLY"), -- Coalition of contact (-1 = unk (IFF off), 0 = Enemy, 1 = Friend)
		NCTR = get_param_handle(contactSTR .. "NCTR"),     -- Full DCS name of contact (ex: E-3A, MOSCOW)
		NOISE = get_param_handle(contactSTR .. "NOISE"),   -- Value that changes with ground clutter, ECM etc
		RANGE = get_param_handle(contactSTR .. "RANGE"),   -- Range to contact in meters
		RCS = get_param_handle(contactSTR .. "RCS"),       -- Radar Cross Section of contact in m^2
		RCS_COEFF = get_param_handle(contactSTR .. "RCS_COEFF"), -- Changes final_RCS as a multiplier of RCS that changes with ECM etc
		RND = get_param_handle(contactSTR .. "RND"),       -- Unknown
		TIME = get_param_handle(contactSTR .. "TIME"),     -- Time since detection
		VX = get_param_handle(contactSTR .. "VX"),         -- Velocity X in m/s
		VY = get_param_handle(contactSTR .. "VY"),         -- Velocity Y (VS) in m/s
		VZ = get_param_handle(contactSTR .. "VZ"),         -- Velocity Z in m/s

		-- Custom:
		vel = get_param_handle(contactSTR .. "vel"), -- Velocity in kts
		horVel = get_param_handle(contactSTR .. "horVel"), -- Hozisontal velocity in kts
		relHdg = get_param_handle(contactSTR .. "relHdg"), -- Heading of contact
		RDX = get_param_handle(contactSTR .. "RDX"),       -- X coordinate of contact on RD
		RDY = get_param_handle(contactSTR .. "RDY"),       -- Y coordinate of contact on RD
		RDVelvecX = get_param_handle(contactSTR .. "RDVelvecX"), -- Length of contact velocity vector on x-axis on RD
		RDVelvecY = get_param_handle(contactSTR .. "RDVelvecY"), -- Length of contact velocity vector on y-axis on RD
		RDVelvec = get_param_handle(contactSTR .. "RDVelvec"), -- Length of contact velocity vector on RD
		BSX = get_param_handle(contactSTR .. "BSX"),
		BSY = get_param_handle(contactSTR .. "BSY"),
		BSVelvec = get_param_handle(contactSTR .. "BSVelvec"),
		BSHdg = get_param_handle(contactSTR .. "BSHdg"),
		alt = get_param_handle(contactSTR .. "alt"),
		altK = get_param_handle(contactSTR .. "altK"), -- Length of contact velocity vector on RD
		altScpRange = get_param_handle(contactSTR .. "altScpRange"),
		pitch = get_param_handle(contactSTR .. "pitch"),
		altScpVelvec = get_param_handle(contactSTR .. "altScpVelvec"),
		selfAltFt = 0,
		selfPitch = 0,
		antennaEl = get_param_handle(contactSTR .. "antennaEl"),
		prevTime = 11,
		HUDEl = get_param_handle(contactSTR .. "HUDEl"),
		isFresh = get_param_handle(contactSTR .. "isFresh"),
		prevAz = 0,
		prevAzVel = 0,
		fPrevAz = 0,     -- used by the filter to spot a new radar return
		fPrevEl = 0,
		fPrevRange = 0,
		ownerTrack = 0,  -- filtered track this slot last fed
		ownerGen = 0
	}
end

local STTContactSTR = "RADAR_STT_"
local STTContact = {
	-- Standard from avSimpleRadar (CAPITALIZED):
	AZIMUTH = get_param_handle(STTContactSTR .. "AZIMUTH"),  -- Azimuth of the contact in radians
	ELEVATION = get_param_handle(STTContactSTR .. "ELEVATION"), -- Elevation of the contact in radians
	FRIENDLY = get_param_handle(STTContactSTR .. "FRIENDLY"), -- Coalition of contact (-1 = unk (IFF off), 0 = Enemy, 1 = Friend)
	RANGE = get_param_handle(STTContactSTR .. "RANGE"),      -- Range to contact in meters

	-- Custom:
	vel = get_param_handle(STTContactSTR .. "vel"), -- Velocity in kts
	-- horVel = get_param_handle(STTContactSTR .. "horVel"), -- Hozisontal velocity in kts
	azimuthdegrees = get_param_handle(STTContactSTR .. "azimuthdegrees"), -- Azimuth of contact in degrees
	relHdg = get_param_handle(STTContactSTR .. "relHdg"),    -- Heading of contact
	RANGEnmi = get_param_handle(STTContactSTR .. "RANGEnmi"),      -- Range to contact in nautical miles
	RDX = get_param_handle(STTContactSTR .. "RDX"),          -- X coordinate of contact on RD
	RDY = get_param_handle(STTContactSTR .. "RDY"),          -- Y coordinate of contact on RD
	RDVelvecX = get_param_handle(STTContactSTR .. "RDVelvecX"), -- Length of contact velocity vector on x-axis on RD
	RDVelvecY = get_param_handle(STTContactSTR .. "RDVelvecY"), -- Length of contact velocity vector on y-axis on RD
	RDVelvec = get_param_handle(STTContactSTR .. "RDVelvec"), -- Length of contact velocity vector on RD
	BSX = get_param_handle(STTContactSTR .. "BSX"),
	BSY = get_param_handle(STTContactSTR .. "BSY"),
	BSVelvec = get_param_handle(STTContactSTR .. "BSVelvec"),
	BSHdg = get_param_handle(STTContactSTR .. "BSHdg"),
	alt = get_param_handle(STTContactSTR .. "alt"), -- contact altitude in meters
	altnmi = get_param_handle(STTContactSTR .. "altnmi"), -- contact altitude in nautical miles
	altK = get_param_handle(STTContactSTR .. "altK"), -- Length of contact velocity vector on RD
	altScpRange = get_param_handle(STTContactSTR .. "altScpRange"),
	pitch = get_param_handle(STTContactSTR .. "pitch"),
	altScpVelvec = get_param_handle(STTContactSTR .. "altScpVelvec"),
	selfAltFt = 0,
	selfPitch = 0,
	antennaEl = get_param_handle(STTContactSTR .. "antennaEl"),
	prevTime = 11,
	HUDEl = get_param_handle(STTContactSTR .. "HUDEl"),
	isFresh = get_param_handle(STTContactSTR .. "isFresh"),
	prevAz = 0,
	prevAzVel = 0,
	altitude = get_param_handle(STTContactSTR .. "altitude") -- alitude in nautical miles
}
-- altitude scope outputs of the STT target (copied to priority 1 while in STT, same as the other params)
STTContact.altScpX = get_param_handle(STTContactSTR .. "altScpX")
STTContact.altScpY = get_param_handle(STTContactSTR .. "altScpY")
STTContact.altScpVelX = get_param_handle(STTContactSTR .. "altScpVelX")
STTContact.altScpVelY = get_param_handle(STTContactSTR .. "altScpVelY")

-- STT az/el with the roll taken out. RADAR_STT_AZIMUTH / ELEVATION are measured from the aircraft's nose, so when you bank
-- they swing around with you. The track code (and the HUD) work in a roll-free frame, so STT has to be put in it too.
-- stabAz() = the azimuth with roll removed, horizonEl() = the elevation with roll removed (still from the nose, add pitch for the horizon).
-- rollMode: 1 = rotate by BASE_SENSOR_ROLL (checked in game: this sign keeps the elevation at -pitch for a co-altitude target). -1 = the other way round.
--           0 = don't rotate at all
STTContact.rollMode = 1
STTContact.hudElMode = 2     -- how HUDEl is worked out in STT, 1 to 4 (the list is in update(), search for hudElMode)
STTContact.hudDebug = false  -- true: prints the STT angles twice a second

STTContact.stabAz = function()
	local az, el = STTContact.AZIMUTH:get(), STTContact.ELEVATION:get()

	if STTContact.rollMode == 0 then
		return az
	end

	local roll = get_param_handle("BASE_SENSOR_ROLL"):get()

	return az * math.cos(roll) + STTContact.rollMode * el * math.sin(roll)
end

STTContact.horizonEl = function()
	local az, el = STTContact.AZIMUTH:get(), STTContact.ELEVATION:get()

	if STTContact.rollMode == 0 then
		return el
	end

	local roll = get_param_handle("BASE_SENSOR_ROLL"):get()

	return el * math.cos(roll) - STTContact.rollMode * az * math.sin(roll)
end

-- A direction measured from the aircraft (az right of the nose, el above the nose) -> the same direction measured from the
-- LEVEL frame: az = left/right of the nose along the horizon, el = angle above the horizon.
-- Takes the roll and the pitch the aircraft had when the direction was measured. Roll uses the same sign as STTContact.rollMode.
STTContact.bodyToLevel = function(az, el, roll, pitch)
	local ce = math.cos(el)
	local fwd, right, up = ce * math.cos(az), ce * math.sin(az), math.sin(el)
	local s = STTContact.rollMode

	if s ~= 0 then
		local cr, sr = math.cos(roll), math.sin(roll)

		right, up = right * cr + s * up * sr, up * cr - s * right * sr
	end

	local cp, sp = math.cos(pitch), math.sin(pitch)

	fwd, up = fwd * cp - up * sp, fwd * sp + up * cp

	return math.atan2(right, fwd), math.asin(math.max(-1, math.min(1, up)))
end

-- Search returns (RADAR_CONTACT_xx): the radar's elevation is already measured from the horizon, but its azimuth is measured in the
-- aircraft's own frame, so it shrinks as you bank. Worked out from the debug prints: tan(raw az) = tan(true az) * cos(roll) when the
-- target is level with you. These two convert between the raw azimuth and the level one (true azimuth along the horizon).
-- el must be the elevation above the horizon. Roll uses the same sign as STTContact.rollMode (only matters for targets above/below you).
STTContact.searchRollFix = false -- the cos(roll) fit above came from data that had the self-coordinate bug in it, so it is off. Set true to try it again

STTContact.searchToLevelAz = function(azB, el, roll)
	local s = STTContact.rollMode

	if s == 0 or not STTContact.searchRollFix then
		return azB
	end

	local t = math.tan(azB)
	local cr, sr = math.cos(roll), math.sin(roll)
	local x = -s * math.tan(el) * sr / math.sqrt(cr * cr + t * t)

	return math.atan2(t, cr) + math.asin(math.max(-1, math.min(1, x)))
end

STTContact.levelToSearchAz = function(az, el, roll)
	local s = STTContact.rollMode

	if s == 0 or not STTContact.searchRollFix then
		return az
	end

	local ce = math.cos(el)

	return math.atan2(ce * math.sin(az) * math.cos(roll) + s * math.sin(el) * math.sin(roll), ce * math.cos(az))
end

-- ============================================================
-- FILTERED CONTACTS
-- A persistent track list built from the raw radar returns.
-- Tracks are stored in WORLD coordinates (X = north, Z = east, metres),
-- so they don't care how far you move or turn between radar returns.
--
-- Every filtered contact exposes the same params as a raw contact
-- (FILTERED_CONTACT__01_AZIMUTH, ..._RANGE, ..._BSX, ..._NCTR, etc.)
-- so the draw file can point at them instead of RADAR_CONTACT_xx_*.
-- Extra params only filtered contacts have:
--   FRESH  - 1 while the track exists, 0 for an empty slot
--   WORLDX - track position in metres (north)
--   WORLDZ - track position in metres (east)
-- ============================================================

local MAX_FILTERED = 99

local filteredParamNames = {
	-- same as RADAR_CONTACT_xx_*
	"AZIMUTH", "ELEVATION", "FRIENDLY", "NCTR", "NOISE", "RANGE", "RCS", "RCS_COEFF", "RND", "TIME", "VX", "VY", "VZ",
	"vel", "horVel", "relHdg", "heading", "RDX", "RDY", "RDVelvecX", "RDVelvecY", "RDVelvec",
	"BSX", "BSY", "BSVelvec", "BSHdg", "alt", "altK", "altScpRange", "pitch", "altScpVelvec",
	"antennaEl", "HUDEl", "isFresh",
	-- altitude scope, already in the scope's own units (see radar.altScpOut)
	"altScpX", "altScpY", "altScpVelX", "altScpVelY",
	-- filtered only
	"FRESH", "WORLDX", "WORLDZ",
	-- PPI scope: position as a fraction of the full range, and the length of 30 s of travel as a fraction of the full range
	"PPIX", "PPIY", "PPIVelvec"
}

local filteredContacts = {}
for n = 1, MAX_FILTERED do
	local fi
	if n < 10 then
		fi = "_0" .. n .. "_"
	else
		fi = "_" .. n .. "_"
	end
	local filteredSTR = "FILTERED_CONTACT_" .. fi

	local ft = {
		-- internal state (not params)
		active = false,
		worldX = 0,        -- metres, north
		worldZ = 0,        -- metres, east
		vx = 0,            -- m/s, world frame
		vy = 0,
		vz = 0,
		el = 0,            -- elevation of the last return
		nctr = "",
		age = 0,           -- seconds since the last confirmed return
		index = n,
		gen = 0,           -- changes every time this slot starts a new track
		srcSlot = 0,       -- raw slot that last fed this track
		velInit = false,   -- true once a speed has been measured
		inScope = true,    -- false while the track is past the max range of the scope
		spawnClock = 0,    -- when the track was first seen
		worldY = 0,        -- metres, height (same reference as your own barometric altitude)
		offX = 0, offY = 0, offZ = 0, -- the jump from the last return, fading out (only used for the HUD angles)
		hasPos = false,    -- false until the track has had its first return
		hudAz = 0,         -- radians, HUD angles worked out from the track's world position every frame
		hudEl = 0,

		-- needed by processContact(), same as the raw contacts
		selfAltFt = 0,
		selfPitch = 0,
		prevTime = 11
	}

	for _, name in ipairs(filteredParamNames) do
		ft[name] = get_param_handle(filteredSTR .. name)
	end

	filteredContacts[n] = ft
end

-- Filter tuning (ive got it down pretty good but i think it can be improved)
local gateDistanceMeters = 7000   -- a return within this distance of a track (in the world) joins that track
local blendFactor = 1             -- 1 = new return replaces the position, lower = smoother but laggier
local trackTimeoutSeconds = 2     -- seconds without a confirmed return before a track is dropped. Raise it if tracks flicker between scan passes
local coastTracks = true          -- keep moving a track along its velocity between returns
local nctrEmptyIsWildcard = false -- false: different NCTR never combine. true: an empty NCTR can combine with any
local HDG_SIGN = -1               -- which way your heading counts. -1 = checked in game: heading 299 while flying north +131 / east +237 (bearing 61), so it counts the other way round. 1 = as it is. 0 = work it out from how you fly (needs the east coordinate fix, which is in)
local velocityMaxInterval = 8     -- a measurement spanning more than this many seconds are thrown away
local velocityMaxSpeed = 1200     -- m/s, a measurement faster than this is thrown away(this needs change)

-- How a track's (and the STT target's) speed and heading are measured. Both methods use where the target really was
-- (its world coordinates) at the time the radar actually saw it, not the radar's own VX/VZ.
--   method 1 = sliding window fit: a straight line is fitted through every return in the last `window` seconds, the slope is the speed.
--              It gives a speed after `minSpan` seconds and gets better as more returns arrive.
--   method 2 = alpha-beta filter: each return corrects the predicted position (alpha) and speed (beta). Cheap and smooth, needs tuning.
local velFilter = {
	method = 1,        -- 1 = sliding window fit, 2 = alpha-beta filter
	window = 8,        -- seconds of returns the fit uses for the radar tracks
	sttWindow = 2,     -- seconds of returns the fit uses for the STT target (it updates every frame, so a short window is enough)
	minSpan = 1.0,     -- seconds the returns must cover before a speed is given
	minGap = 0.25,     -- returns closer together than this (seconds) are skipped, they only add noise
	fitBlend = 1,      -- method 1: 1 = the fit replaces the speed, lower = smoother but slower
	alpha = 0.5,       -- method 2: how much of the position error is corrected each return (0 to 1)
	beta = 0.2,        -- method 2: how much of the position error is turned into a speed change (0 to 1)
	debug = false,     -- true: print the STT target's horizontal and vertical speed once a second
	seen = {},         -- returns already used, by their exact az/el/range (see updateFilteredContacts)
	seenSeconds = 15,  -- how long a used return is remembered. The radar keeps a contact for about 10 s and shuffles it between slots in that time
	plotDebug = false, -- true: print every new radar return (raw angles, roll/pitch, level angles, world position) and a track summary twice a second
	hudSmooth = 1.0    -- seconds. When a new radar return moves a track, its HUD angles slide to the new place over about this long (0 = jump)
}

-- st = a track (or STTContact), t = when the radar saw it (seconds), x/z = world position, y = height (optional)
velFilter.feed = function(st, window, t, x, y, z)
	local h = st.hist
	if not h then
		h = {}
		st.hist = h
	end

	local last = h[#h]

	if last then
		if t - last.t < velFilter.minGap then
			return -- too close to the last return (or not newer than it)
		end

		if t - last.t > velocityMaxInterval then
			-- too long since the last return: start the history again, but keep the speed we already have
			for i = #h, 1, -1 do
				h[i] = nil
			end
			st.abInit = false
			last = nil
		end
	end

	h[#h + 1] = {t = t, x = x, y = y, z = z}

	while #h > 1 and h[1].t < t - window do
		table.remove(h, 1)
	end

	local hasY = (y ~= nil)

	if velFilter.method == 2 then
		-- alpha-beta filter
		if last then
			local dt = t - last.t

			if not st.abInit then
				-- first pair of returns: a two point speed, unless a speed is already known
				if not st.velInit then
					local mvx, mvz = (x - last.x) / dt, (z - last.z) / dt

					if math.sqrt(mvx * mvx + mvz * mvz) <= velocityMaxSpeed then
						st.vx, st.vz, st.velInit = mvx, mvz, true

						if hasY then
							st.vy = (y - last.y) / dt
						end
					end
				end

				st.abX, st.abZ, st.abY, st.abInit = x, z, y, true
			else
				local px = st.abX + st.vx * dt
				local pz = st.abZ + st.vz * dt
				local rx, rz = x - px, z - pz
				local nvx = st.vx + velFilter.beta * rx / dt
				local nvz = st.vz + velFilter.beta * rz / dt

				if math.sqrt(nvx * nvx + nvz * nvz) <= velocityMaxSpeed then
					st.vx, st.vz = nvx, nvz
				end

				st.abX = px + velFilter.alpha * rx
				st.abZ = pz + velFilter.alpha * rz

				if hasY then
					local py = st.abY + st.vy * dt
					local ry = y - py

					st.vy = st.vy + velFilter.beta * ry / dt
					st.abY = py + velFilter.alpha * ry
				end
			end
		end
	else
		-- sliding window fit
		local n = #h

		if n >= 2 and h[n].t - h[1].t >= velFilter.minSpan then
			local tm, xm, zm, ym = 0, 0, 0, 0

			for i = 1, n do
				tm = tm + h[i].t
				xm = xm + h[i].x
				zm = zm + h[i].z

				if hasY then
					ym = ym + h[i].y
				end
			end

			tm, xm, zm, ym = tm / n, xm / n, zm / n, ym / n

			local stt, stx, stz, sty = 0, 0, 0, 0

			for i = 1, n do
				local d = h[i].t - tm

				stt = stt + d * d
				stx = stx + d * (h[i].x - xm)
				stz = stz + d * (h[i].z - zm)

				if hasY then
					sty = sty + d * (h[i].y - ym)
				end
			end

			if stt > 0 then
				local mvx, mvz = stx / stt, stz / stt

				if math.sqrt(mvx * mvx + mvz * mvz) <= velocityMaxSpeed then
					local b = st.velInit and velFilter.fitBlend or 1

					st.vx = st.vx + (mvx - st.vx) * b
					st.vz = st.vz + (mvz - st.vz) * b

					if hasY then
						st.vy = st.vy + (sty / stt - st.vy) * b
					end

					st.velInit = true
				end
			end
		end
	end
end
local filterClock = 0.5             -- seconds, only used to time the speed measurements
local filterDebug = false         -- true: print the track count once a second
local filterSelfX, filterSelfZ = 0, 0   -- your own position, kept so the priority targets can work out their bearing
local ingestMaxRange = math.huge        -- radar returns further than this (metres) are ignored. The ACM modes set it to 10 nm
local rearmPlots = false                -- set after everything is cleared: the first time the radar is searching again, whatever it shows counts as a new return




local CDScale = get_param_handle("CDScale")
local RDRFullRange = get_param_handle("RDRFullRange")
local RDRElLimUpperX = get_param_handle("RDRElLimUpperX")
local RDRElLimUpperY = get_param_handle("RDRElLimUpperY")
local RDRElLimLowerX = get_param_handle("RDRElLimLowerX")
local RDRElLimLowerY = get_param_handle("RDRElLimLowerY")

local radarScopeMode = get_param_handle("radarScopeMode")

local SnappedContactNum = get_param_handle("SnappedContactNum")

-- Constants
local NMI_TO_M = 1852
local M_TO_NMI = .000539956803
local M_TO_FT = 3.28083989501312335958
local MS_TO_KTS = 1.94384449
local NMI_TO_FEET = NMI_TO_M * M_TO_FT
local FT_TO_NMI = 1 / NMI_TO_FEET
local TWOPI = 2 * math.pi
local HALFPI = math.pi / 2


-- Variables
local scanAzimuthAngle = 60
local scanElevationAngle = 60
local detectionDist = 670820
local elSettings = {2.5, 5, 10}

local RDRAltScpW = 1.707094 / 2
local elLimMult = FT_TO_NMI * RDRAltScpW

-- ===== Altitude scope contact outputs =====
-- Worked out in the scope's own terms so the draw file needs one gain per axis:
--   altScpX     slant range as a fraction of the full range (1 = the full range tick)
--   altScpY     height above sea level, feet (0 - 60000, the height of the scope)
--   altScpVelX  30 s of change in range as a fraction of the full range. Negative = closing, so the line points back at you
--   altScpVelY  30 s of climb (+) or descent (-), feet
-- These are fields of radar and not locals on purpose.
radar.ownVel = {x = 0, y = 0, z = 0}

-- your own world velocity (m/s, x north, y up, z east) from how far you moved since the last frame, smoothed
radar.updateOwnVelocity = function(sx, sy, sz, dt)
	local o = radar.ownVel

	if o.px and dt > 0 then
		local vx, vy, vz = (sx - o.px) / dt, (sy - o.py) / dt, (sz - o.pz) / dt

		if vx * vx + vy * vy + vz * vz > 3000 * 3000 then
			o.x, o.y, o.z = 0, 0, 0 -- teleport / mission restart, not a real speed
		else
			o.x = o.x + (vx - o.x) * 0.3
			o.y = o.y + (vy - o.y) * 0.3
			o.z = o.z + (vz - o.z) * 0.3
		end
	end

	o.px, o.py, o.pz = sx, sy, sz
end

-- t holds the four param handles (a filtered track or STTContact). w* = target position and v* = target velocity in the
-- world frame (m, m/s, y = height in the same reference as s*), s* = your own position.
radar.altScpOut = function(t, wx, wy, wz, vx, vy, vz, sx, sy, sz)
	local R = RDRFullRange:get()
	local o = radar.ownVel
	local dx, dy, dz = wx - sx, wy - sy, wz - sz
	local slant = math.sqrt(dx * dx + dy * dy + dz * dz)

	-- how fast the range changes: relative velocity along the line of sight (negative = closing)
	local rate = 0

	if slant > 1 then
		rate = (dx * (vx - o.x) + dy * (vy - o.y) + dz * (vz - o.z)) / slant
	end

	t.altScpY:set(math.max(0, math.min(60000, wy * M_TO_FT)))
	t.altScpVelY:set(vy * 30 * M_TO_FT)

	if R > 0 then
		t.altScpX:set(math.min(slant * M_TO_NMI / R, 1.1))
		t.altScpVelX:set(rate * 30 * M_TO_NMI / R)
	else
		t.altScpX:set(0)
		t.altScpVelX:set(0)
	end
end

local RDMult = 1.725 -- 1.725

local selfAltFt, selfPitch
local distFromTop, elLimUpper, elLimLower


-- ==From avSimpleRadar==
device_timer_dt   = updateTimeStep
power_bus_handle  = "ONE"
render_debug_info = false -- Doesn't work in MT

local heading = get_param_handle("HEADING")
local heading180 = get_param_handle("HEADING180")

perfomance = {
	tracking_azimuth = {-math.rad(scanAzimuthAngle), math.rad(scanAzimuthAngle)}, -- once locked, max azimuth to track

	roll_compensation_limits  = {-math.rad(180), math.rad(180)}, -- limits for RADAR_BANK_STABILIZATION
	pitch_compensation_limits = {-math.rad(30), math.rad(30)}, -- limits for RADAR_PITCH_STABILIZATION (when pitch is outside these values the scan zone will stop staying level with horizon)
	scan_volume_azimuth       = math.rad(2 * scanAzimuthAngle), -- is left+right so 120 deg is +-60 deg left/right
	scan_volume_elevation     = math.rad(2 * scanElevationAngle), -- limits search angle of radar +-5 up/down
	scan_beam                 = math.rad(scanElevationAngle / 2), -- 3, height of scan beam, max should be scan_volume_elevation (if less then it will do passes at different elevations)
	max_available_distance    = detectionDist,                 -- max distance (in Meters) for object with large (>100m^2) radar cross section, for smaller RCS such as Su-27 the actual detection distance will be much less


	-- scan_speed = math.rad(2 * 60), -- unknown (doesn't affect debug scan beam) ==Not found in CockpitBase.dll==
	-- dead_zone = 200.0, -- unknown. doesn't seem to be distance between targets or distance from radar to target ==Not found in CockpitBase.dll==


	ground_clutter =
	{ -- spot RCS = A + B * random + C * random
		sea          = {0, 0, 0},
		land         = {0, 0, 0},
		artificial   = {0, 0, 0},
		max_distance = detectionDist
		-- rays_density = .01
	}



	-- tracking_elevation        = {-math.rad(scanElevationAngle), math.rad(scanElevationAngle)}, -- once locked, max elevation to track ==Not found in CockpitBase.dll==
}
-- ==From avSimpleRadar==

local contactDebugTimer = 0

local function updateBaseData()
	selfAltFt = baseData.getBarometricAltitude() * M_TO_FT
	selfPitch = baseData.getPitch()
end

function post_initialize()
	simpleRadar:set_power(true)

	simpleRadar:listen_command(100)
	simpleRadar:listen_command(139) -- scanzone left
	simpleRadar:listen_command(140) -- scanzone right
	simpleRadar:listen_command(141) -- scanzone up
	simpleRadar:listen_command(142) -- scanzone down
	simpleRadar:listen_command(394) -- change PRF (radar puls freqency)
	simpleRadar:listen_command(509) -- lock start
	simpleRadar:listen_command(510) -- lock finish
	simpleRadar:listen_command(285) -- Change radar mode RWS/TWS
	simpleRadar:listen_command(2025)
	simpleRadar:listen_command(2026)
	simpleRadar:listen_command(2031)
	simpleRadar:listen_command(2032)

	simpleRadar:listen_command(keys.S5StageOne) -- gives a target priority
	simpleRadar:listen_command(keys.S5StageTwo) -- takes a targets priority
	simpleRadar:listen_command(keys.S1PriorityStep) -- cycles through the priority targets
	simpleRadar:listen_command(keys.S11Lock) -- locks priority target, STT for now
	simpleRadar:listen_command(keys.S8RadarWidth) -- steps the scan width
	simpleRadar:listen_command(keys.S3RadarElevationUp) -- scan zone up
	simpleRadar:listen_command(keys.S3RadarElevationDown) -- scan zone down
	simpleRadar:listen_command(keys.S2DogfightUp)
	simpleRadar:listen_command(keys.S2DogfightDown)
	simpleRadar:listen_command(keys.S2DogfightLeft)
	simpleRadar:listen_command(keys.S2DogfightRight)
	
	-- print_message_to_user("Radar - INIT")


	radar.RADAR_PITCH_BANK_STABILIZATION:set(1)
	radar.RADAR_PITCH_STABILIZATION:set(1)
	radar.RADAR_BANK_STABILIZATION:set(1)
	radar.IFF_INTERROGATOR_STATUS:set(1)
	radar.SCAN_ZONE_VOLUME_ELEVATION:set(math.rad(elSettings[1]) * 2)
	-- radar.SCAN_ZONE_VOLUME_ELEVATION:set(math.rad(120))

	radar.RADAR_TDC_RANGE:set(0)
	radar.RADAR_TDC_AZIMUTH:set(0)
	radar.RADAR_TDC_RANGE_CARRET_SIZE:set(12000)
end


local Cursor_X = get_param_handle("Cursor_X")
local Cursor_Y = get_param_handle("Cursor_Y")
local scpsize = 1.6 / 2
local scopeHalfExtent = 0.8
local snappedContactIndex = nil
local snapGate = 0.05

-- ============================================================
-- CURSOR
-- The cursor is its own thing: it has its own azimuth/range and the hat moves THAT.
-- The hat no longer touches RADAR_TDC_AZIMUTH / RADAR_TDC_RANGE. The radar's TDC is only
-- sent to the cursor when you press lock (or every frame if tdcFollowsCursor is true).
-- ============================================================
-- The cursor lives ON THE SCREEN. cursorX / cursorY are in the same units as Cursor_X / Cursor_Y,
-- so where it sits and how fast it moves don't depend on the radar's range scale at all.
-- The range scale only matters when you press lock: that converts the screen position
-- into an azimuth and range using whatever scale is selected at that moment.
local cursorX = 0
local cursorY = 0
local cursorStepX = 0.0075 / (perfomance.scan_volume_azimuth / 2) * scopeHalfExtent -- per hat press (0.0075 rad, same as before)
local cursorStepY = 0.0054                   -- per hat press (this is what 300 m was on a 40 nm scale)
local cursorXLimit = 1.04 / (perfomance.scan_volume_azimuth / 2) * scopeHalfExtent   -- left/right edge (1.04 rad, same as before)
local cursorMinY = 0                         -- bottom of the scope
local cursorMaxY = scopeHalfExtent * 2 / 1.2 * radar.ppi.topF -- the top edge of the scope, a bit past the full-range line

local bscopeYDivisor = 1.2 -- shared by computeBscopePos and bscopeToPolar so they can't drift apart

-- Screen position -> azimuth (radians) and range (nautical miles) at the CURRENT range scale.
-- This is the exact inverse of computeBscopePos.
local function bscopeToPolar(x, y)
	local az = (x / scopeHalfExtent) * (perfomance.scan_volume_azimuth / 2)
	local rangeNM = y * bscopeYDivisor / (scopeHalfExtent * 2) * RDRFullRange:get()

	return az, rangeNM
end

-- PPI cursor movement. The cursor is still stored as B-scope units (cursorX = azimuth, cursorY = range) so the snapping, lock and
-- priority code don't change, but on the PPI the hat / slew must move it straight up / down / left / right on the screen, not along
-- the fan. So: turn it into PPI x / y (fractions of the full range), move it there, clamp it to the display and turn it back.
-- dx / dy are in the same units the B-scope movement uses (x right, y up), so the speed on the screen stays about the same.
radar.ppi.moveCursor = function(dx, dy)
	local half = perfomance.scan_volume_azimuth / 2
	local f = cursorY * bscopeYDivisor / (scopeHalfExtent * 2)    -- range as a fraction of the full range
	local az = (cursorX / scopeHalfExtent) * half
	local gain = bscopeYDivisor / (scopeHalfExtent * 2)           -- B-scope Y units -> fraction of the full range
	local x = f * math.sin(az) + dx * gain
	local y = math.max(0, f * math.cos(az) + dy * gain)

	-- stay between the two edges of the display and inside the azimuth limit of the cursor
	local azLimit = (cursorXLimit / scopeHalfExtent) * half
	local xMax = math.min(radar.ppi.xLimit, y * math.tan(azLimit))
	x = math.max(-xMax, math.min(xMax, x))

	-- and not past the full range line
	local fMax = cursorMaxY * gain
	local newF = math.sqrt(x * x + y * y)

	if newF > fMax then
		x = x * fMax / newF
		y = y * fMax / newF
		newF = fMax
	end

	cursorX = ((math.atan2 or math.atan)(x, y) / half) * scopeHalfExtent
	cursorY = newF / gain
end

-- Commands that mean "lock what the cursor is on". Press your lock button and read the
-- "RDR SC: C: ..." message, then keep only the number your button sends.
local lockCommands = {[509] = true, [100] = true}

-- true: RADAR_TDC_* copies the cursor every frame. Turn it on if the FIRST lock press
-- locks the old position (the radar read the TDC before this script wrote to it).
local tdcFollowsCursor = false

-- Counts down after S11 so the normal lock doesn't drag the TDC back to the cursor
local priorityLockTimer = 0

-- What the cursor is pointing at: a snapped contact's exact az/range, otherwise the free cursor
local function getCursorTarget()
	if snappedContactIndex then
		local sc = contacts[snappedContactIndex]

		if sc.TIME:get() > 0 and sc.isFresh:get() == 1 then
			return sc.AZIMUTH:get(), sc.RANGE:get()
		end
	end

	local az, rangeNM = bscopeToPolar(cursorX, cursorY)

	return az, rangeNM * NMI_TO_M
end

local function moveTDCToCursor()
	if priorityLockTimer > 0 then
		return -- a priority lock just pointed the TDC at its target, don't override it
	end

	local az, range = getCursorTarget()

	radar.RADAR_TDC_AZIMUTH:set(az)
	radar.RADAR_TDC_RANGE:set(range)
end


-- ============================================================
-- PRIORITY TARGETS (a simple pseudo TWS)
--
-- Up to MAX_PRIORITY filtered tracks can be given a priority number 1..N.
--   S5StageOne      gives the target under the cursor the next free number (1, 2, 3, 4)
--   S5StageTwo      takes the priority off the target under the cursor (the numbers close up)
--   S1PriorityStep  rotates the numbers: 1 -> N, 2 -> 1, 3 -> 2, ...
--   S11Lock         points the TDC at priority 1 and starts the lock (STT for now)
--
-- PRIORITY_CONTACT_01_* is ALWAYS the priority 1 target, _02_ the priority 2 target, and so on.
-- Each group has the same params as a filtered contact (AZIMUTH, RANGE, BSX, BSY, NCTR, WORLDX, ...) plus
--   priority - the group's number (1..N), 0 for an empty group
--   FRESH    - 1 while the group holds a target
--   HUDAz    - relative direction in radians (- left, + right)
-- NumberOfPriorityTargets says how many groups are in use.
-- ============================================================

local MAX_PRIORITY = 4              -- the most priority targets at once. Change this to change the limit (the draw file needs matching icons)
local prioritySelectGate = 0.08     -- how close (screen units) the cursor must be to a track to pick it
local priorityLockSendsCommand = true -- true: S11 also starts the radar's lock itself. false: S11 only points the TDC at the target
local priorityLockStart = 509       -- sent to the radar when S11 is pressed
local priorityLockFinish = 510      -- sent to the radar when S11 is released
local priorityLockHold = 0.5        -- seconds after S11 during which the normal lock won't move the TDC back to the cursor

local priorityTargets = {}
for k = 1, MAX_PRIORITY do
	local sfx
	if k < 10 then
		sfx = "_0" .. k .. "_"
	else
		sfx = "_" .. k .. "_"
	end
	local prioritySTR = "PRIORITY_CONTACT" .. sfx

	local pt = {
		active = false,   -- true while this group holds a target
		trackIndex = 0,   -- which filtered track it is
		trackGen = 0      -- that track's generation, so a reused slot isn't mistaken for it
	}

	for _, name in ipairs(filteredParamNames) do
		pt[name] = get_param_handle(prioritySTR .. name)
	end
	pt.priority = get_param_handle(prioritySTR .. "priority")
	pt.bearing = get_param_handle(prioritySTR .. "bearing")   -- true bearing to the target, degrees 0-360
	pt.mach = get_param_handle(prioritySTR .. "mach")         -- Mach number x 100 (0.2 = 20, 1.01 = 101)
	pt.rangeNM = get_param_handle(prioritySTR .. "rangeNM")   -- range in nautical miles, rounded
	pt.HUDAz = get_param_handle(prioritySTR .. "HUDAz")       -- relative direction in radians (- left, + right)

	priorityTargets[k] = pt
end

local NumberOfPriorityTargets = get_param_handle("NumberOfPriorityTargets")
local priorityLockPressed = false

local function countPriority()
	local n = 0

	for k = 1, MAX_PRIORITY do
		if priorityTargets[k].active then
			n = n + 1
		end
	end

	return n
end

local function findPriorityOfTrack(trackIndex)
	for k = 1, MAX_PRIORITY do
		local pt = priorityTargets[k]

		if pt.active and pt.trackIndex == trackIndex and pt.trackGen == filteredContacts[trackIndex].gen then
			return k
		end
	end

	return nil
end

-- removes a priority target and closes the gap: everything below it moves up one group
local function removePriority(k)
	for j = k, MAX_PRIORITY - 1 do
		local a, b = priorityTargets[j], priorityTargets[j + 1]

		a.active, a.trackIndex, a.trackGen = b.active, b.trackIndex, b.trackGen
	end

	local last = priorityTargets[MAX_PRIORITY]
	last.active = false
	last.trackIndex = 0
	last.trackGen = 0
end

-- the filtered track closest to the cursor, if it's near enough
local function trackUnderCursor()
	local cx, cy = Cursor_X:get(), Cursor_Y:get()
	local best, bestDist = nil, prioritySelectGate

	for n = 1, MAX_FILTERED do
		local ft = filteredContacts[n]

		if ft.active and ft.inScope then
			local dx = cx - ft.BSX:get()
			local dy = cy - ft.BSY:get()
			local d = math.sqrt(dx * dx + dy * dy)

			if d < bestDist then
				best, bestDist = n, d
			end
		end
	end

	return best
end

local function givePriority()
	local n = trackUnderCursor()
	if not n or findPriorityOfTrack(n) then
		return -- nothing there, or it's already a priority target
	end

	local count = countPriority()
	if count >= MAX_PRIORITY then
		return -- full
	end

	local pt = priorityTargets[count + 1]
	pt.active = true
	pt.trackIndex = n
	pt.trackGen = filteredContacts[n].gen
end

local function takePriority()
	local n = trackUnderCursor()
	if not n then
		return
	end

	local k = findPriorityOfTrack(n)
	if k then
		removePriority(k)
	end
end

-- 1 -> N, 2 -> 1, 3 -> 2, 4 -> 3 (the targets move between groups, the groups keep their numbers)
local function stepPriority()
	local count = countPriority()
	if count < 2 then
		return
	end

	local firstTrack, firstGen = priorityTargets[1].trackIndex, priorityTargets[1].trackGen

	for j = 1, count - 1 do
		local a, b = priorityTargets[j], priorityTargets[j + 1]

		a.trackIndex, a.trackGen = b.trackIndex, b.trackGen
	end

	priorityTargets[count].trackIndex = firstTrack
	priorityTargets[count].trackGen = firstGen
end

local function sendToRadar(command, value)
	local ok, err = pcall(function()
		simpleRadar:SetCommand(command, value)
	end)

	if not ok then
		print_message_to_user("PRIORITY LOCK: could not send command " .. tostring(command) .. " to the radar: " .. tostring(err))
	end
end

-- S11 pressed: point the TDC at priority 1 and start the lock
local function pressPriorityLock()
	local pt = priorityTargets[1]

	if pt.active then
		local ft = filteredContacts[pt.trackIndex]

		priorityLockTimer = priorityLockHold
		-- the track's azimuth is the level one, the radar's TDC uses its own (roll-shrunk) azimuth
		radar.RADAR_TDC_AZIMUTH:set(STTContact.levelToSearchAz(ft.AZIMUTH:get(), ft.el, get_param_handle("BASE_SENSOR_ROLL"):get()))
		radar.RADAR_TDC_RANGE:set(ft.RANGE:get())

		priorityLockPressed = true

		if priorityLockSendsCommand then
			sendToRadar(priorityLockStart, 1)
		end
	end
end

-- S11 released
local function releasePriorityLock()
	if not priorityLockPressed then
		return
	end

	priorityLockPressed = false
	priorityLockTimer = priorityLockHold

	if priorityLockSendsCommand then
		sendToRadar(priorityLockFinish, 1)
	end
end

local function updatePriorityTargets(dt)
	if priorityLockTimer > 0 then
		priorityLockTimer = priorityLockTimer - dt
	end

	local inSTT = (radar.RADAR_MODE:get() == 3)

	-- a priority target whose track is gone is dropped, and the ones below it move up
	local g = 1
	while g <= MAX_PRIORITY do
		local pt = priorityTargets[g]

		if pt.active then
			local ft = filteredContacts[pt.trackIndex]

			if (g == 1 and inSTT) or (ft.active and ft.gen == pt.trackGen) then
				g = g + 1
			else
				removePriority(g) -- the next target has moved into this group, so look at it again
			end
		else
			g = g + 1
		end
	end

	-- write the params: group k is the priority k target
	for k = 1, MAX_PRIORITY do
		local pt = priorityTargets[k]

		if k == 1 and inSTT then
			-- Priority 1 in STT = the RADAR_STT_* params, nothing else.
			-- The handles are looked up once and kept (STTContact.h).
			if not STTContact.h then
				STTContact.h = {}

				for _, name in ipairs(filteredParamNames) do
					STTContact.h[name] = STTContact[name] or get_param_handle(STTContactSTR .. name)
				end

				for _, name in ipairs({"bearing", "HUDAz", "rangeNM", "mach"}) do
					STTContact.h[name] = get_param_handle(STTContactSTR .. name)
				end
			end

			for name, h in pairs(STTContact.h) do
				-- NCTR is left alone: the radar gives none in STT, so it keeps the one the track had
				if pt[name] and name ~= "NCTR" then
					pt[name]:set(h:get())
				end
			end

			-- the world position comes from derive() (plain numbers, not params)
			pt.WORLDX:set(STTContact.worldX or 0)
			pt.WORLDZ:set(STTContact.worldZ or 0)

			-- these must be set AFTER the copy, the STT params have no value for them
			pt.priority:set(1)
			pt.FRESH:set(1)
			pt.isFresh:set(1)
			pt.TIME:set(dt) -- always positive so anything treating TIME > 0 as active shows it
		elseif pt.active then
			local ft = filteredContacts[pt.trackIndex]

			for _, name in ipairs(filteredParamNames) do
				pt[name]:set(ft[name]:get())
			end

			pt.priority:set(k)

			-- true bearing from you to the target (0 = north, clockwise): your compass heading plus the target's
			-- azimuth relative to your nose (+ is right, so a target 20 degrees left is heading - 20)
			pt.bearing:set((get_param_handle("HEADING"):get() + math.deg(ft.AZIMUTH:get())) % 360)

			-- relative azimuth in radians (- is left, + is right)
			local relRad = (ft.AZIMUTH:get() + math.pi) % TWOPI - math.pi
			pt.HUDAz:set(ft.hudAz)

			-- range in nautical miles, rounded
			pt.rangeNM:set(math.floor(ft.RANGE:get() * M_TO_NMI + 0.5))

			-- Mach x 100: the track's speed over the speed of sound at its (estimated) altitude
			local speed = math.sqrt(ft.vx * ft.vx + ft.vy * ft.vy + ft.vz * ft.vz)
			local altM = math.max(0, math.min(20000, ft.alt:get() / M_TO_FT))
			local temp = (altM <= 11000) and (288.15 - 0.0065 * altM) or 216.65
			pt.mach:set(math.floor(speed / math.sqrt(1.4 * 287.05 * temp) * 100 + 0.5))
		else
			pt.FRESH:set(0)
			pt.isFresh:set(0)
			pt.TIME:set(-1)
			pt.priority:set(0)
			pt.bearing:set(0)
			pt.HUDAz:set(0)
			pt.mach:set(0)
			pt.rangeNM:set(0)
		end
	end

	-- In STT priority 1 is always shown (it comes from the STT params), even if no target was given a priority number before the lock.
	-- Without this the count is 0 for a lock made from the cursor or an ACM auto lock, and anything that checks the count hides the box.
	NumberOfPriorityTargets:set(math.max(countPriority(), inSTT and 1 or 0))
end



-- stuff which makes life easier


local function computeBscopePos(az, rangeNM)
	local bsAzLimit = perfomance.scan_volume_azimuth / 2
	local bsMaxRange = RDRFullRange:get()

	local x = (az / bsAzLimit) * scopeHalfExtent
	local y = (rangeNM / bsMaxRange) * (scopeHalfExtent * 2) / bscopeYDivisor

	x = math.max(-scopeHalfExtent, math.min(scopeHalfExtent, x))
	-- y = math.max(0, math.min(scopeHalfExtent * 2, y))

	return x, y
end


-- Works out every derived param (BSX/BSY, relHdg, RDX/RDY, alt, pitch, ...) for one contact.
-- Used for the raw RADAR_CONTACT_xx contacts AND the filtered contacts, so both always match.
local function processContact(contact, rawAz, rawEl, rawRange, rawTime, rawVX, rawVY, rawVZ)
	local bx, by = computeBscopePos(rawAz, rawRange * M_TO_NMI)
	contact.BSX:set(bx)
	contact.BSY:set(by)

	-- PPI scope position (only the filtered contacts have these params, the raw ones skip it)
	if contact.PPIX then
		local fullRange = RDRFullRange:get()
		local f = (fullRange > 0) and (rawRange * M_TO_NMI / fullRange) or 0

		contact.PPIX:set(f * math.sin(rawAz))
		contact.PPIY:set(f * math.cos(rawAz))
	end



	--[[if contactDebugTimer <= 0 then
    		print_message_to_user(string.format(
        		"C%d: TIME=%.3f  FRIENDLY=%.0f  BSX=%.3f  BSY=%.3f",
        		i, contact.TIME:get(), contact.FRIENDLY:get(), contact.BSX:get(), contact.BSY:get()
    		))
end]]


	if rawTime > 0 then
		local ownHdg = baseData.getHeading()
		-- local selfZ, selfY, selfX = baseData.getSelfCoordinates()

		local horVel, horVelKts, displayZoom, alt, u_hat, v_xz, v_hy, corrEl -- , deltaCX, deltaCZ, contactX, contactZ, dx, dz



		if rawTime < contact.prevTime then
			contact.selfAltFt = baseData.getBarometricAltitude()
			contact.selfPitch = baseData.getPitch()
			contact.antennaEl:set(radar.SCAN_ZONE_ORIGIN_ELEVATION:get())
		end

		-- corrEl = angle above the horizon when the return arrived (antennaEl is an angle, not something to take tan of).
		-- HUDEl must use the CURRENT pitch: selfPitch is frozen at the last return, so the marker stopped following when you pitched.
		corrEl = rawEl + contact.antennaEl:get()
		contact.HUDEl:set(corrEl - baseData.getPitch())

		horVel = math.sqrt(rawVX^2 + rawVZ^2)
		horVelKts = horVel * MS_TO_KTS
		-- contact.horVel:set(horVelKts)


		-- contact.vel:set(math.sqrt(horVelKts^2 + (rawVY * MS_TO_KTS)^2))

		local relHdgVal = TWOPI - (math.atan2(rawVX, rawVZ) + HALFPI) - ownHdg
		contact.relHdg:set(relHdgVal)

		-- Predicted-heading line for the B-scope
		local predictSeconds = 20 -- how far ahead it will be

		local relX = math.sin(rawAz) * rawRange
		local relZ = math.cos(rawAz) * rawRange

		local velRelX = horVel * math.cos(relHdgVal)
		local velRelZ = horVel * math.sin(relHdgVal)

		local predRelX = relX + velRelX * predictSeconds
		local predRelZ = relZ + velRelZ * predictSeconds

		local predRange = math.sqrt(predRelX^2 + predRelZ^2)
		local predAz = math.atan2(predRelX, predRelZ)

		local bx2, by2 = computeBscopePos(predAz, predRange * M_TO_NMI)

		contact.BSHdg:set(math.atan2(-(bx2 - bx), by2 - by))

		-- deltaCX = math.cos(rawAz + math.pi / 2) * rawRange
		-- contactX = selfX - deltaCX
		-- deltaCZ = math.sin(rawAz + math.pi / 2) * rawRange
		-- contactZ = selfZ - deltaCZ
		-- dx = math.cos(ownHdg) * -deltaCZ - math.sin(ownHdg) * deltaCX
		-- dz = math.cos(ownHdg) * deltaCX + math.sin(ownHdg) * deltaCZ



		if radarScopeMode:get() == 1 then
			displayZoom = CDScale:get() * RDMult

			contact.RDX:set((math.cos(-rawAz + HALFPI) * rawRange) / displayZoom)
			contact.RDY:set((math.sin(-rawAz + HALFPI) * rawRange) / displayZoom)

			contact.RDVelvec:set((horVel * 30) / displayZoom)
		elseif radarScopeMode:get() == 2 then
			displayZoom = CDScale:get()
			-- local bx, by = computeBscopePos(rawAz, rawRange * M_TO_NMI)
			local bx, by = computeBscopePos(rawAz, rawRange * M_TO_NMI) -- TODO: Fix so this uses the cursorGain stuff
			contact.RDX:set(bx)
			contact.RDY:set(by)

			--[[
		local deltaAz = rawAz - contact.prevAz
		local angularVelocity

		if deltaAz ~= 0 then
			-- printButBetter("a", "RC" .. i)
			contact.prevAz = rawAz
			
			angularVelocity = deltaAz / updateTimeStep --[rad/s]
			contact.prevAzVel = angularVelocity
		else
			-- printButBetter("b", "RC" .. i)
			angularVelocity = contact.prevAzVel
		end
		
		--(math.sqrt(angularVelocity^2 + (rawVZ * M_TO_NMI)^2) * 30) / displayZoom
		--]]

			local RdVelvecY = (rawVZ * M_TO_NMI * 30) / displayZoom

			contact.RDVelvecX:set(Math.cot(contact.BSHdg:get() + math.rad(90)) * RdVelvecY) -- TODO: Fix and use the commented code above, this is flawed because the value blows up at some angles. (OLD: math.rad(angularVelocity) * 30)
			contact.RDVelvecY:set(RdVelvecY)
			contact.RDVelvec:set(math.sqrt(contact.RDVelvecX:get()^2 + contact.RDVelvecY:get()^2)) -- [math.sqrt(deg^2 + nmi^2)/s]
		end

		alt = (contact.selfAltFt + math.sin(corrEl) * rawRange) * M_TO_FT -- Flawed because there's no exact pos of the contact
		contact.alt:set(alt)
		contact.altK:set(alt / 1000)


		contact.altScpRange:set((rawRange * M_TO_NMI) / CDScale:get())
		u_hat = {
			x = math.cos(ownHdg),
			y = math.sin(ownHdg)
		}

		v_xz = {
			x = rawVX,
			y = rawVZ
		}

		v_hy = {
			x = u_hat.x * v_xz.x + u_hat.y * v_xz.y,
			y = rawVY
		}

		contact.pitch:set(math.atan2(v_hy.x, v_hy.y))
		contact.altScpVelvec:set((math.sqrt(v_hy.x^2 + v_hy.y^2) * 30 * M_TO_NMI) / CDScale:get())



		contact.prevTime = rawTime
	end
end



-- stuff to help with the filter



local function relativeToWorld(az, el, slantRange, selfX, selfZ, hdg)
	local hRange = math.cos(el) * slantRange
	local fwd = math.cos(az) * hRange
	local right = math.sin(az) * hRange

	return selfX + fwd * math.cos(hdg) - right * math.sin(hdg),
		selfZ + fwd * math.sin(hdg) + right * math.cos(hdg)
end

-- returns azimuth and HORIZONTAL range
local function worldToRelative(wx, wz, selfX, selfZ, hdg)
	local dx = wx - selfX
	local dz = wz - selfZ

	local fwd = dx * math.cos(hdg) + dz * math.sin(hdg)
	local right = -dx * math.sin(hdg) + dz * math.cos(hdg)

	return math.atan2(right, fwd), math.sqrt(fwd * fwd + right * right)
end

local function nctrCompatible(a, b)
	if a == b then
		return true
	end

	if nctrEmptyIsWildcard and (a == nil or a == "" or b == nil or b == "") then
		return true
	end

	return false
end

local function distanceToTrack(ft, wx, wz)
	local dx = wx - ft.worldX
	local dz = wz - ft.worldZ
	return math.sqrt(dx * dx + dz * dz)
end

-- Merge one radar return into a track
local function applyPlot(ft, p)
	local c = p.raw

	-- the return is a bit old, so move it forward along the track's velocity to where the target is now
	local plotAge = math.max(0, filterClock - p.time)
	local oldX, oldY, oldZ = ft.worldX, ft.worldY, ft.worldZ
	ft.worldX = ft.worldX + (p.wx + ft.vx * plotAge - ft.worldX) * blendFactor
	ft.worldZ = ft.worldZ + (p.wz + ft.vz * plotAge - ft.worldZ) * blendFactor
	ft.worldY = ft.worldY + (p.wy + ft.vy * plotAge - ft.worldY) * blendFactor
	ft.el = p.el

	-- the track just jumped. The HUD angles keep showing where it was and slide across (the offset fades out in updateFilteredContacts)
	if ft.hasPos then
		ft.offX = ft.offX + oldX - ft.worldX
		ft.offY = ft.offY + oldY - ft.worldY
		ft.offZ = ft.offZ + oldZ - ft.worldZ
	end
	ft.hasPos = true

	-- Speed and heading come from where the target actually was (its world coordinates), not from the radar's own VX/VZ.
	-- See velFilter. The return is timestamped with when it was really detected.
	velFilter.feed(ft, velFilter.window, p.time, p.wx, nil, p.wz)

	-- this still comes from the radar might make it custom later
	ft.vy = c.VY:get()

	-- identity / signal fields are overwritten by the winning return
	ft.nctr = p.nctr
	ft.NCTR:set(p.nctr)
	ft.FRIENDLY:set(c.FRIENDLY:get())
	ft.NOISE:set(c.NOISE:get())
	ft.RCS:set(c.RCS:get())
	ft.RCS_COEFF:set(c.RCS_COEFF:get())
	ft.RND:set(c.RND:get())

	ft.age = 0
	ft.srcSlot = p.rawIndex
	c.ownerTrack = ft.index
	c.ownerGen = ft.gen
end

local function spawnTrack(p)
	for n = 1, MAX_FILTERED do
		local ft = filteredContacts[n]

		if not ft.active then
			ft.active = true
			ft.worldX = p.wx
			ft.worldZ = p.wz
			ft.worldY = p.wy
			ft.offX, ft.offY, ft.offZ = 0, 0, 0
			ft.hasPos = false
			ft.selfAltFt = 0
			ft.selfPitch = 0
			ft.prevTime = 11
			ft.gen = ft.gen + 1
			ft.spawnClock = filterClock
			ft.inScope = true

			-- no speed known yet, it's measured from the next returns
			ft.vx = 0
			ft.vy = 0
			ft.vz = 0
			ft.velInit = false
			ft.hist = {}
			ft.abInit = false

			applyPlot(ft, p)
			return n
		end
	end

	return nil
end

local function deactivateTrack(ft)
	ft.active = false
	ft.srcSlot = 0

	ft.FRESH:set(0)
	ft.isFresh:set(0)
	ft.TIME:set(-1)
	ft.WORLDX:set(0)
	ft.WORLDZ:set(0)
end


-- this is the headache part, this turns the radar returns into coordinates using the aircrafts pos and heading
-- it uses where your going to compensate for your own movement(finally it works lmao)


local hdgSign = (HDG_SIGN ~= 0) and HDG_SIGN or 1
local hdgSignLocked = (HDG_SIGN ~= 0)
local hdgPrevX, hdgPrevZ = nil, nil
local hdgTimer = 0
local hdgScorePlus, hdgScoreMinus, hdgSamples = 0, 0, 0
local FilterHdgSign = get_param_handle("FilterHdgSign")

local function updateHeadingSign(selfX, selfZ, rawHdg, dt)
	FilterHdgSign:set(hdgSign)

	if hdgSignLocked then
		return
	end

	hdgTimer = hdgTimer + dt
	if hdgTimer < 0.5 then
		return
	end

	local span = hdgTimer
	hdgTimer = 0

	if hdgPrevX == nil then
		hdgPrevX, hdgPrevZ = selfX, selfZ
		return
	end

	local dx = selfX - hdgPrevX
	local dz = selfZ - hdgPrevZ
	hdgPrevX, hdgPrevZ = selfX, selfZ

	if math.sqrt(dx * dx + dz * dz) / span < 60 then
		return -- too slow to say which way you're going
	end

	if math.abs(math.sin(rawHdg)) < 0.35 then
		return -- pointing (nearly) north/south: both signs predict the same ground track
	end

	local track = math.atan2(dz, dx)

	hdgScorePlus = hdgScorePlus + math.cos(track - rawHdg)
	hdgScoreMinus = hdgScoreMinus + math.cos(track + rawHdg)
	hdgSamples = hdgSamples + 1

	if hdgSamples >= 6 then
		local plus = hdgScorePlus / hdgSamples
		local minus = hdgScoreMinus / hdgSamples

		if plus > 0.8 and minus < 0.5 then
			hdgSign = 1
			hdgSignLocked = true
		elseif minus > 0.8 and plus < 0.5 then
			hdgSign = -1
			hdgSignLocked = true

			-- everything so far was placed with the wrong sign, start the tracks again
			for n = 1, MAX_FILTERED do
				if filteredContacts[n].active then
					deactivateTrack(filteredContacts[n])
				end
			end

			print_message_to_user("FILTER: your heading counts the other way round, now using HDG_SIGN = -1")
		else
			print_message_to_user("FILTER: your ground track doesn't match your heading either way round, the x/z axes may be swapped")
		end

		FilterHdgSign:set(hdgSign)
		hdgScorePlus, hdgScoreMinus, hdgSamples = 0, 0, 0
	end
end


-- own pose history, so a return is placed from where YOU were when it was detected
local poseHist = {}
local poseHistSeconds = 10

local function recordPose(t, x, z, hdg, y, roll, pitch)
	poseHist[#poseHist + 1] = {t = t, x = x, z = z, hdg = hdg, y = y, roll = roll, pitch = pitch}
	while #poseHist > 2 and poseHist[1].t < t - poseHistSeconds do
		table.remove(poseHist, 1)
	end
end

local function poseAt(t)
	local n = #poseHist
	if n == 0 then return nil end

	local last = poseHist[n]
	if t >= last.t then return last.x, last.z, last.hdg, last.y, last.roll, last.pitch end

	local first = poseHist[1]
	if t <= first.t then return first.x, first.z, first.hdg, first.y, first.roll, first.pitch end

	for i = n - 1, 1, -1 do
		local a, b = poseHist[i], poseHist[i + 1]
		if t >= a.t then
			local f = (t - a.t) / (b.t - a.t)
			local dh = math.atan2(math.sin(b.hdg - a.hdg), math.cos(b.hdg - a.hdg)) -- shortest way round
			return a.x + (b.x - a.x) * f, a.z + (b.z - a.z) * f, a.hdg + dh * f, a.y + (b.y - a.y) * f,
				a.roll + (b.roll - a.roll) * f, a.pitch + (b.pitch - a.pitch) * f
		end
	end
end

-- where a track will be on the B-scope in some seconds
local function projectedScreenPos(ft, seconds, selfX, selfZ, hdg)
	local wx = ft.worldX + ft.vx * seconds
	local wz = ft.worldZ + ft.vz * seconds

	local az, hRange = worldToRelative(wx, wz, selfX, selfZ, hdg)

	return computeBscopePos(az, (hRange / math.max(math.cos(ft.el), 0.2)) * M_TO_NMI)
end

-- Speed and heading params for a filtered track, from its coordinates.
-- Runs after processContact, so these replace what the radar's own velocity would have given. (these are more accurate)
local function applyTrackMotion(ft, selfX, selfZ, hdg)
	local vx, vz = ft.vx, ft.vz
	local speed = math.sqrt(vx * vx + vz * vz)

	-- PPI velocity vector: 30 seconds of travel as a fraction of the full range
	local ppiFullRange = RDRFullRange:get()
	ft.PPIVelvec:set((ppiFullRange > 0) and (speed * 30 / (ppiFullRange * NMI_TO_M)) or 0)

	ft.horVel:set(speed * MS_TO_KTS)                                  -- knots
	ft.vel:set(math.sqrt(speed * speed + ft.vy * ft.vy) * MS_TO_KTS)  -- knots


	local trueHdg = math.atan2(vz, vx)
	ft.heading:set(math.deg(trueHdg % TWOPI))
	ft.relHdg:set((trueHdg - hdg) % TWOPI)

	-- the heading line i think
	local bx, by = projectedScreenPos(ft, 0, selfX, selfZ, hdg)

	if speed > 1 then
		local bx2, by2 = projectedScreenPos(ft, 20, selfX, selfZ, hdg)
		ft.BSHdg:set(math.atan2(-(bx2 - bx), by2 - by))
	end

	if radarScopeMode:get() == 2 then
		-- 30 seconds of travel
		local bx3, by3 = projectedScreenPos(ft, 30, selfX, selfZ, hdg)
		local f = (scopeHalfExtent * 2) / bscopeYDivisor
		local vX = (bx3 - bx) / f
		local vY = (by3 - by) / f

		ft.RDVelvecX:set(vX)
		ft.RDVelvecY:set(vY)
		ft.RDVelvec:set(math.sqrt(vX * vX + vY * vY))
	end
end

local filterDebugTimer = 0

local function updateFilteredContacts()
	local searching = radar.RADAR_MODE:get() == 1

	-- getSelfCoordinates returns north, ALTITUDE, east. The second value used to be taken as the east coordinate, so your own
	-- east movement was never accounted for and every contact looked like it was moving the other way (worse the more you turn).
	local selfX, selfAltGeo, selfZ = baseData.getSelfCoordinates()
	local selfAlt = baseData.getBarometricAltitude() -- metres
	local selfRoll = get_param_handle("BASE_SENSOR_ROLL"):get()
	local selfPitch = baseData.getPitch()
	local dt = updateTimeStep

	radar.updateOwnVelocity(selfX, selfAlt, selfZ, dt)

	filterClock = filterClock + dt
	filterSelfX, filterSelfZ = selfX, selfZ
	updateHeadingSign(selfX, selfZ, baseData.getHeading(), dt)
	local hdg = baseData.getHeading() * hdgSign
	recordPose(filterClock, selfX, selfZ, hdg, selfAlt, selfRoll, selfPitch)


	-- 1. Age and coast every active track
	for n = 1, MAX_FILTERED do
		local ft = filteredContacts[n]

		if ft.active then
			if searching then
				ft.age = ft.age + dt -- only searching ages a track out
			end

			if coastTracks then
				ft.worldX = ft.worldX + ft.vx * dt
				ft.worldZ = ft.worldZ + ft.vz * dt
				ft.worldY = ft.worldY + ft.vy * dt
			end

			-- fade out the jump from the last return
			local fade = (velFilter.hudSmooth > 0) and math.exp(-dt / velFilter.hudSmooth) or 0
			ft.offX, ft.offY, ft.offZ = ft.offX * fade, ft.offY * fade, ft.offZ * fade
		end
	end


	-- 2. get new radar returns. A raw slot only counts when its az/el/range just changed,
	--    stale stuff is ignored(like when you roll)
	-- forget used returns after a while
	velFilter.seenClean = (velFilter.seenClean or 0) - dt

	if velFilter.seenClean <= 0 then
		velFilter.seenClean = 1

		for key, t in pairs(velFilter.seen) do
			if filterClock - t > velFilter.seenSeconds then
				velFilter.seen[key] = nil
			end
		end
	end

	local plots = {}
	velFilter.plotsPrinted = 0 -- debug prints are capped at 3 returns per frame, too many lines stall the sim

	for i = 1, 99 do
		local c = contacts[i]

		local az = c.AZIMUTH:get()
		local el = c.ELEVATION:get()
		local rng = c.RANGE:get()

		local changed = az ~= c.fPrevAz or el ~= c.fPrevEl or rng ~= c.fPrevRange

		if rearmPlots and searching then
			changed = true -- first look after a clear: whatever the radar shows now counts as a new return
		end

		if searching or not rearmPlots then
			c.fPrevAz, c.fPrevEl, c.fPrevRange = az, el, rng
		end

		-- The radar shifts its contact list down when old contacts expire, so the SAME contact turns up in a different slot with
		-- the same values and looks like a new return, 10 s old, and gets placed again from the wrong pose (the ghost copies).
		-- A real new detection has slightly different values, so only exact repeats are dropped.
		local seenKey = nil

		if searching and changed and c.TIME:get() >= 0 and rng > 0 and rng <= ingestMaxRange then
			seenKey = string.format("%.7f|%.7f|%.2f", az, el, rng)

			if velFilter.seen[seenKey] then
				seenKey = nil
			end
		end

		if seenKey then
			velFilter.seen[seenKey] = filterClock

			-- place the return from where YOU were when the radar saw it, not where you are now
			local detTime = filterClock - math.max(0, c.TIME:get())
			local px, pz, ph, py, pr, pp = poseAt(detTime)

			-- el is above the horizon (plus the antenna's own elevation, same as processContact). az shrinks with your roll, so put it
			-- back to the level azimuth using the roll you had when it was seen, before it becomes world coordinates.
			local lEl = el + radar.SCAN_ZONE_ORIGIN_ELEVATION:get()
			local lAz = STTContact.searchToLevelAz(az, lEl, pr or selfRoll)
			local wx, wz = relativeToWorld(lAz, lEl, rng, px or selfX, pz or selfZ, ph or hdg)
			local wy = (py or selfAlt) + math.sin(lEl) * rng

			velFilter.plotsPrinted = (velFilter.plotsPrinted or 0) + 1

			if velFilter.plotDebug and velFilter.plotsPrinted <= 3 then
				print_message_to_user(string.format(
					"PLOT raw#%d | raw az %.2f el %.2f rng %.1fnm TIME %.2f | roll %.1f pitch %.1f hdg %.1f | origin %.2f level az %.2f el %.2f | world x %.0f z %.0f y %.0f | self x %.0f z %.0f y %.0f",
					i, math.deg(az), math.deg(el), rng * M_TO_NMI, c.TIME:get(),
					math.deg(pr or selfRoll), math.deg(pp or selfPitch), math.deg(ph or hdg), math.deg(radar.SCAN_ZONE_ORIGIN_ELEVATION:get()), math.deg(lAz), math.deg(lEl),
					wx, wz, wy, px or selfX, pz or selfZ, py or selfAlt))
			end

			plots[#plots + 1] = {
				raw = c, rawIndex = i, el = lEl, wx = wx, wz = wz, wy = wy,
				time = detTime, -- when the radar actually saw it
				nctr = c.NCTR:get(),
				track = nil, dist = math.huge
			}
		end
	end


	if rearmPlots and searching then
		rearmPlots = false
	end


	-- 3. finds other tracks in range and correct NCTR
	for _, p in ipairs(plots) do
		local bestTrack, bestDist = nil, gateDistanceMeters

		for n = 1, MAX_FILTERED do
			local ft = filteredContacts[n]

			if ft.active and nctrCompatible(ft.nctr, p.nctr) then
				local d = distanceToTrack(ft, p.wx, p.wz)

				if d < bestDist then
					bestTrack, bestDist = n, d
				end
			end
		end

		p.track, p.dist = bestTrack, bestDist
	end


	-- 4. closest one wins
	local winner = {}

	for pi, p in ipairs(plots) do
		if p.track then
			local w = winner[p.track]

			if not w or p.dist < plots[w].dist then
				winner[p.track] = pi
			end
		end
	end

	for n, pi in pairs(winner) do
		applyPlot(filteredContacts[n], plots[pi])
	end


	-- 5. Returns that matched nothing start new tracks
	for _, p in ipairs(plots) do
		if not p.track then
			local isCopy = false

			for n = 1, MAX_FILTERED do
				local ft = filteredContacts[n]

				if ft.active and nctrCompatible(ft.nctr, p.nctr)
				and distanceToTrack(ft, p.wx, p.wz) < gateDistanceMeters then
					isCopy = true
					break
				end
			end

			if not isCopy then
				spawnTrack(p)
			end
		end
	end


	-- 6. Drop old tracks, then write every param for the rest
	for n = 1, MAX_FILTERED do
		local ft = filteredContacts[n]

		-- How long since this track was last confirmed? Normally that's the time since the last
		-- merged return, but if the raw slot that feeds it is still being refreshed

		local ageNow = ft.age

		if ft.active and ft.srcSlot > 0 then
			local src = contacts[ft.srcSlot]

			if src.ownerTrack == ft.index and src.ownerGen == ft.gen then
				local srcTime = src.TIME:get()

				if srcTime > 0 and srcTime < ageNow then
					ageNow = srcTime
				end
			end
		end

		if ft.active and searching then
			ft.age = ageNow -- a long STT lock doesn't make the track look old
		end

		if ft.active and ageNow > trackTimeoutSeconds then
			deactivateTrack(ft)
		end

		if ft.active then
			-- the track lives in the world, so az/range are recomputed from where you are now
			local az, hRange = worldToRelative(ft.worldX, ft.worldZ, selfX, selfZ, hdg)
			local range = hRange / math.max(math.cos(ft.el), 0.2)
			local time = math.max(ageNow, dt)

			ft.AZIMUTH:set(az)
			ft.ELEVATION:set(ft.el)
			ft.RANGE:set(range)
			ft.TIME:set(time)

			ft.VX:set(ft.vx)
			ft.VY:set(ft.vy)
			ft.VZ:set(ft.vz)

			ft.WORLDX:set(ft.worldX)
			ft.WORLDZ:set(ft.worldZ)

			-- past the max range of the scope the track still exists, it just isn't shown
			local scale = RDRFullRange:get()
			ft.inScope = (not hideBeyondScopeRange) or scale <= 0 or (range * M_TO_NMI <= scale * radar.ppi.topF)

			local shown = ft.inScope and 1 or 0
			ft.FRESH:set(shown)
			ft.isFresh:set(shown)

			processContact(ft, az, ft.el, range, time, ft.vx, ft.vy, ft.vz)
			applyTrackMotion(ft, selfX, selfZ, hdg)

			-- altitude from the track's own height (processContact's version used the raw elevation), feet
			ft.alt:set(ft.worldY * M_TO_FT)
			ft.altK:set(ft.worldY * M_TO_FT / 1000)
			radar.altScpOut(ft, ft.worldX, ft.worldY, ft.worldZ, ft.vx, ft.vy, ft.vz, selfX, selfAlt, selfZ)

			-- HUD angles from the track's own coordinates, so they move smoothly with you and the target between returns.
			-- (position + the fading jump offset). hudAz is left/right of the nose, hudEl is above the nose, both without roll.
			local hAz, hRng = worldToRelative(ft.worldX + ft.offX, ft.worldZ + ft.offZ, selfX, selfZ, hdg)
			local hEl = math.atan2(ft.worldY + ft.offY - selfAlt, math.max(hRng, 1))

			ft.hudAz = (hAz + math.pi) % TWOPI - math.pi
			ft.hudEl = hEl - baseData.getPitch()
			ft.HUDEl:set(ft.hudEl)
		end
	end


	if velFilter.plotDebug then
		velFilter.dbgT = (velFilter.dbgT or 0) - dt

		if velFilter.dbgT <= 0 then
			velFilter.dbgT = 0.5

			-- your own ground velocity over the last second, from the pose history
			local ox, oz = 0, 0
			local np = #poseHist

			if np > 1 then
				local pa = poseHist[1]
				local pb = poseHist[np]

				for pi = np, 1, -1 do
					if poseHist[pi].t <= pb.t - 1 then
						pa = poseHist[pi]
						break
					end
				end

				if pb.t - pa.t > 0.2 then
					ox, oz = (pb.x - pa.x) / (pb.t - pa.t), (pb.z - pa.z) / (pb.t - pa.t)
				end
			end

			local own2 = math.max(ox * ox + oz * oz, 1)

			local shownCount = 0
			local line = string.format("VEL | own v north %.0f east %.0f (%.0f m/s) hdg %.1f roll %.1f | getSelfCoordinates 1st %.0f 2nd %.0f 3rd %.0f", ox, oz, math.sqrt(ox * ox + oz * oz), math.deg(hdg), math.deg(selfRoll), selfX, selfAltGeo, selfZ)

			for n = 1, MAX_FILTERED do
				local ft = filteredContacts[n]

				if ft.active and shownCount < 3 then
					shownCount = shownCount + 1
					-- kAlong / kSide = the track's velocity as a fraction of YOUR velocity (along it / sideways).
					-- For a target that is really standing still both should be 0. If they are not, that part of your own speed is leaking in.
					line = line .. string.format(" || T%d world x %.0f z %.0f y %.0f v %.0f/%.0f/%.0f (n %d) kAlong %.2f kSide %.2f rng %.1fnm",
						n, ft.worldX, ft.worldZ, ft.worldY, ft.vx, ft.vy, ft.vz, ft.hist and #ft.hist or 0,
						(ft.vx * ox + ft.vz * oz) / own2, (ft.vx * oz - ft.vz * ox) / own2, ft.RANGE:get() * M_TO_NMI)
				end
			end

			print_message_to_user(line)
		end
	end

	if filterDebug then
		filterDebugTimer = filterDebugTimer - dt

		if filterDebugTimer <= 0 then
			filterDebugTimer = 1

			local count = 0
			for n = 1, MAX_FILTERED do
				if filteredContacts[n].active then
					count = count + 1
				end
			end

			local line = string.format("FILTER: %d tracks, %d new returns, hdgSign %d", count, #plots, hdgSign)

			for n = 1, MAX_FILTERED do
				local ft = filteredContacts[n]

				if ft.active then
					local src = contacts[ft.srcSlot > 0 and ft.srcSlot or 1]
					line = line .. string.format(" | track %d: %.0f kts hdg %.0f (radar says %.0f kts)", n,
						math.sqrt(ft.vx ^ 2 + ft.vz ^ 2) * MS_TO_KTS, math.deg(math.atan2(ft.vz, ft.vx) % TWOPI),
						math.sqrt(src.VX:get() ^ 2 + src.VZ:get() ^ 2) * MS_TO_KTS)
					break
				end
			end

			print_message_to_user(line)
		end
	end
end


-- ============================================================
-- SCAN ZONE, ACM MODES AND LOCK SAFETY
--
-- ACMmode (set elsewhere, only READ here): 0 = BVR, 1 = vertical scan, 2 = horizontal scan, 3 = HUD scan.
-- The two params for the display:
--   RadarWidthRatio - the scan width / 120 (60 degrees = 0.5, 120 degrees = 1)
--   RadarScanAngle  - where the middle of the scan zone points, degrees. 0 = straight ahead, - = left, + = right.
--                     (always 0 at 120 degrees wide, the zone can never go past 60 degrees either way)
-- ============================================================

local ACMmode = get_param_handle("ACMmode")
local RadarWidthRatio = get_param_handle("RadarWidthRatio")
local RadarScanAngle = get_param_handle("RadarScanAngle")

-- width / height = how big the scan box is (total degrees).
-- azOffset / elOffset = where the MIDDLE of the box points, in degrees from straight ahead (azimuth + is right, elevation + is up).
-- pitchStab / bankStab = true keeps the box level with the horizon, false fixes it to the aircraft.
local acmBoxes = {
	[1] = {width = 10,  height = 60, azOffset = 0, elOffset = 30, pitchStab = false, bankStab = false}, -- vertical scan
	[2] = {width = 120, height = 10, azOffset = 0, elOffset = 0,  pitchStab = false, bankStab = false}, -- horizontal scan
	[3] = {width = 28,  height = 20, azOffset = 0, elOffset = -5, pitchStab = false, bankStab = false}  -- HUD scan
}

-- ACM HMD mode: the HUD scan mode while the HMD is visible. A small box that follows where your head points.
-- width / height = size of the box (total degrees)
-- azDegPerUnit / elDegPerUnit = how many degrees one unit of horizontalViewHMD / verticalViewHMD is (guess, tune in game)
-- azSign / elSign = flip to -1 if the box moves the wrong way when you turn your head (az: + is right, el: + is up)
-- on = used by the script, don't change
local hmdBox = {width = 5, height = 5, azDegPerUnit = 60, elDegPerUnit = 60, azSign = 1, elSign = 1, on = false}

local acmKeySettleSeconds = 0.1   -- how long after an S2 key to wait for ACMmode to change before calling it "the same mode again"
local acmLockGraceSeconds = 1.0   -- how long after an ACM lock before "back in search" counts as the lock being lost

local appliedMode = 0
local bvrWidthIndex = #bvrWidthSteps
for i, w in ipairs(bvrWidthSteps) do
	if w == bvrStartWidth then
		bvrWidthIndex = i
	end
end
local bvrCentre = 0                  -- degrees, the BVR scan zone's own centre
local shownWidth = bvrWidthSteps[bvrWidthIndex]
local shownCentre = 0
local savedElevation = 0             -- BVR elevation, remembered while an ACM mode is on
local savedElVolume = math.rad(elSettings[1]) * 2
local acmInitialized = false
local sttActive = false                  -- true while the scan zone elevation is being driven by the STT target
local sttSavedElevation = 0              -- scan zone elevation and height from before STT, put back when it ends
local sttSavedElVolume = 0
local acmKeyTimer = 0
local acmChangedSinceKey = true
local acmLockPending = false
local acmLocked = false
local acmLockAge = 0
local lockAttemptTimer = 0
local unlockStage = 0                -- 0 = not unlocking, 1 = lock finish, 2 = unlock command, 3 = power cycle
local unlockTimer = 0
local powerBackTimer = 0

local function clamp(x, lo, hi)
	return math.max(lo, math.min(hi, x))
end

-- The radar can only turn 60 degrees either way, so a zone W wide can't have its middle further than 60 - W/2 from straight ahead
local function maxCentre(width)
	return math.max(0, scanAzimuthAngle - width / 2)
end

local function rawInScope(c)
	local scale = RDRFullRange:get()

	return (not hideBeyondScopeRange) or scale <= 0 or (c.RANGE:get() * M_TO_NMI <= scale * radar.ppi.topF)
end

local function setStabilization(pitch, bank)
	radar.RADAR_PITCH_STABILIZATION:set(pitch and 1 or 0)
	radar.RADAR_BANK_STABILIZATION:set(bank and 1 or 0)
	radar.RADAR_PITCH_BANK_STABILIZATION:set((pitch and bank) and 1 or 0)
end

-- writes the scan zone for the mode that is on
local function applyScanZone()
	local box = acmBoxes[appliedMode]

	if box then
		local width = math.min(box.width, scanAzimuthAngle * 2)
		local centre = clamp(box.azOffset, -maxCentre(width), maxCentre(width))
		local height = math.min(box.height, scanElevationAngle * 2)
		local elLimit = scanElevationAngle - height / 2
		local elCentre = clamp(box.elOffset, -elLimit, elLimit)

		radar.SCAN_ZONE_VOLUME_AZIMUTH:set(math.rad(width))
		radar.SCAN_ZONE_ORIGIN_AZIMUTH:set(math.rad(centre) * scanAzSign)
		radar.SCAN_ZONE_VOLUME_ELEVATION:set(math.rad(height))
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(math.rad(elCentre))
		radar.SCAN_VOLUME_CUT_OFF_DISTANCE_MAX:set(acmRangeNM * NMI_TO_M)
		setStabilization(box.pitchStab, box.bankStab)

		ingestMaxRange = acmRangeNM * NMI_TO_M
		shownWidth, shownCentre = width, centre
	else
		local width = bvrWidthSteps[bvrWidthIndex]
		bvrCentre = clamp(bvrCentre, -maxCentre(width), maxCentre(width))

		radar.SCAN_ZONE_VOLUME_AZIMUTH:set(math.rad(width))
		radar.SCAN_ZONE_ORIGIN_AZIMUTH:set(math.rad(bvrCentre) * scanAzSign)
		radar.SCAN_VOLUME_CUT_OFF_DISTANCE_MAX:set(3.4e38)
		setStabilization(true, true)

		ingestMaxRange = math.huge
		shownWidth, shownCentre = width, bvrCentre
	end
end

-- everything the radar has found goes to zero: tracks, priority targets and the raw contacts
local rawClearNames = {"TIME", "AZIMUTH", "ELEVATION", "RANGE", "VX", "VY", "VZ", "RCS", "RCS_COEFF", "NOISE"}

local function clearAllContacts()
	for n = 1, MAX_FILTERED do
		if filteredContacts[n].active then
			deactivateTrack(filteredContacts[n])
		end
	end

	for k = 1, MAX_PRIORITY do
		local pt = priorityTargets[k]

		pt.active = false
		pt.trackIndex = 0
		pt.trackGen = 0

		pt.FRESH:set(0)
		pt.isFresh:set(0)
		pt.TIME:set(-1)
		pt.priority:set(0)
		pt.bearing:set(0)
		pt.HUDAz:set(0)
		pt.mach:set(0)
		pt.rangeNM:set(0)
	end

	NumberOfPriorityTargets:set(0)
	snappedContactIndex = nil
	rearmPlots = true
	velFilter.seen = {} -- everything is new again after a clear

	for i = 1, 99 do
		local c = contacts[i]

		for _, name in ipairs(rawClearNames) do
			c[name]:set(0)
		end

		c.NCTR:set("")
		c.isFresh:set(0)
		c.fPrevAz, c.fPrevEl, c.fPrevRange = 0, 0, 0
		c.ownerTrack, c.ownerGen = 0, 0
		c.prevTime = 11
	end
end

-- ------------------------------------------------------------
-- Going back to search. The radar is asked in up to three ways, and each is only tried if the one before didn't
-- put it back in search (RADAR_MODE 1) within unlockStepSeconds:
--   1 - the "lock finish" command (ends a lock attempt that never completed)
--   2 - unlockCommand (drops a lock)
--   3 - switch the radar off and on again
-- ------------------------------------------------------------
local function unlockStep()
	if unlockStage == 1 then
		if priorityLockSendsCommand then
			sendToRadar(priorityLockFinish, 1)
		end
	elseif unlockStage == 2 then
		sendToRadar(unlockCommand, 1)
	elseif unlockStage == 3 then
		simpleRadar:set_power(false)
		powerBackTimer = 0.2
	end

	unlockTimer = unlockStepSeconds
end

local function beginUnlock(stage)
	if unlockStage ~= 0 then
		return -- already on it
	end

	unlockStage = stage
	unlockStep()
end

local function radarIsLocking()
	return radar.RADAR_MODE:get() >= 2
end

-- lock onto a track (ACM): points the TDC at it and starts the lock, the same way S11 does
local function lockOnTrack(ft)
	priorityLockTimer = priorityLockHold
	radar.RADAR_TDC_AZIMUTH:set(STTContact.levelToSearchAz(ft.AZIMUTH:get(), ft.el, get_param_handle("BASE_SENSOR_ROLL"):get()))
	radar.RADAR_TDC_RANGE:set(ft.RANGE:get())

	if priorityLockSendsCommand then
		sendToRadar(priorityLockStart, 1)
	end
end

-- a new mode is on: clear everything, drop any lock, set the scan zone for it
local function applyAcmMode(m)
	local previous = appliedMode

	appliedMode = m
	acmChangedSinceKey = true

	if previous == 0 and m ~= 0 then
		-- leaving BVR: remember where it was pointing
		if sttActive then
			savedElevation, savedElVolume = sttSavedElevation, sttSavedElVolume
		else
			savedElevation = radar.SCAN_ZONE_ORIGIN_ELEVATION:get()
			savedElVolume = radar.SCAN_ZONE_VOLUME_ELEVATION:get()
		end
	elseif m == 0 and previous ~= 0 then
		-- back to BVR: put it back
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(savedElevation)
		radar.SCAN_ZONE_VOLUME_ELEVATION:set(savedElVolume)
	end

	clearAllContacts()

	if radarIsLocking() then
		beginUnlock(radar.RADAR_MODE:get() == 2 and 1 or 2)
	end

	acmLocked = false
	acmLockAge = 0
	acmLockPending = (m ~= 0) and acmAutoLock

	applyScanZone()
end

-- the same ACM mode pressed again: drop the lock and search again
local function restartSearch()
	clearAllContacts()

	if radarIsLocking() then
		beginUnlock(radar.RADAR_MODE:get() == 2 and 1 or 2)
	end

	acmLocked = false
	acmLockAge = 0
	acmLockPending = acmAutoLock
end

-- ---- keys (BVR only for the width and elevation) ----
local function stepScanWidth()
	if appliedMode ~= 0 then
		return
	end

	bvrWidthIndex = bvrWidthIndex % #bvrWidthSteps + 1
	applyScanZone()
end

local function moveScanElevation(direction)
	if appliedMode ~= 0 or radar.RADAR_MODE:get() == 3 then
		return -- not in the ACM modes, and not in STT (the zone follows the target there)
	end

	local limit = scanElevationAngle - math.deg(radar.SCAN_ZONE_VOLUME_ELEVATION:get()) / 2
	local now = math.deg(radar.SCAN_ZONE_ORIGIN_ELEVATION:get())

	radar.SCAN_ZONE_ORIGIN_ELEVATION:set(math.rad(clamp(now + direction * elevationStep, -limit, limit)))
end

-- Vertical / horizontal / HUD key: the mode itself comes from ACMmode. If ACMmode hasn't changed a moment
-- after the key, it was the mode that is already on, so the search restarts.
local function acmKeyPressed()
	acmKeyTimer = acmKeySettleSeconds
	acmChangedSinceKey = false
end

-- BVR: a narrow scan zone follows the cursor
local function updateScanFollow()
	if appliedMode ~= 0 then
		return
	end

	local width = bvrWidthSteps[bvrWidthIndex]
	local half = width / 2
	local limit = maxCentre(width)
	local c = bvrCentre

	if limit <= 0 then
		c = 0 -- full width: straight ahead
	else
		local ca = math.deg((getCursorTarget()))

		-- only moves when the cursor gets within scanFollowMargin of the edge
		c = clamp(c, ca + scanFollowMargin - half, ca - scanFollowMargin + half)

		c = clamp(c, -limit, limit)
	end

	if c ~= bvrCentre then
		bvrCentre = c
		radar.SCAN_ZONE_ORIGIN_AZIMUTH:set(math.rad(c) * scanAzSign)
	end

	shownWidth, shownCentre = width, bvrCentre
end

local function updateAcm(dt)
	if not acmInitialized then
		acmInitialized = true
		applyScanZone()
	end

	-- the mode changed (ACMmode is set elsewhere)
	local m = math.floor(ACMmode:get() + 0.5)
	if m ~= appliedMode and (m == 0 or acmBoxes[m]) then
		applyAcmMode(m)
	end

	-- a vertical/horizontal/HUD key was pressed and the mode didn't change: same mode again
	if acmKeyTimer > 0 then
		acmKeyTimer = acmKeyTimer - dt

		if acmKeyTimer <= 0 and not acmChangedSinceKey and appliedMode ~= 0 then
			restartSearch()
		end
	end

	-- lock safety: "attempting lock" for too long goes back to search
	local mode = radar.RADAR_MODE:get()

	if unlockStage > 0 then
		lockAttemptTimer = 0

		if powerBackTimer > 0 then
			powerBackTimer = powerBackTimer - dt

			if powerBackTimer <= 0 then
				simpleRadar:set_power(true)
				applyScanZone()
				unlockStage = 0
			end
		elseif mode == 1 then
			unlockStage = 0
		else
			unlockTimer = unlockTimer - dt

			if unlockTimer <= 0 then
				if unlockStage == 1 then
					unlockStage = 2
					unlockStep()
				elseif unlockStage == 2 and unlockMayPowerCycle then
					unlockStage = 3
					unlockStep()
				else
					unlockStage = 0 -- nothing worked, it tries again if it's still stuck
				end
			end
		end
	elseif mode == 2 then
		lockAttemptTimer = lockAttemptTimer + dt

		if lockAttemptTimer > lockTimeoutSeconds then
			lockAttemptTimer = 0
			beginUnlock(1)
		end
	else
		lockAttemptTimer = 0
	end

	-- ACM: lock the first target seen
	if appliedMode ~= 0 and acmAutoLock then
		if acmLockPending and mode == 1 and unlockStage == 0 then
			local first = nil

			for n = 1, MAX_FILTERED do
				local ft = filteredContacts[n]

				if ft.active and (first == nil or ft.spawnClock < first.spawnClock) then
					first = ft
				end
			end

			if first then
				lockOnTrack(first)
				acmLockPending = false
				acmLocked = true
				acmLockAge = 0
			end
		end

		if acmLocked then
			acmLockAge = acmLockAge + dt

			if mode == 1 and unlockStage == 0 and acmLockAge > acmLockGraceSeconds then
				acmLocked = false      -- the lock was lost, so look for the first target again
				acmLockPending = true
			end
		end
	end

	-- STT: the scan zone is +-sttScanHalfHeight around the STT target's elevation
	if mode == 3 then
		local originEl = radar.SCAN_ZONE_ORIGIN_ELEVATION:get()

		if not sttActive then
			sttActive = true
			sttSavedElevation = originEl
			sttSavedElVolume = radar.SCAN_ZONE_VOLUME_ELEVATION:get()
		end

		-- Convert the STT target elevation from the radar/aircraft reference frame
		-- into a horizon-relative angle, using the current roll and sensor pitch.
		-- This matches the conversion used by the altitude-scope target calculation below.
		local targetEl = STTContact.horizonEl() + get_param_handle("BASE_SENSOR_PITCH"):get() -- el is measured from the nose, so add pitch to get the angle from the horizon
		if sttElevationIsRelative then
			targetEl = targetEl + originEl
		end

		local sttHeight = math.min(sttScanHalfHeight * 2, scanElevationAngle * 2)
		local sttLimit = scanElevationAngle - sttHeight / 2

		radar.SCAN_ZONE_VOLUME_ELEVATION:set(math.rad(sttHeight))
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(math.rad(clamp(math.deg(targetEl), -sttLimit, sttLimit)))
	elseif sttActive then
		sttActive = false

		if appliedMode == 0 then
			radar.SCAN_ZONE_ORIGIN_ELEVATION:set(sttSavedElevation)
			radar.SCAN_ZONE_VOLUME_ELEVATION:set(sttSavedElVolume)
		else
			applyScanZone() -- the ACM box sets its own elevation
		end
	end

	-- ACM HMD mode: the HUD scan mode with the HMD visible (not while locked in STT). The scan box follows the head.
	local hudHmdMode = 0
	if appliedMode == 3 then
		hudHmdMode = (get_param_handle("HMDBrightness"):get() > 0) and 2 or 1
	end

	if hudHmdMode == 2 and mode ~= 3 then
		hmdBox.on = true

		local width = math.min(hmdBox.width, scanAzimuthAngle * 2)
		local height = math.min(hmdBox.height, scanElevationAngle * 2)
		local headAz = get_param_handle("horizontalViewHMD"):get() * hmdBox.azDegPerUnit * hmdBox.azSign
		local headEl = get_param_handle("verticalViewHMD"):get() * hmdBox.elDegPerUnit * hmdBox.elSign
		local centre = clamp(headAz, -maxCentre(width), maxCentre(width))
		local elLimit = scanElevationAngle - height / 2

		radar.SCAN_ZONE_VOLUME_AZIMUTH:set(math.rad(width))
		radar.SCAN_ZONE_ORIGIN_AZIMUTH:set(math.rad(centre) * scanAzSign)
		radar.SCAN_ZONE_VOLUME_ELEVATION:set(math.rad(height))
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(math.rad(clamp(headEl, -elLimit, elLimit)))

		shownWidth, shownCentre = width, centre
	elseif hmdBox.on then
		hmdBox.on = false
		if mode ~= 3 then
			applyScanZone() -- back to the normal HUD scan box
		end
	end

	updateScanFollow()

	if mode == 3 then
		-- STT: the display shows the STT scan width, centred on the target
		local sttCentre = math.deg(STTContact.stabAz())
		if sttCentre > 180 then
			sttCentre = sttCentre - 360
		end
		shownWidth = sttScanWidth
		shownCentre = clamp(sttCentre, -maxCentre(sttScanWidth), maxCentre(sttScanWidth))
	end

	RadarWidthRatio:set(shownWidth / 120)
	RadarScanAngle:set(shownCentre)

	-- the two edges of the scan zone, degrees (- left, + right), same as RadarScanAngle.
	-- straight ahead with a 30 degree zone: left = -15, right = 15
	get_param_handle("RadarScanLeftAngle"):set(shownCentre - shownWidth / 2)
	get_param_handle("RadarScanRightAngle"):set(shownCentre + shownWidth / 2)

	-- ACMHudHmdMode: 0 = not in the ACM HUD mode, 1 = ACM HUD mode, 2 = ACM HMD mode (the HUD mode while the HMD is visible)
	-- (no new local variable on purpose, the script is close to Lua's limit)
	get_param_handle("ACMHudHmdMode"):set(hudHmdMode)
end


-- STT: bearing, heading, speed, mach and the rest, worked out the same way as the priority targets.
-- The target's position is put into world coordinates from the STT az/el/range, and its speed and heading are measured
-- from where it was over the last few seconds (velFilter, same as the tracks). If the STT target is one of the
-- tracks, its measured speed is used to start with. (stored on STTContact so it doesn't use up local variables)
STTContact.derive = function()
	if radar.RADAR_MODE:get() ~= 3 then
		if STTContact.hasTrack then
			STTContact.hasTrack = false

			for _, name in ipairs({"bearing", "HUDAz", "rangeNM", "mach", "horVel", "heading", "altScpX", "altScpY", "altScpVelX", "altScpVelY"}) do
				get_param_handle(STTContactSTR .. name):set(0)
			end
		end

		return
	end

	local az = STTContact.stabAz()
	local el = STTContact.horizonEl() + get_param_handle("BASE_SENSOR_PITCH"):get() -- from the horizon, roll removed
	local rng = STTContact.RANGE:get()
	local hdg = baseData.getHeading() * hdgSign

	-- world position: the raw STT angles through the same body -> level conversion the tracks use
	local lAz, lEl = STTContact.bodyToLevel(STTContact.AZIMUTH:get(), STTContact.ELEVATION:get(),
		get_param_handle("BASE_SENSOR_ROLL"):get(), baseData.getPitch())
	local wx, wz = relativeToWorld(lAz, lEl, rng, filterSelfX, filterSelfZ, hdg)
	local wy = STTContact.altitude:get() / M_TO_NMI -- metres, from the horizon corrected altitude

	if not STTContact.hasTrack then
		STTContact.hasTrack = true
		STTContact.vx, STTContact.vy, STTContact.vz, STTContact.velInit = 0, 0, 0, false
		STTContact.hist = {}
		STTContact.abInit = false

		-- start from the speed of the track it was locked from, if there is one
		local best, bestDist = nil, gateDistanceMeters

		for n = 1, MAX_FILTERED do
			local ft = filteredContacts[n]

			if ft.active and ft.velInit then
				local d = distanceToTrack(ft, wx, wz)

				if d < bestDist then
					best, bestDist = ft, d
				end
			end
		end

		if best then
			STTContact.vx, STTContact.vy, STTContact.vz, STTContact.velInit = best.vx, best.vy, best.vz, true
		end
	end

	-- Only NEW STT data is fed in. If the radar gives the same az/el/range for a few frames while you keep moving, your own
	-- movement would look like the target moving, and the speed would come out too high.
	if STTContact.pAz ~= az or STTContact.pEl ~= el or STTContact.pRng ~= rng then
		STTContact.pAz, STTContact.pEl, STTContact.pRng = az, el, rng
		velFilter.feed(STTContact, velFilter.sttWindow, filterClock, wx, wy, wz)
	end

	local vx, vy, vz = STTContact.vx, STTContact.vy, STTContact.vz
	local horSpeed = math.sqrt(vx * vx + vz * vz)
	local speed = math.sqrt(horSpeed * horSpeed + vy * vy)
	local trueHdg = math.atan2(vz, vx)

	STTContact.horSpeedMS = horSpeed -- read by update() for RDVelvec
	STTContact.worldX, STTContact.worldZ = wx, wz -- copied to priority 1 while in STT

	-- altitude scope: height from your barometric altitude and the horizon-referenced elevation, so it shares a reference with you
	radar.altScpOut(STTContact, wx, baseData.getBarometricAltitude() + math.sin(el) * rng, wz, STTContact.vx, STTContact.vy, STTContact.vz,
		filterSelfX, baseData.getBarometricAltitude(), filterSelfZ)

	-- same as applyTrackMotion
	get_param_handle(STTContactSTR .. "horVel"):set(horSpeed * MS_TO_KTS)
	STTContact.vel:set(speed * MS_TO_KTS)
	get_param_handle(STTContactSTR .. "heading"):set(math.deg(trueHdg % TWOPI))
	STTContact.relHdg:set((trueHdg - hdg) % TWOPI)

	-- same as updatePriorityTargets
	get_param_handle(STTContactSTR .. "bearing"):set((get_param_handle("HEADING"):get() + math.deg(az)) % 360)
	get_param_handle(STTContactSTR .. "HUDAz"):set((az + math.pi) % TWOPI - math.pi)
	get_param_handle(STTContactSTR .. "rangeNM"):set(math.floor(rng * M_TO_NMI + 0.5))

	local altM = math.max(0, math.min(20000, STTContact.alt:get() / M_TO_FT))
	local temp = (altM <= 11000) and (288.15 - 0.0065 * altM) or 216.65
	get_param_handle(STTContactSTR .. "mach"):set(math.floor(speed / math.sqrt(1.4 * 287.05 * temp) * 100 + 0.5))

	if velFilter.debug then
		STTContact.dbgT = (STTContact.dbgT or 0) - updateTimeStep

		if STTContact.dbgT <= 0 then
			STTContact.dbgT = 1
			print_message_to_user(string.format("STT: horizontal %.0f kts, vertical %.0f kts, mach x100 %d, %d samples, alt %.0f m",
				horSpeed * MS_TO_KTS, vy * MS_TO_KTS, math.floor(speed / math.sqrt(1.4 * 287.05 * temp) * 100 + 0.5), #(STTContact.hist or {}), altM))
		end
	end
end


-- PPI scope outputs that don't belong to a track: the cursor and the STT target (the tracks get theirs in processContact /
-- applyTrackMotion, and the priority targets copy them). Called from update() after STTContact.derive().
radar.ppiUpdate = function()
	local p = radar.ppi
	local fullRange = RDRFullRange:get()

	-- The cursor is kept in B-scope screen units, so turn it back into azimuth and range first (the inverse of computeBscopePos)
	local cursorAz = (Cursor_X:get() / scopeHalfExtent) * (perfomance.scan_volume_azimuth / 2)
	local cursorF = Cursor_Y:get() * bscopeYDivisor / (scopeHalfExtent * 2) -- range as a fraction of the full range

	p.curX:set(clamp(cursorF * math.sin(cursorAz), -p.xLimit, p.xLimit))
	p.curY:set(cursorF * math.cos(cursorAz))

	if radar.RADAR_MODE:get() == 3 and fullRange > 0 then
		-- same az / range the B-scope uses for the STT target (roll removed)
		local f = STTContact.RANGE:get() * M_TO_NMI / fullRange
		local az = STTContact.stabAz()

		p.sttX:set(clamp(f * math.sin(az), -p.xLimit, p.xLimit))
		p.sttY:set(f * math.cos(az))
		p.sttVel:set((STTContact.horSpeedMS or 0) * 30 / (fullRange * NMI_TO_M))
	end
end


function update()

	STTContact.altnmi:set(STTContact.alt:get() * M_TO_NMI)
	STTContact.RANGEnmi:set(STTContact.RANGE:get() * M_TO_NMI)
	STTContact.azimuthdegrees:set(math.deg(STTContact.AZIMUTH:get()) % 360)
	local newEL = STTContact.horizonEl()

	get_param_handle("STT_RDX_Clamped"):set(math.min(math.max(STTContact.RDX:get(), -0.7825), 0.7825))

	if get_param_handle("HEADING"):get() > 180 then
		get_param_handle("HEADING180"):set(get_param_handle("HEADING"):get() - 360)
	else
		get_param_handle("HEADING180"):set(get_param_handle("HEADING"):get())
	end
	get_param_handle("HEADINGoffset"):set(get_param_handle("HEADING"):get() + 360)

	STTContact.altitude:set(
		(get_param_handle("GPSalt"):get()*FT_TO_NMI) + 
		(STTContact.RANGEnmi:get() * math.sin(newEL + get_param_handle("BASE_SENSOR_PITCH"):get())
			)
		)



	-- (also runs in PPI / B-scope mode, so the cursor and the snapping work on both scopes)
	if get_param_handle("RDRScopeMode"):get() == 1 or radarScopeMode:get() == 1 or radarScopeMode:get() == 2 then
		local cx, cy = cursorX, cursorY



		-- Check if we should release an existing snap
		if snappedContactIndex then
			local sc = contacts[snappedContactIndex]
			if sc.TIME:get() <= 0 or sc.isFresh:get() ~= 1 then
				snappedContactIndex = nil -- contact lost or flagged as a duplicate — release
			else
				local dx = cx - sc.BSX:get()
				local dy = cy - sc.BSY:get()
				if math.sqrt(dx * dx + dy * dy) > snapGate then
				snappedContactIndex = nil -- slewed far enough away — release
				end
			end
		end

		-- If not currently snapped, check whether the cursor is now close enough to grab one
		if not snappedContactIndex then
			local bestDist = snapGate
			for i = 1, 99 do
				local c = contacts[i]
				if c.TIME:get() > 0 and c.isFresh:get() == 1 and rawInScope(c) then
					local dx = cx - c.BSX:get()
					local dy = cy - c.BSY:get()
					local dist = math.sqrt(dx * dx + dy * dy)
					if dist < bestDist then
						bestDist = dist
						snappedContactIndex = i
					end
				end
			end
		end

		-- Output: snapped position if locked on, otherwise the free TDC position
		if snappedContactIndex then
			local sc = contacts[snappedContactIndex]
			cx = sc.BSX:get()
			cy = sc.BSY:get()
		end

		SnappedContactNum:set(snappedContactIndex or -1)

		Cursor_X:set(cx)
		get_param_handle("Cursor_X_Clamped"):set(math.min(math.max(cx, -0.7825), 0.7825))
		Cursor_Y:set(cy)
	end

	if tdcFollowsCursor then
		moveTDCToCursor()
	end


	updateBaseData()


	--------------------
	-- Altitude scope --
	--------------------

	-- Elevation limits
	distFromTop = 60000 - selfAltFt

	elLimUpper = Math.cot(math.pi / 3 + selfPitch)
	if elLimUpper < 0 and selfPitch < 0 then
		RDRElLimUpperX:set(math.abs((elLimUpper * distFromTop * elLimMult) / RDRFullRange:get()))
		RDRElLimUpperY:set(-selfAltFt)
	else
		RDRElLimUpperX:set((elLimUpper * distFromTop * elLimMult) / RDRFullRange:get())
		RDRElLimUpperY:set(distFromTop)
	end

	elLimLower = Math.cot(math.pi / 3 - selfPitch)
	if elLimLower < 0 and selfPitch > 0 then
		RDRElLimLowerX:set(math.abs((elLimLower * selfAltFt * elLimMult) / RDRFullRange:get()))
		RDRElLimLowerY:set(distFromTop)
	else
		RDRElLimLowerX:set((elLimLower * selfAltFt * elLimMult) / RDRFullRange:get())
		RDRElLimLowerY:set(-selfAltFt)
	end

	-- Altitude-scope scan triangle. All calculations are inlined to avoid adding
	-- local variables to the already large update() function / main chunk.
	-- RDRFullRange is in NM; the altitude plot spans 60,000 ft vertically.
	-- Positive elevation produces an upward screen rotation; negative is downward.
	get_param_handle("ALT_SCOPE_SCAN_ORIGIN_ELEVATION"):set(
		math.atan2(
			math.tan(radar.SCAN_ZONE_ORIGIN_ELEVATION:get()) *
			(2 * math.max(RDRFullRange:get(), 0.001) / (60000 * FT_TO_NMI)),
			1
		)
	)
	get_param_handle("ALT_SCOPE_SCAN_VOLUME_ELEVATION"):set(math.max(0,
		math.atan2(
			math.tan(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() + radar.SCAN_ZONE_VOLUME_ELEVATION:get() / 2) *
			(2 * math.max(RDRFullRange:get(), 0.001) / (60000 * FT_TO_NMI)),
			1
		) - math.atan2(
			math.tan(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() - radar.SCAN_ZONE_VOLUME_ELEVATION:get() / 2) *
			(2 * math.max(RDRFullRange:get(), 0.001) / (60000 * FT_TO_NMI)),
			1
		)
	))
	-- Physical half-angle used only to select which altitude-scope triangle is visible.
	-- The drawing code's 2.5/5/10 degree checks are half-angles; the radar parameter
	-- stores the full scan-zone height, so divide it by two.
	get_param_handle("ALT_SCOPE_PHYSICAL_SCAN_HALF_ANGLE"):set(
		radar.SCAN_ZONE_VOLUME_ELEVATION:get() / 2
	)

	-- TDCElUpper:set(((baseData.getBarometricAltitude() + math.tan(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() + (perfomance.scan_volume_elevation / 2)) * radar.RADAR_TDC_RANGE:get())) * M_TO_FT)
	-- TDCElLower:set(((baseData.getBarometricAltitude() + math.tan(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() - (perfomance.scan_volume_elevation / 2)) * radar.RADAR_TDC_RANGE:get())) * M_TO_FT)

	-- get_param_handle("TDC_rng"):set(radar.RADAR_TDC_RANGE:get() * .000539956803)

	if radar.RADAR_MODE:get() == 1 then
		local relPositions = {}

		for i = 1, 99 do
			local contact = contacts[i]
			local rawAz = contact.AZIMUTH:get()
			local rawEl = contact.ELEVATION:get()
			local rawRange = contact.RANGE:get()
			local rawTime = contact.TIME:get()

			local horDist = math.cos(rawEl) * rawRange
			local relX = math.sin(rawAz) * horDist
			local relZ = math.cos(rawAz) * horDist
			local relY = math.sin(rawEl) * rawRange

			relPositions[i] = {x = relX, y = relY, z = relZ, active = rawTime > 0}
		end

		local dupDistanceMeters = 2

		for i = 1, 99 do
			local isDup = false

			if relPositions[i].active then
				for j = i + 1, 99 do
					if relPositions[j].active then
						local dx = relPositions[i].x - relPositions[j].x
						local dy = relPositions[i].y - relPositions[j].y
						local dz = relPositions[i].z - relPositions[j].z
						local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

						if dist < dupDistanceMeters then
							isDup = true
							break
						end
					end
				end
			end

			contacts[i].isFresh:set((isDup or contacts[i].TIME:get() > 2 or contacts[i].TIME:get() == -1) and 0 or 1)
		end


		for i = 1, 99 do
			local contact = contacts[i]

			processContact(
				contact, contact.AZIMUTH:get(), contact.ELEVATION:get(), contact.RANGE:get(),
				contact.TIME:get(), contact.VX:get(), contact.VY:get(), contact.VZ:get()
			)
		end
	elseif radar.RADAR_MODE:get() == 3 then
		local contact = STTContact

		local rawAz    = STTContact.stabAz()
		local rawEl    = STTContact.horizonEl()
		-- local rawFriend   = contact.FRIENDLY:get()
		local rawRange = contact.RANGE:get()



		local bsAzLimit = perfomance.scan_volume_azimuth / 2

		local bsMaxRange = RDRFullRange:get()

		local bx, by = computeBscopePos(rawAz, rawRange * M_TO_NMI)

		-- the B-scope position was worked out but never written, so the STT target sat at 0,0
		contact.BSX:set(bx)
		contact.BSY:set(by)

		local ownHdg = baseData.getHeading()
		-- local selfX, selfY, selfZ = baseData.getSelfCoordinates()

		local horVel, horVelKts, displayZoom, alt, u_hat, v_xz, v_hy, corrEl -- , deltaCX, deltaCZ, contactX, contactZ, dx, dz

		-- horVel was never given a value here (nil * 30 crashed update() every frame in STT).
		-- derive() measures the STT target's horizontal speed (m/s) and keeps it in STTContact.horSpeedMS.
		horVel = STTContact.horSpeedMS or 0

		-- horizon elevation, same roll handling as the scan zone and the altitude
		corrEl = STTContact.horizonEl()

		-- TEMPORARY while finding out what RADAR_STT_ELEVATION is measured from. Change STTContact.hudElMode:
		--   1 = el - pitch          (el is measured from the horizon)
		--   2 = el                  (el is measured from the nose)
		--   3 = el + origin - pitch (el is measured from the antenna, antenna is on the horizon)
		--   4 = el + origin         (el is measured from the antenna, antenna is on the nose)
		local hudElOrigin = radar.SCAN_ZONE_ORIGIN_ELEVATION:get()
		local hudElPitch = baseData.getPitch()
		local hudElMode = STTContact.hudElMode or 1

		if hudElMode == 2 then
			contact.HUDEl:set(corrEl)
		elseif hudElMode == 3 then
			contact.HUDEl:set(corrEl + hudElOrigin - hudElPitch)
		elseif hudElMode == 4 then
			contact.HUDEl:set(corrEl + hudElOrigin)
		else
			contact.HUDEl:set(corrEl - hudElPitch)
		end

		if STTContact.hudDebug then
			STTContact.dbgHT = (STTContact.dbgHT or 0) - updateTimeStep

			if STTContact.dbgHT <= 0 then
				STTContact.dbgHT = 0.5
				print_message_to_user(string.format(
					"STT HUD (deg): az %.2f  el %.2f  (roll removed: az %.2f  el %.2f)  origin %.2f  pitch %.2f  sensorPitch %.2f  roll %.2f  ->  HUDEl %.2f  HUDAz %.2f  (mode %d)",
					math.deg(contact.AZIMUTH:get()), math.deg(contact.ELEVATION:get()), math.deg(rawAz), math.deg(rawEl), math.deg(hudElOrigin), math.deg(hudElPitch),
					math.deg(get_param_handle("BASE_SENSOR_PITCH"):get()), math.deg(get_param_handle("BASE_SENSOR_ROLL"):get()),
					math.deg(contact.HUDEl:get()), math.deg(get_param_handle(STTContactSTR .. "HUDAz"):get()), hudElMode))
			end
		end

		-- horVel = math.sqrt(rawVX^2 + rawVZ^2)
		-- horVelKts = horVel * MS_TO_KTS
		-- contact.horVel:set(horVelKts)


		-- contact.vel:set(math.sqrt(horVelKts^2 + (rawVY * MS_TO_KTS)^2))

		--local relHdgVal = TWOPI - (math.atan2(rawVX, rawVZ) + HALFPI) - ownHdg
		-- contact.relHdg:set(relHdgVal)

		-- Predicted-heading line for the B-scope
		local predictSeconds = 20 -- how far ahead to project

		local relX = math.sin(rawAz) * rawRange
		local relZ = math.cos(rawAz) * rawRange

		-- local velRelX = horVel * math.sin(relHdgVal)
		-- local velRelZ = horVel * math.cos(relHdgVal)

		-- local predRelX = relX + velRelX * predictSeconds
		-- local predRelZ = relZ + velRelZ * predictSeconds

		-- local predRange = math.sqrt(predRelX^2 + predRelZ^2)
		-- local predAz = math.atan2(predRelX, predRelZ)

		-- local bx2, by2 = computeBscopePos(predAz, predRange * M_TO_NMI)

		-- contact.BSHdg:set(math.atan2(-(bx2 - bx), by2 - by))

		-- deltaCX = math.cos(rawAz + math.pi / 2) * rawRange
		-- contactX = selfX - deltaCX
		-- deltaCZ = math.sin(rawAz + math.pi / 2) * rawRange
		-- contactZ = selfZ - deltaCZ
		-- dx = math.cos(ownHdg) * -deltaCZ - math.sin(ownHdg) * deltaCX
		-- dz = math.cos(ownHdg) * deltaCX + math.sin(ownHdg) * deltaCZ



		if radarScopeMode:get() == 1 then
			displayZoom = CDScale:get() * RDMult

			contact.RDX:set((math.cos(-rawAz + HALFPI) * rawRange) / displayZoom)
			contact.RDY:set((math.sin(-rawAz + HALFPI) * rawRange) / displayZoom)

			contact.RDVelvec:set((horVel * 30) / displayZoom)
		elseif radarScopeMode:get() == 2 then
			displayZoom = CDScale:get()
			-- local bx, by = computeBscopePos(rawAz, rawRange * M_TO_NMI)
			local bx, by = computeBscopePos(rawAz, rawRange * M_TO_NMI) -- TODO: Fix so this uses the cursorGain stuff
			contact.RDX:set(bx)
			contact.RDY:set(by)

			--[[
				local deltaAz = rawAz - contact.prevAz
				local angularVelocity

				if deltaAz ~= 0 then
					-- printButBetter("a", "RC" .. i)
					contact.prevAz = rawAz
					
					angularVelocity = deltaAz / updateTimeStep --[rad/s]
					contact.prevAzVel = angularVelocity
				else
					-- printButBetter("b", "RC" .. i)
					angularVelocity = contact.prevAzVel
				end
				
				--(math.sqrt(angularVelocity^2 + (rawVZ * M_TO_NMI)^2) * 30) / displayZoom
			--]]

			-- local RdVelvecY = (rawVZ * M_TO_NMI * 30) / displayZoom

			-- contact.RDVelvecX:set(Math.cot(contact.BSHdg:get() + math.rad(90)) * RdVelvecY) -- TODO: Fix and use the commented code above, this is flawed because the value blows up at some angles. (OLD: math.rad(angularVelocity) * 30)
			-- contact.RDVelvecY:set(RdVelvecY)
			-- contact.RDVelvec:set(math.sqrt(contact.RDVelvecX:get()^2 + contact.RDVelvecY:get()^2)) -- [math.sqrt(deg^2 + nmi^2)/s]
		end

		contact.selfAltFt = baseData.getBarometricAltitude()
		alt = (contact.selfAltFt + math.sin(corrEl) * rawRange) * M_TO_FT -- Flawed because there's no exact pos of the contact
		contact.alt:set(alt)
		contact.altK:set(alt / 1000)


		contact.altScpRange:set((rawRange * M_TO_NMI) / CDScale:get())
		u_hat = {
			x = math.cos(ownHdg),
			y = math.sin(ownHdg)
		}
	end

	updateFilteredContacts()
	STTContact.derive()
	radar.ppiUpdate()
	updatePriorityTargets(updateTimeStep)
	updateAcm(updateTimeStep)
end

function SetCommand(command, value)
	-- print_message_to_user(string.format("RDR SC: C: %i   V: %.8f", command, value))

	-- Priority targets (only the press counts, not the release)
	if command == keys.S5StageOne then
		givePriority()
	elseif command == keys.S5StageTwo then
		takePriority()
	elseif command == keys.S1PriorityStep then
		stepPriority()
	elseif command == keys.S11Lock then
		if appliedMode ~= 0 then
			-- S11 does nothing in the ACM modes
		elseif lock == 0 then
			pressPriorityLock()
		else
			releasePriorityLock()
			lock = 0
		end
	elseif command == keys.S8RadarWidth then
		stepScanWidth()
	elseif command == keys.S3RadarElevationUp then
		moveScanElevation(1)
	elseif command == keys.S3RadarElevationDown then
		moveScanElevation(-1)
	elseif command == keys.S2DogfightUp or command == keys.S2DogfightLeft or command == keys.S2DogfightRight then
		acmKeyPressed()

		
	end



	if command == 285 then
		Avionics.initContacts()
		if radar.SCAN_ZONE_VOLUME_ELEVATION:get() < math.rad(elSettings[3]) then
			radar.SCAN_ZONE_VOLUME_ELEVATION:set(radar.SCAN_ZONE_VOLUME_ELEVATION:get() * 2)
		else
			radar.SCAN_ZONE_VOLUME_ELEVATION:set(math.rad(elSettings[1]))
		end
		-- print_message_to_user(math.deg(radar.SCAN_ZONE_VOLUME_ELEVATION:get()))
	end

	---------------------------------------------------------------------

	if command == 141 and value == 0 then
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() + .003)
	elseif command == 142 and value == 0 then
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() - .003)
	end

	if command == 139 and value == 0 then
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() + .003)
	elseif command == 140 and value == 0 then
		radar.SCAN_ZONE_ORIGIN_ELEVATION:set(radar.SCAN_ZONE_ORIGIN_ELEVATION:get() - .003)
	end

	----------------------------------------------------------------------	

	-- The hat and the slew axes move the CURSOR on the screen (not the radar's TDC)
	local moveX, moveY = 0, 0

	if command == 2032 then
		moveY = moveY - value * 10
	end

	if command == 2031 then
		moveX = moveX + value * 10
	end

	if command == 88 then -- Left
		moveX = moveX - cursorStepX
	elseif command == 89 then -- Right
		moveX = moveX + cursorStepX
	end

	if command == 90 then -- Up
		moveY = moveY + cursorStepY
	elseif command == 91 then -- Down
		moveY = moveY - cursorStepY
	end

	if radarScopeMode:get() == 1 then
		-- PPI: straight up / down / left / right on the screen
		if moveX ~= 0 or moveY ~= 0 then
			radar.ppi.moveCursor(moveX, moveY)
		end
	else
		-- B-scope: x is azimuth, y is range
		cursorX = cursorX + moveX
		cursorY = cursorY + moveY
	end

	cursorY = math.max(cursorMinY, math.min(cursorMaxY, cursorY))
	cursorX = math.max(-cursorXLimit, math.min(cursorXLimit, cursorX))

	-- Lock: send the radar's TDC to wherever the cursor is, so it locks what you're looking at
	if lockCommands[command] then
		moveTDCToCursor()
	end
end
