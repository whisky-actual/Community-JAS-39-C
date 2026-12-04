-- =============================
-- ========== RD Base ==========
-- =============================
addRDSimple("Main_RD_Pages", nil, nil, base) -- TODO: Add controllers for EMGY



addRDSimple("Clock_Parent", {.78, 1.335}, nil, "Main_RD_Pages", hcr.rw, nil) -- TODO: Clock should be smaller

local clockSeconds = addRDTextParam(
	nil, {.09}, nil, "Clock_Parent", nil, nil, nil, nil, "SECONDSTIME", nil,
	{"%02.0f"}, strdefs.small
)
local clockComma = addRDText(nil, {.05}, nil, "Clock_Parent", nil, nil, nil, nil, ",", nil, strdefs.small)
copyElement(clockSeconds, {"init_pos", "element_params"}, {{0}, {"MINUTESTIME"}})
copyElement(clockComma, {"init_pos"}, {{-.035 * halfWidth}})
copyElement(clockSeconds, {"init_pos", "element_params"}, {{-.085 * halfWidth}, {"HOURTIME"}})



addRDSimple("CURS_Triangles", nil, nil, "Main_RD_Pages", nil, nil, nil, nil)

local SOIMarkW = .065 / 2
local SOIMarkUpperX = .98075 - SOIMarkW
local SOIMarkUpperY = .97625 * halfHeight / halfWidth
local SOIMarkLowerX = SOIMarkUpperX + .0025
local SOIMarkLowerY = -SOIMarkUpperY + .03775

local SOIMark = addRDMeshPoly(
	nil, {SOIMarkUpperX, SOIMarkUpperY}, {270}, "CURS_Triangles", hcr.rw, nil, nil, nil,
	{{-SOIMarkW, -SOIMarkW}, {-SOIMarkW, SOIMarkW}, {SOIMarkW, SOIMarkW}}, {0, 1, 2}, materials["MFDGreen"]
)
copyElement(SOIMark, {"init_pos", "init_rot"}, {{-SOIMarkUpperX * halfWidth, SOIMarkUpperY * halfWidth}, {0}})
copyElement(SOIMark, {"init_pos", "init_rot"}, {{SOIMarkLowerX * halfWidth, SOIMarkLowerY * halfWidth}, {180}})
copyElement(SOIMark, {"init_pos", "init_rot"}, {{(-SOIMarkLowerX + .008) * halfWidth, (SOIMarkLowerY - .0019) * halfWidth}, {90}})


-- addRDMeshPoly(
-- 	nil, nil, nil, "Main_RD_Pages", hcr.rw, nil, {"Cursor_Y", "Cursor_X"},
-- 	{{ctrl.moveY, 0, 0}, {ctrl.moveX, 1, 0}}, -- TODO: Fix cursor movement gain
-- 	{{-.004, -.07}, {.004, -.07}, {-.004, -.02}, {.004, -.02}, {-.004, .02}, {.004, .02}, {-.004, .07}, {.004, .07}, {-.004, -.004}, {.004, -.004}, {-.004, .004}, {.004, .004}, {-.074, -.004},
-- 		{-.018, -.004}, {-.074, .004}, {-.018, .004}, {.074, .004}, {.018, .004}, {.074, -.004}, {.018, -.004}
-- 	}, {0, 1, 2, 3, 2, 1, 4, 5, 6, 7, 6, 5, 8, 9, 10, 11, 10, 9, 12, 13, 14, 15, 14, 13, 16, 17, 18, 19, 18, 17}, materials["black"]
-- )



local EMGYText = addRDText(nil, SK1, nil, "Main_RD_Pages", nil, nil, nil, nil, "E\nM\nG\nY", align.LC)

addRDTextBox(
	nil, {SK3[1] + TBOffsets.x3, SK3[2] + TBOffsets.y3}, nil, "Main_RD_Pages", nil, nil, nil, nil, nil,
	nil, nil, false, {"primaryMode"}, {{ctrl.compareNum, 0, 1}}, "A/A"
)
addRDTextBox(
	nil, {SK3[1] + TBOffsets.x3, SK3[2]}, nil, "Main_RD_Pages", nil, nil, nil, nil, nil, nil,
	nil, false, {"primaryMode"}, {{ctrl.compareNum, 0, 2}}, "A/S"
)
addRDTextBox(
	nil, {SK3[1] + TBOffsets.x3, SK3[2] - TBOffsets.y3}, nil, "Main_RD_Pages", nil, nil, nil, nil, nil,
	nil, nil, false, {"primaryMode"}, {{ctrl.compareNum, 0, 3}}, "RCE"
)

copyElement(EMGYText, {"init_pos", "value"}, {{SK7[1] * halfWidth, SK7[2] * halfWidth}, "M\nE\nN\nU"})

addRDTextBox(
	nil, {SK6[1] + TBOffsets.x3 - .035, SK6[2]}, nil, "Main_RD_Pages", nil, nil, nil, nil, nil, nil,
	nil, true, nil, nil, "C\nU\nR\nS"
)



-- ==============================
-- ========== RDR Page ==========
-- ==============================
addRDSimple("RDR_Page", nil, nil, "Main_RD_Pages", nil, nil, {"RDPage"}, {{ctrl.compareNum, 0, 1}})



local INITText = copyElement(EMGYText, {"init_pos", "value", "parent_element"}, {{SK2[1] * halfWidth, SK2[2] * halfWidth}, "I\nN\nI\nT", "RDR_Page"})

addRDTextBox(
	nil, {SK4[1] + TBOffsets.x2, SK4[2] + TBOffsets.y4}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, false, {"radarPRF"}, {{ctrl.compareNum, 0, 3}}, "XA"
)
addRDTextBox(
	nil, {SK4[1] + TBOffsets.x2, SK4[2] + TBOffsets.y4I}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, false, {"radarPRF"}, {{ctrl.compareNum, 0, 3}}, "LR"
)
addRDTextBox(
	nil, {SK4[1] + TBOffsets.x2, SK4[2] - TBOffsets.y4I}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, false, {"radarPRF"}, {{ctrl.compareNum, 0, 3}}, "MP"
)
addRDTextBox(
	nil, {SK4[1] + TBOffsets.x2, SK4[2] - TBOffsets.y4}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, false, {"radarPRF"}, {{ctrl.compareNum, 0, 3}}, "LP" -- TODO: Make PRF control
)

copyElement(INITText, {"init_pos", "value"}, {{SK5[1] * halfWidth, SK5[2] * halfWidth}, "H\nR\nE\nS"})

addRDTextBox(
	nil, {SK7[1] + TBOffsets.x2 * 2, SK7[2] + .0275}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, true, nil, nil, "R\nD\nR"
)

copyElement(INITText, {"init_pos", "value"}, {{SK8[1] * halfWidth, SK8[2] * halfWidth}, "SAVE"})

copyElement(INITText, {"init_pos", "value"}, {{SK9[1] * halfWidth, SK9[2] * halfWidth}, "XIMG"})

copyElement(INITText, {"init_pos", "value"}, {{SK10[1] * halfWidth, SK10[2] * halfWidth}, "FREZ"})

copyElement(INITText, {"init_pos", "value"}, {{SK11[1] * halfWidth, SK11[2] * halfWidth}, "ID"})

copyElement(INITText, {"init_pos", "value"}, {{SK12[1] * halfWidth, SK12[2] * halfWidth}, "CORR"})

addRDTextBox(
	nil, {SK14[1] + .015, SK14[2]}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, true, {"radarScopeMode"}, {{ctrl.compareNum, 0, 2}}, "B\nS\nC\nP"
)
addRDTextBox(
	nil, {SK14[1] - TBOffsets.x2, SK14[2] + .0275}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	.00125, nil, true, {"radarScopeMode"}, {{ctrl.compareNum, 0, 1}}, "P\nP\nI"
)

addRDTextBox(
	nil, {SK16[1] + .015, SK16[2]}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, true, nil, nil, "S\nN\nS\nR"
)

copyElement(INITText, {"init_pos", "value"}, {{SK17[1] * halfWidth, SK17[2] * halfWidth}, "A\n/\nL"})

copyElement(INITText, {"init_pos", "value"}, {{SK18[1] * halfWidth, SK18[2] * halfWidth}, "G\nC\nS"})

copyElement(INITText, {"init_pos", "value"}, {{SK20[1] * halfWidth, SK20[2] * halfWidth}, "G\nR\nN\nD"})
addRDTextBox(
	nil, {SK20[1] - TBOffsets.x2, SK20[2] + .0275}, nil, "RDR_Page", nil, nil, nil, nil, nil,
	nil, nil, true, nil, nil, "A\nI\nR"
)



-- ========== Altitude scope ==========
-- Width: 628px = 2
-- Height: 837px
-- Altitude scope height from middle: 249px
local halfAltScpH = .516 / 2 -- TODO: Fix a more correct alt scope height
local halfAltScpW = 1.7 / 2
local altInFtGain = .00000071 -- page units per foot of altitude (the scope is 0 - 60,000 ft tall)
local altScpY = .8 + halfAltScpH -- TODO: Fix a more correct alt scope y pos
local altScpX = .0320366 / 2

local normLineThickness = lineThickness / halfWidth

local altScpBGH = halfAltScpH + normLineThickness
local altScpBGW = halfAltScpW + normLineThickness
local altScpBGTopW = 1.76201 / 2
local altScpSideLinesW = .01373

local altScpFullRangeDist = 1.5881
local altScpFullRangeDist1 = 1.5881/12
local altScpFullRangeX = -altScpBGW + altScpFullRangeDist
local halfAltScpHalfRangeX = -altScpBGW + .791762

addRDBox("Alt_Scope_BG", {altScpX, altScpY}, nil, "RDR_Page", nil, nil, nil, nil, altScpBGW * 2, altScpBGH * 2)
addRDSimpleLine(
	nil, {0, altScpBGH - normLineThickness / 2}, nil, "Alt_Scope_BG", nil, nil, nil, nil, nil,
	{{-altScpBGTopW}, {altScpBGTopW}}
)

addRDBox(
	"Alt_Scope", nil, nil, "Alt_Scope_BG", hcr.rw, lvls.mask, nil, nil, halfAltScpW * 2, halfAltScpH * 2,
	materials["MFDLightBlue"]
)

local tmpCounter = 0

for i = -2 / 3, 2 / 3, 1 / 3 do
	local longLine = tmpCounter == 1 or tmpCounter == 3

	addRDSimpleLine(
		nil, {-halfAltScpW - normLineThickness / 2, i * halfAltScpH}, nil, "Alt_Scope_BG", hcr.rw, nil, nil, nil, nil,
		longLine and {{-altScpSideLinesW}, {altScpSideLinesW}} or {{0}, {altScpSideLinesW}}
	)

	addRDSimpleLine(
		nil, {halfAltScpW + normLineThickness / 2, i * halfAltScpH}, nil, "Alt_Scope_BG", hcr.rw, nil, nil, nil, nil,
		longLine and {{-altScpSideLinesW}, {altScpSideLinesW}} or {{-altScpSideLinesW}, {0}}
	)

	tmpCounter = tmpCounter + 1
end

for i = 1, 7 do
	if i ~= 4 then
		addRDSimpleLine(
			nil, {-halfAltScpW - normLineThickness / 2 + i * (altScpFullRangeDist / 8), -altScpBGH}, nil, "Alt_Scope_BG", hcr.rw, nil, nil,
			nil, nil, (i % 2 == 0) and {{0}, {0, altScpSideLinesW * 2}} or {{0}, {0, altScpSideLinesW}}
		)
	end
end


local ownShipSize = 1.1

addRDSimpleLine( -- TODO: Fix ctrl.moveX multiplier so it works no matter the altitude scope height
	"Alt_Scope_Ownship", {-halfAltScpW, -halfAltScpH}, {270}, "Alt_Scope_BG", hcr.rw, nil, {"EMGY_ALTITUDE"},
	{{ctrl.moveX, 0, -altInFtGain}}, nil, {{0}, {-.019411 * ownShipSize, -.055 * ownShipSize}, {.019411 * ownShipSize, -.055 * ownShipSize}, {0}}, materials["black"]
)


for i = 2, 5 do
	local range = 5 * 2^i

	for j = 1, 3 do
		local elevation

		if j == 1 then
			elevation = math.rad(2.5)
		elseif j == 2 then
			elevation = math.rad(5)
		elseif j == 3 then
			elevation = math.rad(10)
		end

		local scanHeight = math.tan(elevation) * (range * (altScpFullRangeDist / (halfAltScpW * 2.1)) * 6076.12 * .00000855) -- TODO: Fix the ....85 so it works no matter the altitude scope height

		addRDMeshPoly( -- TODO: Make sure it rotates correctly
			nil, nil, {90}, "Alt_Scope_Ownship", nil, lvls.mask, {"RDRFullRange", "ALT_SCOPE_PHYSICAL_SCAN_HALF_ANGLE", "ALT_SCOPE_SCAN_ORIGIN_ELEVATION"},
			{{ctrl.compareNum, 0, range}, {ctrl.inRange, 1, (elevation) - .01, (elevation) + .01}, {ctrl.rotate, 2, 1}},
			{{0}, {halfAltScpW * 2.1, -scanHeight}, {halfAltScpW * 2.1, scanHeight}}, {0, 1, 2}, materials["MFDBeige"]
		)
	end
end

for i = 1, 2 do
	addRDSimpleLine( -- TODO: Fix so there isn't space between top and line, and setPoint muliplier to works no matter the altitude scope height, incl in Radar device
		nil, nil, {90}, "Alt_Scope_Ownship", nil, lvls.mask,
		i == 1 and {"RDRElLimUpperX", "RDRElLimUpperY"} or {"RDRElLimLowerX", "RDRElLimLowerY"}, {{ctrl.setPoint, 1, 0, 1, .155, .00000072}}
	)
end

addRDSimpleLine(
	nil, nil, {90}, "Alt_Scope_Ownship", hcr.rw, nil, nil, nil, nil, {{0}, {altScpFullRangeDist / 16}},
	materials["black"]
)


addRDBox("Alt_Scope_Full_Range", {altScpFullRangeX}, nil, "Alt_Scope_BG", nil, lvls.mask, nil, nil, nil, altScpBGH * 2)
addRDTextParam(
	nil, {.01, .03 - altScpBGH}, nil, "Alt_Scope_Full_Range", nil, lvls.mask, nil, nil, "RDRFullRange",
	align.LC
)

addRDBox("Alt_Scope_Half_Range", {halfAltScpHalfRangeX}, nil, "Alt_Scope_BG", nil, lvls.mask, nil, nil, nil, altScpBGH * 2)
addRDTextParam(
	nil, {.01, .03 - altScpBGH}, nil, "Alt_Scope_Half_Range", nil, lvls.mask, nil, nil, "RDRHalfRange",
	align.LC
)



-- ========== Information segment ==========


--STT Locked target

addRDBox("InfoBG",{0,0.6}, nil, "RDR_Page", nil, lvls.mask, nil, nil, 1.6, 0.4, nil, true)

--radar mode(LP or STT only right now)
addRDText("RDR_MODE",{-0.7,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "BASE_SENSOR_WOW_LEFT_GEAR"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 0}}, "RDR LP", align.CL, nil, nil)
addRDText("RDR_MODE",{-0.7,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 2}}, "RDR ST", align.CL, nil, nil)
addRDText("RDR_MODE",{-0.7,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "RDR ST", align.CL, nil, nil)


-- IFF response(HOSTL, FRND, UNK)
addRDText("IFF",{-0.4,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "RADAR_STT_FRIENDLY"}, {{ctrl.compareNum, 0, 3}, {ctrl.compareNum, 1, 0}}, "HOSTL", align.CL, nil, nil)
addRDText("IFF",{-0.4,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "RADAR_STT_FRIENDLY"}, {{ctrl.compareNum, 0, 3}, {ctrl.compareNum, 1, 1}}, "FREND", align.CL, nil, nil)
addRDText("IFF",{-0.4,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "RADAR_STT_FRIENDLY"}, {{ctrl.compareNum, 0, 3}, {ctrl.compareNum, 1, -1}}, "BOGEY", align.CL, nil, nil)


-- IFF code(i think???)
addRDText("IFF",{-0.1,0.15}, nil, "InfoBG", nil, nil,  {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "X----", align.CL, nil, nil)

-- range to STT target
addRDText(nil,{-0.79,0.09}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "R", align.CL, nil, nil)
addRDTextParam(nil,{-0.63,0.09}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "RADAR_STT_RANGEnmi", align.RC, nil, nil)

-- altitude of STT target(doesnt work yet, need to figure out how to get the altitude of the target)
addRDText(nil,{-0.79,0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "A", align.CL, nil, nil)
addRDTextParam(nil,{-0.63,0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "RADAR_STT_altitude", align.RC, nil, nil)

-- velocity of STT target(non functional)
addRDText(nil,{-0.79,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "M", align.CL, nil, nil)
addRDTextParam(nil,{-0.63,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "RADAR_STT_vel", align.RC, nil, nil)

-- azimuth to the STT target
addRDText(nil,{-0.48,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "BE", align.CL, nil, nil)
addRDTextParam(nil,{-0.44,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE"}, {{ctrl.compareNum, 0, 3}}, "RADAR_STT_azimuthdegrees", align.LC, nil, nil)

-- for priority targets
-- 1 priority target(same as STT target)



-- IFF response(HOSTL, FRND, UNK) prio - 1
addRDText("IFF1",{-0.4,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "PRIORITY_CONTACT_01_FRIENDLY","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 0},{ctrl.inRange, 2, 0.9, 5}}, "HOSTL", align.CL, nil, nil)
addRDText("IFF1",{-0.4,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "PRIORITY_CONTACT_01_FRIENDLY","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 1},{ctrl.inRange, 2, 0.9, 5}}, "FREND", align.CL, nil, nil)
addRDText("IFF1",{-0.4,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "PRIORITY_CONTACT_01_FRIENDLY","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, -1},{ctrl.inRange, 2, 0.9, 5}}, "BOGEY", align.CL, nil, nil)


-- IFF code(i think???) prio - 1
addRDText("IFF1",{-0.1,0.15}, nil, "InfoBG", nil, nil,  {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "X----", align.CL, nil, nil)

-- range to STT target prio - 1
addRDText(nil,{-0.79,0.09}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "R", align.CL, nil, nil)
addRDTextParam(nil,{-0.63,0.09}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "PRIORITY_CONTACT_01_rangeNM", align.RC, nil, nil)

-- altitude of STT target(doesnt work yet, need to figure out how to get the altitude of the target)
-- prio - 1 
addRDText(nil,{-0.79,0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "A", align.CL, nil, nil)
addRDTextParam(nil,{-0.63,0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "PRIORITY_CONTACT_01_altK", align.RC, nil, nil)

-- velocity of STT target(non functional) prio - 1
addRDText(nil,{-0.79,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "M", align.CL, nil, nil)
addRDTextParam(nil,{-0.63,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "PRIORITY_CONTACT_01_mach", align.RC, nil, nil)

-- azimuth to the STT target prio - 1
addRDText(nil,{-0.48,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "BE", align.CL, nil, nil)
addRDTextParam(nil,{-0.44,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 0.9, 5}}, "PRIORITY_CONTACT_01_bearing", align.LC, nil, nil)



-- prio 2


-- IFF response(HOSTL, FRND, UNK) prio - 2
addRDText("IFF1",{0.32,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "PRIORITY_CONTACT_02_FRIENDLY","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 0},{ctrl.inRange, 2, 1.9, 5}}, "HOSTL", align.CL, nil, nil)
addRDText("IFF1",{0.32,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "PRIORITY_CONTACT_02_FRIENDLY","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 1},{ctrl.inRange, 2, 1.9, 5}}, "FREND", align.CL, nil, nil)
addRDText("IFF1",{0.32,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE", "PRIORITY_CONTACT_02_FRIENDLY","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, -1},{ctrl.inRange, 2, 1.9, 5}}, "BOGEY", align.CL, nil, nil)

addRDText("IFF1",{0.55,0.15}, nil, "InfoBG", nil, nil,  {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "X----", align.CL, nil, nil)


-- range to STT target prio - 2
addRDText(nil,{0.07,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "R", align.CL, nil, nil)
addRDTextParam(nil,{0.19,0.15}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "PRIORITY_CONTACT_02_rangeNM", align.RC, nil, nil)

-- altitude of STT target(doesnt work yet, need to figure out how to get the altitude of the target)
-- prio - 2
addRDText(nil,{0.07,0.09}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "A", align.CL, nil, nil)
addRDTextParam(nil,{0.19,0.09}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "PRIORITY_CONTACT_02_altK", align.RC, nil, nil)

-- velocity of STT target(non functional) prio - 2
addRDText(nil,{0.07,0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "M", align.CL, nil, nil)
addRDTextParam(nil,{0.19,0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "PRIORITY_CONTACT_02_mach", align.RC, nil, nil)



-- azimuth to the STT target prio - 2
addRDText(nil,{0.38,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "BE", align.CL, nil, nil)
addRDTextParam(nil,{0.38,-0.03}, nil, "InfoBG", nil, nil, {"RADAR_MODE","NumberOfPriorityTargets"}, {{ctrl.compareNum, 0, 1},{ctrl.inRange, 1, 1.9, 5}}, "PRIORITY_CONTACT_02_bearing", align.LC, nil, nil)





local heading180 = get_param_handle("HEADING180"):get() / 180
local headingtapefix = 0.4 / -360
local compasswidth = 0.8
local test = 0.1225 *1.08

-- heading tape for the B scope
addRDBox("BScopecompassmask",{0,0.47}, nil, "RDR_Page", hcr.rw, lvls.mask, {"radarScopeMode"}, {{ctrl.compareNum, 0, 2}}, 1.6, 0.13, nil, true)

addRDBox("compassline",{0,-0.01}, nil, "BScopecompassmask", hcr.rw, nil, nil, nil, 1.6, 0.006, nil, false)

for i = -43, 6, 1 do
	local j = -i
	if j < 0 then
		j = 36 + j
	elseif j >= 36 then
		j = j - 36
	end

	local tickName = "HeadingTick" .. i

	addRDBox(tickName,{-i*compasswidth / 6 ,-0.001}, nil, "BScopecompassmask", nil, lvls.mask, {"HEADING"}, {{ctrl.moveX, 0, 1 * headingtapefix}}, 0.007, 0.011, nil, nil)

	if j % 3 == 0 then
		local displayval = (j == 0) and 36 or j
		local label = (displayval< 10) and ("0".. displayval) or tostring(displayval)
		addRDText(nil,{-i*compasswidth / 6 ,0.04}, nil, "BScopecompassmask", nil, lvls.mask, {"HEADING"}, {{ctrl.moveX, 0, 1 * headingtapefix}}, label, align.CC, nil, newFonts["MFD_MFDFGGray"])
	end
	
	--addRDText(nil,{-0*headingtapefix2 ,0.04}, nil, "BScopecompassBG", nil, nil, {"HEADING"}, {{ctrl.moveX, 0, 1 * headingtapefix}, {ctrl.inRange, "HEADINGoffset", 360-60, 360+60}}, "36", align.CC, nil, nil)





end

-- waypoint direction symbol

addRDBox(nil,{0,-0.040}, nil, "BScopecompassmask", nil, lvls.mask, {"nextWPRDAzUnclamped"}, {{ctrl.moveX, 0, 1 * headingtapefix}}, 0.009, 0.06, materials["blue"])
addRDBox(nil,{-0.015,-0.050}, nil, "BScopecompassmask", nil, lvls.mask, {"nextWPRDAzUnclamped"}, {{ctrl.moveX, 0, 1 * headingtapefix}}, 0.009, 0.03, materials["blue"])
addRDBox(nil,{0.015,-0.050}, nil, "BScopecompassmask", nil, lvls.mask, {"nextWPRDAzUnclamped"}, {{ctrl.moveX, 0, 1 * headingtapefix}}, 0.009, 0.03, materials["blue"])


-- direction symbol thingy
addRDBox(nil,{0.008,-0.03}, {25}, "BScopecompassmask", nil, lvls.mask, nil, nil, 0.009, 0.035, nil, nil)
addRDBox(nil,{-0.008,-0.03}, {-25}, "BScopecompassmask", nil, lvls.mask, nil, nil, 0.009, 0.035, nil, nil)



-- ========== Bscope ==========

local scpSize = 1.6 / 2
local halfScpW = 0.8 / 2
local scpX = 0
local scpY = -0.4
local scpBG = scpSize + normLineThickness
local scpBGTopW = scpBG + .05

local scpFullRangeDist = scpSize * 2

addRDBox("Scope_BG", {scpX, scpY}, nil, "RDR_Page", nil, nil, {"radarScopeMode"}, {{ctrl.compareNum, 0, 2}}, scpBG * 2, scpBG * 2)
addRDSimpleLine(
	nil, {0, scpBG - normLineThickness / 2}, nil, "Scope_BG", nil, nil, nil, nil, nil,
	{{-scpBGTopW}, {scpBGTopW}}
)

addRDBox(
	"Scope", nil, nil, "Scope_BG", hcr.rw, lvls.mask, nil, nil, scpSize * 2, scpSize * 2,
	materials["MFDLightBlue"]
)



--addRDBox("scanbox", {0, 0}, nil, "Scope_BG", hcr.rw, lvls.mask,  {"RADAR_MODE", "BASE_SENSOR_WOW_LEFT_GEAR"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 0}}, scpSize * 1, scpSize * 2, materials["MFDBeige"])

addRDSimpleLine(
	
	"STTscanbox",{0,0}, nil, "Scope_BG", hcr.rw, lvls.mask, {"RadarScanAngle","RadarWidthRatio"}, {{ctrl.moveX, 0, 1 / 75 / 12.048}, {ctrl.setPoint,1,1,1,0.0666,0 },{ctrl.setPoint,0,1,1,-0.0666,0 }}, 0.0662, {{0.8,0},{-0.8,0}}, materials["MFDBeige"]
)

local STTContactSTR = "RADAR_STT_"

--addRDBox("STTscanbox", {0, 0}, nil, "Scope_BG", hcr.rw, lvls.mask, {"RADAR_MODE", "STT_RDX_Clamped", "BASE_SENSOR_WOW_LEFT_GEAR"}, {{ctrl.inRange, 0, 2.9, 3.1}, {ctrl.moveX, 1, 0.0836 },}, scpSize * 1/24, scpSize * 2, materials["MFDBeige"])



--addRDBox("STTscanbox1", {0, 0}, nil, "Scope_BG", hcr.rw, lvls.mask, {"RADAR_MODE", "Cursor_X_Clamped", "BASE_SENSOR_WOW_LEFT_GEAR","NumberOfPriorityTargets"}, {{ctrl.inRange, 0, 1.9, 2.1}, {ctrl.moveX, 1, 0.0836 }, {ctrl.compareNum, 2, 0}, {ctrl.compareNum, 3, 0}}, scpSize * 1/24, scpSize * 2, materials["MFDBeige"])
--addRDBox("STTscanbox2", {0, 0}, nil, "Scope_BG", hcr.rw, lvls.mask, {"RADAR_MODE", "PRIORITY_CONTACT_01_RDX", "BASE_SENSOR_WOW_LEFT_GEAR","NumberOfPriorityTargets"}, {{ctrl.inRange, 0, 1.9, 2.1}, {ctrl.moveX, 1, 0.0836 }, {ctrl.compareNum, 2, 0},{ctrl.inRange, 3, 0.9, 5}}, scpSize * 1/24, scpSize * 2, materials["MFDBeige"])

-- Side azimuth tick marks from alt scope
local tmpCounter = 0
for i = -2 / 3, 2 / 3, 1 / 3 do
	local longLine = tmpCounter == 1 or tmpCounter == 3

	addRDSimpleLine(
		nil, {-scpSize - normLineThickness / 2, i * scpSize}, nil, "Scope_BG", hcr.rw, nil, nil, nil, nil,
		longLine and {{-altScpSideLinesW}, {altScpSideLinesW}} or {{0}, {altScpSideLinesW}}
	)

	addRDSimpleLine(
		nil, {scpSize + normLineThickness / 2, i * scpSize}, nil, "Scope_BG", hcr.rw, nil, nil, nil, nil,
		longLine and {{-altScpSideLinesW}, {altScpSideLinesW}} or {{-altScpSideLinesW}, {0}}
	)

	tmpCounter = tmpCounter + 1
end

-- Range tick marks along the bottom (range = 0 at bottom, increasing upward)
for i = 1, 7 do
	if i ~= 4 then
		addRDSimpleLine(
			nil, {-scpSize - normLineThickness / 2 + i * (scpFullRangeDist / 8), -scpBG}, nil, "Scope_BG", hcr.rw, nil, nil,
			nil, nil, (i % 2 == 0) and {{0}, {0, altScpSideLinesW * 2}} or {{0}, {0, altScpSideLinesW}}
		)
	end
end

-- Range labels, now as horizontal bands stacked vertically instead of side-by-side bars

local scpRangeMargin = .1

local scpFullRangeY = scpSize - scpRangeMargin
local scpHalfRangeY = -scpBG + ((scpFullRangeY - (-scpBG)) / 2)
addRDBox("Scope_Full_Range", {0, scpFullRangeY}, nil, "Scope_BG", nil, lvls.mask, nil, nil, scpBG * 2, normLineThickness * 1)
addRDTextParam(
	nil, {.01 - scpBG, .03}, nil, "Scope_Full_Range", nil, lvls.mask, nil, nil, "RDRFullRange",
	align.LC
)

addRDBox("Scope_Half_Range", {0, scpHalfRangeY}, nil, "Scope_BG", nil, lvls.mask, nil, nil, scpBG * 2, normLineThickness * 1)
addRDTextParam(
	nil, {.01 - scpBG, .03}, nil, "Scope_Half_Range", nil, lvls.mask, nil, nil, "RDRHalfRange",
	align.LC
)

-- scope mode text (hcr.rw so the scope layers under it can't hide it)
addRDText(nil,{0 ,-0.25}, nil, "Scope_Full_Range", hcr.rw, nil, {"BASE_SENSOR_WOW_LEFT_GEAR"}, {{ctrl.compareNum, 0, 1}}, "WAIT", align.CC, strdefs.big, nil)
addRDText(nil,{0 ,-0.25}, nil, "Scope_Full_Range", hcr.rw, nil, {"ACMmode"}, {{ctrl.compareNum, 0, 1}}, "VERT", align.CC, strdefs.big, nil)
addRDText(nil,{0 ,-0.25}, nil, "Scope_Full_Range", hcr.rw, nil, {"ACMmode"}, {{ctrl.compareNum, 0, 2}}, "HOR", align.CC, strdefs.big, nil)
addRDText(nil,{0 ,-0.25}, nil, "Scope_Full_Range", hcr.rw, nil, {"ACMmode"}, {{ctrl.compareNum, 0, 3}}, "HUD", align.CC, strdefs.big, nil)
addRDText(nil,{0.55 ,-1.4}, nil, "Scope_Full_Range", hcr.rw, nil, {"RADAR_MODE", "ACMmode"}, {{ctrl.compareNum, 0, 1},{ctrl.compareNum, 1, 0}}, "XA", align.CC, strdefs.big, nil)
addRDText(nil,{0.55 ,-1.4}, nil, "Scope_Full_Range", hcr.rw, nil, {"RADAR_MODE"}, {{ctrl.inRange, 0, 1.9, 3.1}}, "ST", align.CC, strdefs.big, nil)

--addRDText(nil,{0 ,-0.25}, nil, "Scope_Full_Range", nil, lvls.mask, nil, nil, "HMD", align.CC, strdefs.big, nil)


-- ========== PPI scope ==========
--[[
local RadarPPIScopeBackground           = CreateElement "ceMeshPoly"
RadarPPIScopeBackground.name            = create_guid_string()
RadarPPIScopeBackground.primitivetype   = "triangles"
RadarPPIScopeBackground.vertices        = {{0, -1.25}, {-RDRWidth, 0.175}, {-RDRWidth, -1.25}, {RDRWidth, -1.25}, {RDRWidth, 0.175}}
RadarPPIScopeBackground.indices         = {0, 1, 2, 0, 3, 4}
RadarPPIScopeBackground.init_pos        = {0, 0, 0}
RadarPPIScopeBackground.material        = MakeMaterial(nil, {0, 0, 0, 255}) -- RGBA 222, 203, 110, 255
RadarPPIScopeBackground.parent_element  = RDRPage.name
RadarPPIScopeBackground.h_clip_relation = h_clip_relations.REWRITE_LEVEL
RadarPPIScopeBackground.level           = MFD_DEFAULT_LEVEL
RadarPPIScopeBackground.isvisible       = true
AddElement2(RadarPPIScopeBackground)

RadarPPIScopeBackground                = CreateElement "ceMeshPoly"
RadarPPIScopeBackground.name           = create_guid_string()
RadarPPIScopeBackground.primitivetype  = "triangles"
RadarPPIScopeBackground.init_pos       = {0, -1.25}
RadarPPIScopeBackground.init_rot       = {30, 0}
RadarPPIScopeBackground.material       = MakeMaterial(nil, {0, 0, 0, 255})
RadarPPIScopeBackground.parent_element = RDRPage.name
set_circle(RadarPPIScopeBackground, (1.425 + lineThickness) / 0.866, 0, 60, 60)
RadarPPIScopeBackground.additive_alpha = false
AddElement(RadarPPIScopeBackground)

--------------------------------------------------------------------------------------------

ownShipY = -1.25




local RadarPPIScope           = CreateElement "ceMeshPoly"
RadarPPIScope.name            = create_guid_string()
RadarPPIScope.primitivetype   = "triangles"
RadarPPIScope.vertices        = {{0, -1.25}, {-RDRWidth, 0.175}, {-RDRWidth, -1.25}, {RDRWidth, -1.25}, {RDRWidth, 0.175}}
RadarPPIScope.indices         = {0, 1, 2, 0, 3, 4}
RadarPPIScope.init_pos        = {0, 0, 0}
RadarPPIScope.material        = MakeMaterial(nil, {110, 187, 255, 255}) -- RGBA 222, 203, 110, 255
RadarPPIScope.parent_element  = RDRPage.name
RadarPPIScope.h_clip_relation = h_clip_relations.REWRITE_LEVEL
RadarPPIScope.level           = MFD_DEFAULT_LEVEL
RadarPPIScope.isvisible       = true
-- RadarPPIScope.element_params 	= {"RD_BRIGHTNESS"}
-- RadarPPIScope.controllers    	= {{"opacity_using_parameter", 0}}
AddElement2(RadarPPIScope)

RadarPPIScope                = CreateElement "ceMeshPoly"
RadarPPIScope.name           = create_guid_string()
RadarPPIScope.primitivetype  = "triangles"
RadarPPIScope.init_pos       = {0, -1.25}
RadarPPIScope.init_rot       = {30, 0}
RadarPPIScope.material       = MakeMaterial(nil, {110, 187, 255, 255})
RadarPPIScope.parent_element = RDRPage.name
-- RadarPPIScope.element_params	= {"RD_BRIGHTNESS"}
-- RadarPPIScope.controllers		= {{"opacity_using_parameter", 0, 1 }}
set_circle(RadarPPIScope, 1.425 / 0.866, 0, 60, 60)
RadarPPIScope.additive_alpha = false
AddElement(RadarPPIScope)



ScanAzimuthBackground                = CreateElement "ceMeshPoly"
ScanAzimuthBackground.name           = create_guid_string()
ScanAzimuthBackground.primitivetype  = "triangles"
ScanAzimuthBackground.init_pos       = {0, -1.25}
ScanAzimuthBackground.init_rot       = {30, 0}
ScanAzimuthBackground.material       = MakeMaterial(nil, {1.25, 1.25, 1.25, 255})
ScanAzimuthBackground.parent_element = RDRPage.name
set_circle(ScanAzimuthBackground, (1.425 + lineThickness) / 0.866, 0, 60, 60)
ScanAzimuthBackground.additive_alpha = false
AddElement(ScanAzimuthBackground)

ScanAzimuth                = CreateElement "ceMeshPoly"
ScanAzimuth.name           = create_guid_string()
ScanAzimuth.primitivetype  = "triangles"
ScanAzimuth.init_pos       = {0, -1.25}
ScanAzimuth.init_rot       = {30, 0}
ScanAzimuth.material       = MakeMaterial(nil, {222, 203, 110, 255})
ScanAzimuth.parent_element = RDRPage.name
-- ScanAzimuth.element_params	= {"RD_BRIGHTNESS"}
-- ScanAzimuth.controllers		= {{"opacity_using_parameter", 0, 1 }}
set_circle(ScanAzimuth, 1.425 / 0.866, 0, 60, 60)
ScanAzimuth.additive_alpha = false
AddElement(ScanAzimuth)





for i = -1, 1, 2 do
	RadarPPIScopeLine                = CreateElement "ceSimpleLineObject"
	RadarPPIScopeLine.init_pos       = {RDRWidth * i, 0.1795}
	RadarPPIScopeLine.material       = MakeMaterial(nil, {0, 0, 0, 255})
	RadarPPIScopeLine.width          = 0.0029
	RadarPPIScopeLine.parent_element = RDRPage.name
	RadarPPIScopeLine.vertices       = {{0, 0}, {0, -0.952}}
	AddElement(RadarPPIScopeLine)

	RadarPPIScopeLine                = CreateElement "ceSimpleLineObject"
	RadarPPIScopeLine.init_pos       = {-0.0015 * i, -1.247}
	RadarPPIScopeLine.init_rot       = {120 * i, 0}
	RadarPPIScopeLine.material       = MakeMaterial(nil, {0, 0, 0, 255})
	RadarPPIScopeLine.width          = 0.0033
	RadarPPIScopeLine.parent_element = RDRPage.name
	RadarPPIScopeLine.vertices       = {{0, 0}, {0, -0.9535}}
	AddElement(RadarPPIScopeLine)


end

RadarPPIScopeFullRange                = CreateElement "ceMeshPoly"
RadarPPIScopeFullRange.name           = create_guid_string()
RadarPPIScopeFullRange.primitivetype  = "triangles"
RadarPPIScopeFullRange.init_pos       = {0, -1.25}
RadarPPIScopeFullRange.init_rot       = {32.75, 0}
RadarPPIScopeFullRange.material       = MakeMaterial(nil, {0, 0, 0, 255})
RadarPPIScopeFullRange.parent_element = RDRPage.name
set_circle(RadarPPIScopeFullRange, 0.925 * 1.425 / 0.866, (0.925 * 1.425 / 0.866) - lineThickness, 65.5, 60)
AddElement(RadarPPIScopeFullRange)

RadarPPIScopeHalfRange                = CreateElement "ceMeshPoly"
RadarPPIScopeHalfRange.name           = create_guid_string()
RadarPPIScopeHalfRange.primitivetype  = "triangles"
RadarPPIScopeHalfRange.init_pos       = {0, -1.25}
RadarPPIScopeHalfRange.init_rot       = {60, 0}
RadarPPIScopeHalfRange.material       = MakeMaterial(nil, {0, 0, 0, 255})
RadarPPIScopeHalfRange.parent_element = RDRPage.name
set_circle(RadarPPIScopeHalfRange, 0.4625 * 1.425 / 0.866, (0.4625 * 1.425 / 0.866) - lineThickness, 120, 60)
AddElement(RadarPPIScopeHalfRange)
--]]



-- ========== Contacts ==========
local AirContactScale = (.025 * width) / 2
local cursorGain = .08292
local altScpRangeGain = 396.75
local ScpRangeGain = 0.2
local ScpAzimuthGain = 3
local bsXGain = 0.043
local bsYGain = 0.012

local normContactScale = .025
local prioContactScale = (.03 * width) / 2
-- prifContactScale = AirContactScale
-- normContactScale = prifContactScale * .75
--
local enemyNormRadius = AirContactScale * .75


local houseVerts = {{-normContactScale, normContactScale}, {normContactScale, normContactScale}, {normContactScale, -normContactScale}, {-normContactScale, -normContactScale}, {0, normContactScale * 2}}
local BhouseVerts = {{-normContactScale, normContactScale}, {normContactScale, normContactScale}, {normContactScale, -normContactScale}, {-normContactScale, -normContactScale}, {0, normContactScale * 2}}
local houseInds = {0, 4, 1, 0, 1, 2, 0, 2, 3}
local RWRLineThickness = .007



local function makeCircle(radius, segments)
	local verts = {{0, 0}} -- center point, needed for the triangle fan
	local inds = {}

	for i = 0, segments do
		local angle = (i / segments) * 2 * math.pi
		table.insert(verts, {math.cos(angle) * radius, math.sin(angle) * radius})
	end

	for i = 1, segments do
		table.insert(inds, 0)
		table.insert(inds, i)
		table.insert(inds, i + 1)
	end

	return verts, inds
end

local circleVerts, circleInds = makeCircle(normContactScale, 12)
local bcircleVerts, bcircleInds = makeCircle(normContactScale, 12)


local function copyVerts(verts)
	local copy = {}

	for i, vert in ipairs(verts) do
		copy[i] = {vert[1], vert[2]}
	end

	return copy
end




local function createFriendlyContact(n)
	local i
	local contactSTR

	if n < 10 then
		i = "_0" .. n .. "_"
	else
		i = "_" .. n .. "_"
	end

	contactSTR = "FILTERED_CONTACT_" .. i

	--[[
	local contact           = CreateElement "ceMeshPoly"
	contact.primitivetype   = "triangles"
	contact.name            = create_guid_string()
	contact.material        = MakeMaterial(nil, {25, 100, 25, 255})
	contact.parent_element  = ContactBase.name
	contact.vertices        = houseVerts
	contact.indices         = houseInds
	contact.init_pos        = {0, 0}
	contact.element_params  = {"RADAR_CONTACT" .. i .. "RDX", "RADAR_CONTACT" .. i .. "RDY", "RADAR_CONTACT" .. i .. "TIME", "RADAR_CONTACT" .. i .. "relHdg"}
	contact.controllers     = {{"move_left_right_using_parameter", 0, cursorGain}, {"move_up_down_using_parameter", 1, cursorGain}, {"parameter_in_range", 2, 0, 3.1}, {"rotate_using_parameter", 3, 1}}
	contact.use_mipfilter   = true
	contact.additive_alpha  = false
	contact.change_opacity  = false
	contact.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	contact.level           = MFD_DEFAULT_LEVEL
	Add(contact)

	local altReadout           = green_text_param_with_cd_brightness(0, -.06, "RADAR_CONTACT" .. i .. "altK", "%.0f", contact, {.005, .005, 0, 0}, "Gripen_Font_HL_Green")
	altReadout.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	altReadout.level           = MFD_DEFAULT_LEVEL

	local contactVelvec          = CreateElement "ceSimpleLineObject"
	contactVelvec.name           = create_guid_string()
	contactVelvec.material       = MakeMaterial(nil, {25, 100, 25, 255})
	contactVelvec.parent_element = contact.name
	contactVelvec.width          = RWRLineThickness / 2
	contactVelvec.vertices       = {{0}, {0}}
	contactVelvec.element_params = {"RADAR_CONTACT" .. i .. "RDVelvec", "ONE"}
	contactVelvec.controllers    = {{"line_object_set_point_using_parameters", 1, 1, 0, 0, cursorGain}}
	AddElement(contactVelvec)
	]]
	--



	-- x = range (fraction of the full range), y = altitude (ft). The line is 30 s of range change (closing speed) and climb.
	-- The container holds the position / visibility. The house turns to point along the line (altScpHdg, see below), the line itself doesn't turn.
	addRDSimple(
		"Alt_Scope_Contact" .. i, {-halfAltScpW, -halfAltScpH}, nil, "Alt_Scope", hcr.rw, nil,
		{contactSTR .. "altScpX", contactSTR .. "altScpY", contactSTR .. "FRIENDLY", contactSTR .. "isFresh"},
		{{ctrl.moveX, 0, altScpFullRangeDist1}, {ctrl.moveY, 1, altInFtGain}, {ctrl.compareNum, 2, 1}, {ctrl.compareNum, 3, 1}}
	)
	-- altScpHdg: clockwise angle (radians) of the line from straight up, = atan2(altScpVelX * altScpFullRangeDist1, altScpVelY * altInFtGain)
	addRDMeshPoly(
		nil, nil, nil, "Alt_Scope_Contact" .. i, hcr.rw, nil, {contactSTR .. "altScpHdg"}, {{ctrl.rotate, 0, -1}},
		copyVerts(houseVerts), houseInds, materials["MFDGreen"]
	)
	addRDSimpleLine(
		nil, nil, nil, "Alt_Scope_Contact" .. i, hcr.rw, nil, {contactSTR .. "altScpVelX", contactSTR .. "altScpVelY"},
		{{ctrl.setPoint, 1, 0, 1, altScpFullRangeDist1, altInFtGain}}, nil, nil, materials["MFDGreen"]
	)

	addRDMeshPoly(
		"B_Scope_Contact" .. i, {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil,
		{contactSTR .. "BSX", contactSTR .. "BSY", contactSTR .. "FRIENDLY", contactSTR .. "isFresh", contactSTR .. "BSHdg"},
		{{ctrl.moveX, 0, 0.0836}, {ctrl.moveY, 1, 0.0936}, {ctrl.compareNum, 2, 1}, {ctrl.compareNum, 3, 1}, {ctrl.rotate, 4, 1}},
		copyVerts(houseVerts), houseInds, materials["MFDGreen"]
	)
	-- the house turns, so the line (its child) turns with it and needs no rotation of its own
	addRDSimpleLine(
		nil, nil, nil, "B_Scope_Contact" .. i, hcr.rw, nil, nil,
		nil, nil, {{0, 0}, {0, .06}}, materials["MFDGreen"]
	)


	--[[
	




	local altScpPrio1Line           = CreateElement "ceSimpleLineObject"
	altScpPrio1Line.name            = create_guid_string()
	altScpPrio1Line.material        = MakeMaterial(nil, {0, 0, 0, 255})
	altScpPrio1Line.parent_element  = RDRAltScpBg.name
	altScpPrio1Line.width           = lineThickness / 2
	altScpPrio1Line.vertices        = {{0, -altScpBgH + lineThickness}, {0, altScpBgH - lineThickness}}
	-- altScpPrio1Line.element_params  = {"RADAR_CONTACT" .. i .. "altScpVelvec", "ONE"}
	-- altScpPrio1Line.controllers     = {{"line_object_set_point_using_parameters", 1, 1, 0, 0, cursorGain}}
	altScpPrio1Line.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	AddElement2(altScpPrio1Line)

	tmpCounter = 0
	for j = -2 / 3, 2 / 3, 1 / 3 do
		local altScpPrio1LineLines          = CreateElement "ceSimpleLineObject"
		altScpPrio1LineLines.init_pos       = {0, j * altScpH}
		altScpPrio1LineLines.material       = materials["black"]
		altScpPrio1LineLines.width          = lineThickness / 2
		altScpPrio1LineLines.parent_element = altScpPrio1Line.name
		if tmpCounter == 1 or tmpCounter == 3 then
			altScpPrio1LineLines.vertices = {{-1.5 * altScpSideLinesW}, {1.5 * altScpSideLinesW}}
		else
			altScpPrio1LineLines.vertices = {{-altScpSideLinesW}, {altScpSideLinesW}}
		end
		altScpPrio1LineLines.h_clip_relation = h_clip_relations.REWRITE_LEVEL
		AddElement2(altScpPrio1LineLines)

		if aboutEqualTo(j, -1 / 3) then
			add_text("20", -.03, j * altScpH, altScpPrio1Line, "Gripen_Font_black", mfd_strdefs_digit_S, "RightCenter")
		elseif aboutEqualTo(j, 1 / 3) then
			add_text("40", -.03, j * altScpH, altScpPrio1Line, "Gripen_Font_black", mfd_strdefs_digit_S, "RightCenter")
		end
		tmpCounter = tmpCounter + 1
	end





	local altScpContact           = CreateElement "ceMeshPoly"
	altScpContact.primitivetype   = "triangles"
	altScpContact.name            = create_guid_string()
	altScpContact.material        = MakeMaterial(nil, {25, 100, 25, 255})
	altScpContact.parent_element  = RDRAltScp.name
	altScpContact.vertices        = houseVerts
	altScpContact.indices         = houseInds
	altScpContact.init_pos        = {-halfAltScpW, -halfAltScpH}
	altScpContact.element_params  = {"RADAR_CONTACT" .. i .. "altScpRange", "RADAR_CONTACT" .. i .. "alt", "RADAR_CONTACT" .. i .. "TIME", "RADAR_CONTACT" .. i .. "pitch"}
	altScpContact.controllers     = {{"move_left_right_using_parameter", 0, altScpRangeGain}, {"move_up_down_using_parameter", 1, altInFtGain}, {"parameter_in_range", 2, 0, 3.1}, {"rotate_using_parameter", 3, 1}}
	altScpContact.use_mipfilter   = true
	altScpContact.additive_alpha  = false
	altScpContact.change_opacity  = false
	altScpContact.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	altScpContact.level           = MFD_DEFAULT_LEVEL
	Add(altScpContact)

	local altScpContactVelvec           = CreateElement "ceSimpleLineObject"
	altScpContactVelvec.name            = create_guid_string()
	altScpContactVelvec.material        = MakeMaterial(nil, {25, 100, 25, 255})
	altScpContactVelvec.parent_element  = altScpContact.name
	altScpContactVelvec.width           = RWRLineThickness / 2
	altScpContactVelvec.vertices        = {{0}, {0}}
	altScpContactVelvec.element_params  = {"RADAR_CONTACT" .. i .. "altScpVelvec", "ONE"}
	altScpContactVelvec.controllers     = {{"line_object_set_point_using_parameters", 1, 1, 0, 0, altScpRangeGain}}
	altScpContactVelvec.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	altScpContactVelvec.level           = MFD_DEFAULT_LEVEL
	Add(altScpContactVelvec)
	--]]
end

local function createThreatContact(n)
	local i
	local filteredSTR 

	if n < 10 then
		i = "_0" .. n .. "_"
	else
		i = "_" .. n .. "_"
	end

	filteredSTR = "FILTERED_CONTACT_" .. i
	


	-- Alt scope: same look as the B/PPI contact. x = range (fraction of the full range), y = altitude (ft).
	-- The line is 30 s of range change (closing speed) and climb / descent.
	addRDSimple(
		"Alt_Scope_Enemy" .. i, {-halfAltScpW, -halfAltScpH}, nil, "Alt_Scope", hcr.rw, nil,
		{"RADAR_MODE", filteredSTR .. "FRIENDLY", filteredSTR .. "altScpX", filteredSTR .. "altScpY", filteredSTR .. "FRESH"},
		{{ctrl.inRange, 0, .9, 2.9}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, altScpFullRangeDist1}, {ctrl.moveY, 3, altInFtGain}, {ctrl.compareNum, 4, 1}}
	)

	addRDCircle(
		nil, nil, nil, "Alt_Scope_Enemy" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, enemyNormRadius, 0, 360, 10, materials["MFDDayYellow"]
	)

	addRDSimpleLine(
		nil, nil, nil, "Alt_Scope_Enemy" .. i, hcr.rw, nil,
		{filteredSTR .. "altScpVelX", filteredSTR .. "altScpVelY", filteredSTR .. "FRIENDLY"},
		{{ctrl.setPoint, 1, 0, 1, altScpFullRangeDist1, altInFtGain}, {ctrl.changeColor, 2, 0, 1, 0.0116122451797439, 0.00856812561806931}},
		nil, nil, materials["MFDDayYellow"]
	)

	addRDTextParam(
		nil, {0, -.04}, nil, "Alt_Scope_Enemy" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, filteredSTR .. "altK", nil, {"%.0f"}, strdefs["half"],
		newFonts["MFD_MFDDayYellow"]
	)

	-- BScope:
	-- addRDMeshPoly(
	-- 	"BScope_Enemy" .. i, {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil,
	-- 	{enemyContactSTR .. "BSX", enemyContactSTR .. "BSY", enemyContactSTR .. "FRIENDLY"},
	-- 	{{ctrl.moveX, 0, 0.12}, {ctrl.moveY, 1, 0.08}, {ctrl.compareNum, 2, 0}},
	-- 	copyVerts(bcircleVerts), circleInds, materials["red"]
	-- )
	addRDSimple( -- Planning for TWS when we will need to have TWS and non TWS targets.
		"Radar_Contact_Enemy" .. i, {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil,
		{"RADAR_MODE", filteredSTR .. "FRIENDLY", filteredSTR .. "BSX", filteredSTR .. "BSY", filteredSTR .. "BSHdg", filteredSTR .. "FRESH"},
		{{ctrl.inRange, 0, .9, 2.9}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, .0836}, {ctrl.moveY, 3, .0936}, {ctrl.rotate, 4, 1}, {ctrl.compareNum, 5, 1}}
	)

	--addRDCircle(
	--	nil, nil, nil, "Radar_Contact_Enemy_priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY", filteredSTR .. "priority"},
	--	{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}, {ctrl.inRange, 1, 0.9, 2.9}}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
	--)


	addRDCircle(
		nil, nil, nil, "Radar_Contact_Enemy" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, enemyNormRadius, 0, 360, 10, materials["MFDDayYellow"]
	)

	addRDSimpleLine(
		nil, nil, nil, "Radar_Contact_Enemy" .. i, hcr.rw, nil,
		{filteredSTR .. "BSHdg", filteredSTR .. "RDVelvecX", filteredSTR .. "RDVelvecY", filteredSTR .. "FRIENDLY"},
		{{ctrl.rotate, 0, -1}, {ctrl.setPoint, 1, 1, 2, 0.2, 0.2}, {ctrl.changeColor, 3, 0, 1, 0.0116122451797439, 0.00856812561806931}}, nil, nil, materials["MFDDayYellow"]
	) -- .002225 / 2

	addRDTextParam(
		nil, {0, -.04}, nil, "Radar_Contact_Enemy" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, filteredSTR .. "altK", nil, {"%.0f"}, strdefs["half"],
		newFonts["MFD_MFDDayYellow"]
	)
end

local function createPrioContact(n)
	local i
	local filteredSTR 

	if n < 10 then
		i = "_0" .. n .. "_"
	else
		i = "_" .. n .. "_"
	end

	filteredSTR = "PRIORITY_CONTACT" .. i
	


	-- Alt scope: same look as the B/PPI contact. x = range (fraction of the full range), y = altitude (ft).
	-- The line is 30 s of range change (closing speed) and climb / descent.
	addRDSimple(
		"Alt_Scope_Priority" .. i, {-halfAltScpW, -halfAltScpH}, nil, "Alt_Scope", hcr.rw, nil,
		{"RADAR_MODE", filteredSTR .. "FRIENDLY", filteredSTR .. "altScpX", filteredSTR .. "altScpY", filteredSTR .. "FRESH"},
		{{ctrl.inRange, 0, .9, 2.9}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, altScpFullRangeDist1}, {ctrl.moveY, 3, altInFtGain}, {ctrl.compareNum, 4, 1}}
	)

	addRDCircle(
		nil, nil, nil, "Alt_Scope_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
	)

	addRDSimpleLine(
		nil, nil, nil, "Alt_Scope_Priority" .. i, hcr.rw, nil,
		{filteredSTR .. "altScpVelX", filteredSTR .. "altScpVelY", filteredSTR .. "FRIENDLY"},
		{{ctrl.setPoint, 1, 0, 1, altScpFullRangeDist1, altInFtGain}, {ctrl.changeColor, 2, 0, 1, 0.0116122451797439, 0.00856812561806931}},
		nil, nil, materials["MFDDayYellow"]
	)

	addRDTextParam(
		nil, {0, -.04}, nil, "Alt_Scope_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, filteredSTR .. "altK", nil, {"%.0f"}, strdefs["half"],
		newFonts["MFD_MFDDayYellow"]
	)

	-- The cross only shows on priority 1 (the target S11 locks).
	for rot = 0, 1 do
		addRDSimpleLine(
			nil, nil, {45 + 90 * rot}, "Alt_Scope_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY", filteredSTR .. "priority"},
			{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}, {ctrl.compareNum, 1, 1}}, nil, {{-.04}, {.04}}, materials["MFDDayYellow"]
		)
	end

	-- the priority number (1-4)
	addRDTextParam(
		nil, {.045, .045}, nil, "Alt_Scope_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, filteredSTR .. "priority", nil, {"%.0f"}, strdefs["half"],
		newFonts["MFD_MFDDayYellow"]
	)

	-- BScope:
	-- addRDMeshPoly(
	-- 	"BScope_Enemy" .. i, {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil,
	-- 	{enemyContactSTR .. "BSX", enemyContactSTR .. "BSY", enemyContactSTR .. "FRIENDLY"},
	-- 	{{ctrl.moveX, 0, 0.12}, {ctrl.moveY, 1, 0.08}, {ctrl.compareNum, 2, 0}},
	-- 	copyVerts(bcircleVerts), circleInds, materials["red"]
	-- )
	addRDSimple( -- Planning for TWS when we will need to have TWS and non TWS targets.
		"Radar_Contact_Priority" .. i, {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil,
		{"RADAR_MODE", filteredSTR .. "FRIENDLY", filteredSTR .. "BSX", filteredSTR .. "BSY", filteredSTR .. "BSHdg", filteredSTR .. "FRESH"},
		{{ctrl.inRange, 0, .9, 2.9}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, .0836}, {ctrl.moveY, 3, .0936}, {ctrl.rotate, 4, 1}, {ctrl.compareNum, 5, 1}}
	)

	--addRDCircle(
	--	nil, nil, nil, "Radar_Contact_Enemy_priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY", filteredSTR .. "priority"},
	--	{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}, {ctrl.inRange, 1, 0.9, 2.9}}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
	--)




	addRDCircle(
		nil, nil, nil, "Radar_Contact_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
	)


	-- The cross only shows on priority 1 (the target S11 locks).
	for rot = 0, 1 do
		addRDSimpleLine(
			nil, nil, {45 + 90 * rot}, "Radar_Contact_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY", filteredSTR .. "priority"},
			{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}, {ctrl.compareNum, 1, 1}}, nil, {{-.04}, {.04}}, materials["MFDDayYellow"]
		)
	end


	addRDSimpleLine(
		nil, nil, nil, "Radar_Contact_Priority" .. i, hcr.rw, nil,
		{filteredSTR .. "BSHdg", filteredSTR .. "RDVelvecX", filteredSTR .. "RDVelvecY", filteredSTR .. "FRIENDLY"},
		{{ctrl.rotate, 0, -1}, {ctrl.setPoint, 1, 1, 2, 0.001, 0.001}, {ctrl.changeColor, 3, 0, 1, 0.0116122451797439, 0.00856812561806931}}, nil, nil, materials["MFDDayYellow"]
	) -- .002225 / 2

	addRDTextParam(
		nil, {0, -.04}, nil, "Radar_Contact_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, filteredSTR .. "altK", nil, {"%.0f"}, strdefs["half"],
		newFonts["MFD_MFDDayYellow"]
	)

	-- the priority number (1-4)
	addRDTextParam(
		nil, {.045, .045}, nil, "Radar_Contact_Priority" .. i, hcr.rw, nil, {filteredSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, filteredSTR .. "priority", nil, {"%.0f"}, strdefs["half"],
		newFonts["MFD_MFDDayYellow"]
	)
end





for n = 1, 99 do
	createFriendlyContact(n)
	createThreatContact(n)
end

for n = 1, 4 do
	createPrioContact(n)
end

local STTContactSTR = "RADAR_STT_"

addRDSimple(
	"Radar_Contact_STT_Enemy", {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil,
	{"RADAR_MODE", STTContactSTR .. "FRIENDLY", STTContactSTR .. "RDX", STTContactSTR .. "RDY", STTContactSTR .. "BSHdg"},
	{{ctrl.compareNum, 0, 3}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, .0836}, {ctrl.moveY, 3, .0936}, {ctrl.rotate, 4, 1}}
)

addRDCircle(
	nil, nil, nil, "Radar_Contact_STT_Enemy", hcr.rw, nil, {STTContactSTR .. "FRIENDLY"},
	{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
)

addRDSimpleLine(
	nil, nil, nil, "Radar_Contact_STT_Enemy", hcr.rw, nil,
	{STTContactSTR .. "BSHdg", STTContactSTR .. "RDVelvecX", STTContactSTR .. "RDVelvecY", STTContactSTR .. "FRIENDLY"},
	{{ctrl.rotate, 0, -1}, {ctrl.setPoint, 1, 1, 2, 376, 376}, {ctrl.changeColor, 3, 0, 1, 0.0116122451797439, 0.00856812561806931}}, nil, nil, materials["MFDDayYellow"]
)  -- .002225 / 2

for i = 0, 1 do
	addRDSimpleLine(
		nil, nil, {45 + 90 * i}, "Radar_Contact_STT_Enemy", hcr.rw, nil, {STTContactSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, nil, {{-.04}, {.04}}, materials["MFDDayYellow"]
	)
end


-- Alt scope STT target (same look as the B/PPI one): x = range, y = altitude, the line is 30 s of range change and climb.
addRDSimple(
	"Alt_Scope_STT_Enemy", {-halfAltScpW, -halfAltScpH}, nil, "Alt_Scope", hcr.rw, nil,
	{"RADAR_MODE", STTContactSTR .. "FRIENDLY", STTContactSTR .. "altScpX", STTContactSTR .. "altScpY"},
	{{ctrl.compareNum, 0, 3}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, altScpFullRangeDist1}, {ctrl.moveY, 3, altInFtGain}}
)

addRDCircle(
	nil, nil, nil, "Alt_Scope_STT_Enemy", hcr.rw, nil, {STTContactSTR .. "FRIENDLY"},
	{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
)

addRDSimpleLine(
	nil, nil, nil, "Alt_Scope_STT_Enemy", hcr.rw, nil,
	{STTContactSTR .. "altScpVelX", STTContactSTR .. "altScpVelY", STTContactSTR .. "FRIENDLY"},
	{{ctrl.setPoint, 1, 0, 1, altScpFullRangeDist1, altInFtGain}, {ctrl.changeColor, 2, 0, 1, 0.0116122451797439, 0.00856812561806931}},
	nil, nil, materials["MFDDayYellow"]
)

for i = 0, 1 do
	addRDSimpleLine(
		nil, nil, {45 + 90 * i}, "Alt_Scope_STT_Enemy", hcr.rw, nil, {STTContactSTR .. "FRIENDLY"},
		{{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}}, nil, {{-.04}, {.04}}, materials["MFDDayYellow"]
	)
end


-- addRDTextParam( Not used until we have an actual value for the altitude of the STT track.
	-- nil, {0, -.04}, nil, "Radar_Contact_STT_Enemy", hcr.rw, nil, {STTContactSTR .. "FRIENDLY", STTContactSTR .. "altK"},
	-- {{ctrl.changeColor, 0, 0, 1, 0.0116122451797439, 0.00856812561806931}, {ctrl.text, 1}}, STTContactSTR .. "altK", nil, {"%.0f"}, strdefs["half"],
	-- newFonts["MFD_MFDDayYellow"]
-- )



-- ==============================
-- ========== PPI scope =========
-- ==============================
-- Shown when radarScopeMode == 1 (the PPI softkey). Same content as the B-scope: scan zone, range arcs, bearing scale,
-- tracks, priority targets, STT target, cursor and mode text.
-- Radar_init_3.lua writes every position as a fraction of the full range (PPIX = sin(az) * range / fullRange,
-- PPIY = cos(az) * range / fullRange), so one gain (ppiGain) places everything.
-- ppiR and ppiHalfW are also used in Radar_init_3.lua (radar.ppi.xLimit), keep them the same in both files.
-- Wrapped in do ... end so none of the locals count against the file's local limit.
do
	-- The real display has three arcs near the top: the commanded range arc (ppiR), the top edge of the scanned area a little
	-- above it (ppiArcs.outer) and the heading tape's own arc line above that (ppiArcs.tape).
	local ppiR = 1.50                          -- radius (page units) of the commanded (full) range arc
	local ppiArcs = {outer = ppiR * 1.07, tape = ppiR * 1.12, tapeHalfW = .90} -- the tape reaches a bit further out sideways than the scan area
	local ppiHalfW = 0.80                      -- the scanned area is cut off by two vertical lines this far left / right of ownship
	local ppiMaxAz = math.rad(60)              -- radar azimuth limit
	local ppiGain = halfWidth * ppiR           -- controller gain: 1.0 of PPIX / PPIY = the full range arc
	local ppiXLim = (ppiHalfW - .03) / ppiR    -- tracks further out than this are off the display, so they are hidden

	local sin, cos, rad = math.sin, math.cos, math.rad
	local yEdge = ppiHalfW / math.tan(ppiMaxAz)                 -- where the 60 degree line meets the vertical edge
	local yTop = math.sqrt(ppiArcs.outer ^ 2 - ppiHalfW ^ 2)    -- where the top edge of the scanned area meets the vertical edge
	local aTop = math.asin(ppiHalfW / ppiArcs.outer)            -- azimuth of that point

	-- the same kind of values for the range arc and the tape arc (kept in the table, not in more locals)
	ppiArcs.aRange = math.asin(ppiHalfW / ppiR)
	ppiArcs.yRange = math.sqrt(ppiR * ppiR - ppiHalfW * ppiHalfW)
	ppiArcs.aTape = math.asin(ppiArcs.tapeHalfW / ppiArcs.tape)

	-- a fresh list of points on an arc around ownship (angles from straight ahead, + is right). Always fresh, the wrappers may change what they are given
	local function arc(radius, a1, a2, steps)
		local v = {}

		for k = 0, steps do
			local a = a1 + (a2 - a1) * k / steps

			v[#v + 1] = {radius * sin(a), radius * cos(a)}
		end

		return v
	end

	-- indices for a triangle fan around vertex 0
	local function fan(count)
		local inds = {}

		for k = 1, count - 2 do
			inds[#inds + 1] = 0
			inds[#inds + 1] = k
			inds[#inds + 1] = k + 1
		end

		return inds
	end

	local function suffix(n)
		return (n < 10) and ("_0" .. n .. "_") or ("_" .. n .. "_")
	end

	-- the same colour change the B-scope contacts use
	local function colour(paramIndex)
		return {ctrl.changeColor, paramIndex, 0, 1, 0.0116122451797439, 0.00856812561806931}
	end

	-- one big fan around ownship, used to cover the part of the display that is not being scanned
	local function coverVerts(a1, a2)
		local v = {{0, 0}}

		for _, p in ipairs(arc(1.7, a1, a2, 13)) do
			v[#v + 1] = p
		end

		return v
	end

	local scopeVerts = {{0, 0}, {ppiHalfW, 0}} -- square bottom (nothing is scanned down there, it just stays blue)

	for _, p in ipairs(arc(ppiArcs.outer, aTop, -aTop, 24)) do
		scopeVerts[#scopeVerts + 1] = p
	end

	scopeVerts[#scopeVerts + 1] = {-ppiHalfW, 0}


	-- ========== Background and scan zone ==========
	-- PPI_Page sits on ownship, everything else is placed from there
	addRDSimple("PPI_Page", {0, -1.25}, nil, "RDR_Page", nil, nil, {"radarScopeMode"}, {{ctrl.compareNum, 0, 1}})

	-- The whole display in the scanned colour. It is the mask, so everything with lvls.mask directly below is cut off at its edges.
	addRDMeshPoly("PPI_Scope", nil, nil, "PPI_Page", hcr.rw, lvls.mask, nil, nil, scopeVerts, fan(#scopeVerts), materials["MFDBeige"])

	-- Two blue fans cover everything outside the scan zone. Each one is turned to the zone's left / right edge (degrees, - left, + right).
	-- The left one is a fan from 180 degrees left of its edge up to the edge, the right one the same on the other side.
	-- Keep these two directly after PPI_Scope, nothing that is drawn without a mask may come in between.
	addRDMeshPoly(
		nil, nil, nil, "PPI_Scope", nil, lvls.mask, {"RadarScanLeftAngle"}, {{ctrl.rotate, 0, -rad(1)}},
		coverVerts(rad(-180), 0), fan(15), materials["MFDLightBlue"] -- 1 + 14 points
	)
	addRDMeshPoly(
		nil, nil, nil, "PPI_Scope", nil, lvls.mask, {"RadarScanRightAngle"}, {{ctrl.rotate, 0, -rad(1)}},
		coverVerts(0, rad(180)), fan(15), materials["MFDLightBlue"]
	)


	-- ========== Outline, range arcs and labels ==========
	-- sides and bottom of the display (a square at the bottom, a circular top)
	addRDSimpleLine(
		nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil,
		{{-ppiHalfW, yTop}, {-ppiHalfW, 0}, {ppiHalfW, 0}, {ppiHalfW, yTop}}
	)
	-- the two 60 degree lines (the V) stay
	addRDSimpleLine(nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil, {{-ppiHalfW, yEdge}, {0, 0}, {ppiHalfW, yEdge}})

	-- nose line, runs on past the scanned area up to the heading tape and ends in a small arrow pointing at it
	addRDSimpleLine(nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil, {{0, 0}, {0, ppiArcs.tape}})
	addRDSimpleLine(
		nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil,
		{{-.012, ppiArcs.tape - .025}, {0, ppiArcs.tape}, {.012, ppiArcs.tape - .025}}
	)

	-- top edge of the scanned area
	addRDSimpleLine(nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil, arc(ppiArcs.outer, -aTop, aTop, 32))

	-- full range arc (the commanded range, a little below the top edge) and half range arc
	addRDSimpleLine(nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil, arc(ppiR, -ppiArcs.aRange, ppiArcs.aRange, 32))
	addRDSimpleLine(nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil, arc(ppiR / 2, -ppiMaxAz, ppiMaxAz, 32))

	-- the heading tape's own arc line
	addRDSimpleLine(nil, nil, nil, "PPI_Page", hcr.rw, nil, nil, nil, nil, arc(ppiArcs.tape, -ppiArcs.aTape, ppiArcs.aTape, 40))

	-- Range numbers. Each one sits on a holder that is turned to its azimuth, so the number is turned with the scope and follows the arc
	-- (same trick as the heading tape numbers).
	for side = -1, 1, 2 do
		local tag = (side < 0) and "L" or "R"

		addRDSimple("PPI_FullRange_Holder" .. tag, nil, {(360 - side * math.deg(ppiArcs.aRange - .08)) % 360}, "PPI_Page")
		addRDTextParam(nil, {0, ppiR - .05}, nil, "PPI_FullRange_Holder" .. tag, hcr.rw, nil, nil, nil, "RDRFullRange", align.CC)

		addRDSimple("PPI_HalfRange_Holder" .. tag, nil, {(360 - side * 54) % 360}, "PPI_Page")
		addRDTextParam(nil, {0, ppiR / 2 - .045}, nil, "PPI_HalfRange_Holder" .. tag, hcr.rw, nil, nil, nil, "RDRHalfRange", align.CC)
	end


	-- ========== Bearing scale along the top ==========
	-- The scale turns with HEADING (degrees). Ticks every 10 degrees, a number every 30 (27 = 270).
	-- Invisible mask so the scale is cut off at the sides of the display (same idea as the B-scope's BScopecompassmask).
	addRDBox(
		"PPI_CompassMask", {0, (.9 + ppiArcs.tape + .13) / 2}, nil, "PPI_Page", hcr.rw, lvls.mask, nil, nil,
		ppiArcs.tapeHalfW * 2, ppiArcs.tape + .13 - .9, nil, true
	)

	for b = 0, 350, 10 do
		local long = (b % 30 == 0)

		-- a tick for bearing b sits (b - heading) to the right of the nose, which on screen is a turn of (heading - b) counter-clockwise
		addRDSimpleLine(
			nil, nil, {(360 - b) % 360}, "PPI_Page", nil, lvls.mask, {"HEADING"}, {{ctrl.rotate, 0, rad(1)}}, nil,
			{{0, ppiArcs.tape}, {0, ppiArcs.tape + (long and .04 or .025)}}
		)
	end

	for b = 0, 330, 30 do
		local label = (b == 0) and "36" or string.format("%02d", math.floor(b / 10 + .5))
		local turner = "PPI_Scale_Turner" .. b

		addRDSimple(turner, nil, {(360 - b) % 360}, "PPI_Page", nil, nil, {"HEADING"}, {{ctrl.rotate, 0, rad(1)}})
		-- turned back by the same amount so the number stays upright
		addRDText(
			nil, {0, ppiArcs.tape + .065}, {b}, turner, nil, lvls.mask, {"HEADING"}, {{ctrl.rotate, 0, -rad(1)}}, label, align.CC, nil,
			newFonts["MFD_MFDFGGray"]
		)
	end

	-- next waypoint (same symbol as on the B-scope tape): nextWPRDAzUnclamped is heading minus the bearing to it, same as the HEADING ticks
	addRDSimple("PPI_Waypoint", nil, nil, "PPI_Page", nil, nil, {"nextWPRDAzUnclamped"}, {{ctrl.rotate, 0, rad(1)}})
	addRDBox(nil, {0, ppiArcs.tape - .045}, nil, "PPI_Waypoint", nil, lvls.mask, nil, nil, .009, .06, materials["blue"])
	addRDBox(nil, {-.015, ppiArcs.tape - .055}, nil, "PPI_Waypoint", nil, lvls.mask, nil, nil, .009, .03, materials["blue"])
	addRDBox(nil, {.015, ppiArcs.tape - .055}, nil, "PPI_Waypoint", nil, lvls.mask, nil, nil, .009, .03, materials["blue"])


	-- ========== Contacts ==========
	-- Friendly track: green house + a line showing where it is heading (relHdg = clockwise from our nose)
	local function friendlyContact(n)
		local S = "FILTERED_CONTACT_" .. suffix(n)
		local name = "PPI_Contact_Friendly" .. suffix(n)
		local s = normContactScale

		addRDMeshPoly(
			name, nil, nil, "PPI_Page", hcr.rw, nil,
			{S .. "PPIX", S .. "PPIY", S .. "FRIENDLY", S .. "isFresh", S .. "PPIX", S .. "relHdg"},
			{{ctrl.moveX, 0, ppiGain}, {ctrl.moveY, 1, ppiGain}, {ctrl.compareNum, 2, 1}, {ctrl.compareNum, 3, 1}, {ctrl.inRange, 4, -ppiXLim, ppiXLim}, {ctrl.rotate, 5, -1}},
			{{-s, s}, {s, s}, {s, -s}, {-s, -s}, {0, s * 2}}, {0, 4, 1, 0, 1, 2, 0, 2, 3}, materials["MFDGreen"]
		)
		-- the house turns to relHdg, so the line (its child) turns with it
		addRDSimpleLine(nil, nil, nil, name, hcr.rw, nil, nil, nil, nil, {{0, 0}, {0, .06}}, materials["MFDGreen"])
	end

	-- the line that shows 30 seconds of travel: turned to relHdg, its length is PPIVelvec
	local function velocityLine(parent, S)
		addRDSimpleLine(
			nil, nil, nil, parent, hcr.rw, nil, {S .. "relHdg", S .. "PPIVelvec", S .. "FRIENDLY"},
			{{ctrl.rotate, 0, -1}, {ctrl.setPoint, 1, 1, 1, 0, ppiGain}, colour(2)}, nil, nil, materials["MFDDayYellow"]
		)
	end

	-- Unknown / hostile track: yellow circle, velocity line, altitude
	local function enemyContact(n)
		local S = "FILTERED_CONTACT_" .. suffix(n)
		local name = "PPI_Contact_Enemy" .. suffix(n)

		addRDSimple(
			name, nil, nil, "PPI_Page", hcr.rw, nil,
			{"RADAR_MODE", S .. "FRIENDLY", S .. "PPIX", S .. "PPIY", S .. "FRESH", S .. "PPIX"},
			{{ctrl.inRange, 0, .9, 2.9}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, ppiGain}, {ctrl.moveY, 3, ppiGain}, {ctrl.compareNum, 4, 1}, {ctrl.inRange, 5, -ppiXLim, ppiXLim}}
		)
		addRDCircle(
			nil, nil, nil, name, hcr.rw, nil, {S .. "FRIENDLY"}, {colour(0)}, enemyNormRadius, 0, 360, 10, materials["MFDDayYellow"]
		)
		velocityLine(name, S)
		addRDTextParam(
			nil, {0, -.04}, nil, name, hcr.rw, nil, {S .. "FRIENDLY"}, {colour(0)}, S .. "altK", nil, {"%.0f"}, strdefs["half"],
			newFonts["MFD_MFDDayYellow"]
		)
	end

	-- Priority target k (always the same group as PRIORITY_CONTACT_0k_*): bigger circle, the cross on number 1, altitude and the number
	local function priorityContact(k)
		local S = "PRIORITY_CONTACT" .. suffix(k)
		local name = "PPI_Contact_Priority" .. suffix(k)

		addRDSimple(
			name, nil, nil, "PPI_Page", hcr.rw, nil,
			{"RADAR_MODE", S .. "FRIENDLY", S .. "PPIX", S .. "PPIY", S .. "FRESH", S .. "PPIX"},
			{{ctrl.inRange, 0, .9, 2.9}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, ppiGain}, {ctrl.moveY, 3, ppiGain}, {ctrl.compareNum, 4, 1}, {ctrl.inRange, 5, -ppiXLim, ppiXLim}}
		)
		addRDCircle(
			nil, nil, nil, name, hcr.rw, nil, {S .. "FRIENDLY"}, {colour(0)}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
		)

		-- The cross only shows on priority 1 (the target S11 locks).
		for r = 0, 1 do
			addRDSimpleLine(
				nil, nil, {45 + 90 * r}, name, hcr.rw, nil, {S .. "FRIENDLY", S .. "priority"},
				{colour(0), {ctrl.compareNum, 1, 1}}, nil, {{-.04}, {.04}}, materials["MFDDayYellow"]
			)
		end

		velocityLine(name, S)
		addRDTextParam(
			nil, {0, -.04}, nil, name, hcr.rw, nil, {S .. "FRIENDLY"}, {colour(0)}, S .. "altK", nil, {"%.0f"}, strdefs["half"],
			newFonts["MFD_MFDDayYellow"]
		)
		addRDTextParam(
			nil, {.045, .045}, nil, name, hcr.rw, nil, {S .. "FRIENDLY"}, {colour(0)}, S .. "priority", nil, {"%.0f"}, strdefs["half"],
			newFonts["MFD_MFDDayYellow"]
		)
	end

	for n = 1, 99 do
		friendlyContact(n)
		enemyContact(n)
	end

	for k = 1, 4 do
		priorityContact(k)
	end

	-- STT target (the radar's own RADAR_STT_* params, the position is already stopped at the display edge)
	local STT = "RADAR_STT_"

	addRDSimple(
		"PPI_Contact_STT", nil, nil, "PPI_Page", hcr.rw, nil,
		{"RADAR_MODE", STT .. "FRIENDLY", STT .. "PPIX", STT .. "PPIY"},
		{{ctrl.compareNum, 0, 3}, {ctrl.inRange, 1, -1.1, 0.1}, {ctrl.moveX, 2, ppiGain}, {ctrl.moveY, 3, ppiGain}}
	)
	addRDCircle(
		nil, nil, nil, "PPI_Contact_STT", hcr.rw, nil, {STT .. "FRIENDLY"}, {colour(0)}, AirContactScale, 0, 360, 15, materials["MFDDayYellow"]
	)
	for r = 0, 1 do
		addRDSimpleLine(
			nil, nil, {45 + 90 * r}, "PPI_Contact_STT", hcr.rw, nil, {STT .. "FRIENDLY"}, {colour(0)}, nil, {{-.04}, {.04}},
			materials["MFDDayYellow"]
		)
	end
	velocityLine("PPI_Contact_STT", STT)


	-- ========== Cursor ==========
	-- Same cross as the B-scope cursor. It follows the same hat / slew input, the position comes from Cursor_X / Cursor_Y (see radar.ppiUpdate).
	addRDMeshPoly(
		nil, nil, nil, "PPI_Page", hcr.rw, nil, {"PPI_Cursor_X", "PPI_Cursor_Y"},
		{{ctrl.moveX, 0, ppiGain}, {ctrl.moveY, 1, ppiGain}},
		{{-.004, -.07}, {.004, -.07}, {-.004, -.02}, {.004, -.02}, {-.004, .02}, {.004, .02}, {-.004, .07}, {.004, .07}, {-.004, -.004}, {.004, -.004}, {-.004, .004}, {.004, .004}, {-.074, -.004},
			{-.018, -.004}, {-.074, .004}, {-.018, .004}, {.074, .004}, {.018, .004}, {.074, -.004}, {.018, -.004}
		}, {0, 1, 2, 3, 2, 1, 4, 5, 6, 7, 6, 5, 8, 9, 10, 11, 10, 9, 12, 13, 14, 15, 14, 13, 16, 17, 18, 19, 18, 17}, materials["black"]
	)

	-- ========== Mode text ==========
	-- Last in this block so it is drawn on top of the scope. hcr.rw on every one so the layers under it can't hide it.
	addRDText(nil, {0, 1.1}, nil, "PPI_Page", hcr.rw, nil, {"BASE_SENSOR_WOW_LEFT_GEAR"}, {{ctrl.compareNum, 0, 1}}, "WAIT", align.CC, strdefs.big, nil)
	addRDText(nil, {0, 1.1}, nil, "PPI_Page", hcr.rw, nil, {"ACMmode"}, {{ctrl.compareNum, 0, 1}}, "VERT", align.CC, strdefs.big, nil)
	addRDText(nil, {0, 1.1}, nil, "PPI_Page", hcr.rw, nil, {"ACMmode"}, {{ctrl.compareNum, 0, 2}}, "HOR", align.CC, strdefs.big, nil)
	addRDText(nil, {0, 1.1}, nil, "PPI_Page", hcr.rw, nil, {"ACMmode"}, {{ctrl.compareNum, 0, 3}}, "HUD", align.CC, strdefs.big, nil)
	addRDText(nil, {.6, .12}, nil, "PPI_Page", hcr.rw, nil, {"RADAR_MODE", "ACMmode"}, {{ctrl.compareNum, 0, 1}, {ctrl.compareNum, 1, 0}}, "XA", align.CC, strdefs.big, nil)
	addRDText(nil, {.6, .12}, nil, "PPI_Page", hcr.rw, nil, {"RADAR_MODE"}, {{ctrl.inRange, 0, 1.9, 3.1}}, "ST", align.CC, strdefs.big, nil)
end



-- ========== radar cursor ==========

addRDMeshPoly(
	nil, {0, -scpSize}, nil, "Scope_BG", hcr.rw, nil, {"Cursor_Y", "Cursor_X"},
	{{ctrl.moveY, 0, 0.0936}, {ctrl.moveX, 1, 0.083}},
	{{-.004, -.07}, {.004, -.07}, {-.004, -.02}, {.004, -.02}, {-.004, .02}, {.004, .02}, {-.004, .07}, {.004, .07}, {-.004, -.004}, {.004, -.004}, {-.004, .004}, {.004, .004}, {-.074, -.004},
		{-.018, -.004}, {-.074, .004}, {-.018, .004}, {.074, .004}, {.018, .004}, {.074, -.004}, {.018, -.004}
	}, {0, 1, 2, 3, 2, 1, 4, 5, 6, 7, 6, 5, 8, 9, 10, 11, 10, 9, 12, 13, 14, 15, 14, 13, 16, 17, 18, 19, 18, 17}, materials["black"]
)