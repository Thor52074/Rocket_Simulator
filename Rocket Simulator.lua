-- 2D Text‐Only Rocket Simulator with Creative, Career & Map View

math.randomseed(os.time())

-- MAP BOUNDS
local MIN_X, MAX_X = 0, 100
local MIN_Y, MAX_Y = 0, 100

-- VIEWPORT SETTINGS
local VIEW_W, VIEW_H = 40, 20
local HALF_W,   HALF_H = VIEW_W//2, VIEW_H//2

-- CELESTIAL BODIES
local EARTH = { name="Earth", x=50, y=0,  r=20, char="E" }
local BODIES = {
  { name="Moon", d=40, r=10, char="M" },
  { name="Mars", d=90, r=15, char="R" },
}

-- ROCKET TEMPLATES
local ROCKET_TEMPLATES = {
  Starter  = { name="Starter",  fuel=   4,    char="S" },
  Falcon   = { name="Falcon",   fuel=  35,    char="O" },
  Soyuz    = { name="Soyuz",    fuel=  70,    char="@" },
  Starship = { name="Starship", fuel= 120,    char="*" },
  Apollo   = { name="Apollo",   fuel= 250,    char="#" },
  Quantum  = { name="Quantum",  fuel=math.huge, char="Q" },
}
local UNLOCK_SEQUENCE = {
  "Starter", "Falcon", "Soyuz", "Starship", "Apollo", "Quantum"
}

-- CAREER MISSIONS (added id=6 “Apollo 11”)
local MISSIONS = {
  { id=1, name="Launch & Return", unlock="Falcon",
  check=function(s) return s.leftEarth and s.returnedEarth end },
  { id=2, name="Land on the Moon", unlock="Soyuz",
    check=function(s) return s.onSurface["Moon"] end },
  { id=3, name="Moon Round-Trip", unlock="Starship",
    check=function(s) return s.onSurface["Moon"] and s.returnedAfter["Moon"] end },
  { id=4, name="Land on Mars", unlock="Apollo",
    check=function(s) return s.onSurface["Mars"] end },
  { id=5, name="Mars Round-Trip", unlock="Quantum",
    check=function(s) return s.onSurface["Mars"] and s.returnedAfter["Mars"] end },
  { id=6, name="Apollo 11", unlock=nil,
    check=function(s) return s.rocketName == "Apollo" and s.enteredAstroOnMoon == true and s.returnedAfter["Moon"] == true end },
}

-- SESSION STATE
local unlockedRockets   = { Starter=true }
local completedMissions = {}

-- UTILITIES
local function dist(x1,y1, x2,y2)
  return math.sqrt((x2-x1)^2 + (y2-y1)^2)
end

local function clearScreen()
  if package.config:sub(1,1) == "\\" then os.execute("cls")
  else os.execute("clear") end
end

-- PLACE CELESTIAL BODIES RANDOMLY
local function placeBodies()
  for _, b in ipairs(BODIES) do
    while true do
      local a  = math.random() * 2 * math.pi
      local bx = EARTH.x + math.cos(a) * b.d
      local by = EARTH.y + math.sin(a) * b.d
      if bx>=MIN_X and bx<=MAX_X and by>=MIN_Y and by<=MAX_Y then
        b.x, b.y = math.floor(bx+0.5), math.floor(by+0.5)
        break
      end
    end
  end
  rebuildRingCache()
end

-- COLLISION & SURFACE DETECTION
local RING_CELLS = {}
local BODY_BY_NAME = { Earth = EARTH }
for _, b in ipairs(BODIES) do BODY_BY_NAME[b.name] = b end

local function allBodies()
  local list = { EARTH }
  for _, b in ipairs(BODIES) do list[#list + 1] = b end
  return list
end

function rebuildRingCache()
  RING_CELLS = {}
  for _, b in ipairs(allBodies()) do
    local cells = {}
    for deg = 0, 359 do
      local rad = math.rad(deg)
      local xx = math.floor(b.x + math.cos(rad) * b.r + 0.5)
      local yy = math.floor(b.y + math.sin(rad) * b.r + 0.5)
      if xx >= MIN_X and xx <= MAX_X and yy >= MIN_Y and yy <= MAX_Y then
        cells[xx .. "," .. yy] = true
      end
    end
    RING_CELLS[b.name] = cells
  end
end

local function isOnRing(body, x, y)
  local c = RING_CELLS[body.name]
  return c and c[x .. "," .. y] or false
end

local function whichSurface(x, y)
  for _, b in ipairs(allBodies()) do
    if isOnRing(b, x, y) then return b.name end
  end
  return nil
end

local function isInsideAnyPlanet(x, y)
  for _, b in ipairs(allBodies()) do
    if not isOnRing(b, x, y) and dist(x, y, b.x, b.y) < b.r then
      return true
    end
  end
  return false
end

-- BUILD A RING OF INTEGER COORDS AROUND A BODY
local function buildRing(body)
  local seen, ring = {}, {}
  for deg=0,359 do
    local rad = math.rad(deg)
    local xx  = math.floor(body.x + math.cos(rad)*body.r + 0.5)
    local yy  = math.floor(body.y + math.sin(rad)*body.r + 0.5)
    local key = xx..","..yy
    if not seen[key] and xx>=MIN_X and xx<=MAX_X and yy>=MIN_Y and yy<=MAX_Y then
      seen[key] = true
      ring[#ring+1] = { x=xx, y=yy, a=rad }
    end
  end
  table.sort(ring, function(a,b) return a.a < b.a end)
  return ring
end

-- DRAW FULL 101×101 MAP
local function drawMap(rocket, astroMode, astro)
  local grid = {}
  for yy=MIN_Y,MAX_Y do
    grid[yy] = {}
    for xx=MIN_X,MAX_X do
      grid[yy][xx] = "."
    end
  end

  local function drawCirc(b)
    for deg=0,359 do
      local rad = math.rad(deg)
      local xx  = math.floor(b.x + math.cos(rad)*b.r + 0.5)
      local yy  = math.floor(b.y + math.sin(rad)*b.r + 0.5)
      if xx>=MIN_X and xx<=MAX_X and yy>=MIN_Y and yy<=MAX_Y then
        grid[yy][xx] = b.char
      end
    end
  end

  drawCirc(EARTH)
  for _,b in ipairs(BODIES) do drawCirc(b) end

  if rocket.x then grid[rocket.y][rocket.x] = rocket.char end
  if astroMode then grid[astro.y][astro.x] = "A" end

  for yy=MAX_Y,MIN_Y,-1 do
    io.write(table.concat(grid[yy], "") .. "\n")
  end
end

-- DRAW 40×20 VIEWPORT
local function drawViewport(rocket, astroMode, astro)
  local cx = astroMode and astro.x or rocket.x
  local cy = astroMode and astro.y or rocket.y
  local minX = math.max(MIN_X, math.min(MAX_X - VIEW_W + 1, cx - HALF_W))
  local minY = math.max(MIN_Y, math.min(MAX_Y - VIEW_H + 1, cy - HALF_H))
  local maxX, maxY = minX + VIEW_W - 1, minY + VIEW_H - 1

  for y = maxY, minY, -1 do
    local row = {}
    for x = minX, maxX do
      local ch = "."
      local surf = whichSurface(x, y)
      if surf and BODY_BY_NAME[surf] then
        ch = BODY_BY_NAME[surf].char
      end
      if rocket.x==x and rocket.y==y then ch = rocket.char end
      if astroMode and astro.x==x and astro.y==y then ch = "A" end
      row[#row+1] = ch
    end
    io.write(table.concat(row), "\n")
  end
end

-- UNLOCKED ROCKETS LIST FOR CAREER MENU
local function unlockedRocketsList()
  local list = {}
  for _,name in ipairs(UNLOCK_SEQUENCE) do
    if unlockedRockets[name] then
      list[#list+1] = name
    end
  end
  return list
end

-- FINALIZE CAREER MISSION
local function finalizeMission(mId, state)
  local m = MISSIONS[mId]
  local ok = m.check(state)

  if completedMissions[m.id] then
    print(("Mission '%s' already completed."):format(m.name))
  elseif ok then
    completedMissions[m.id] = true
    if m.unlock then
      unlockedRockets[m.unlock] = true
      print(("Mission '%s' complete! Unlocked: %s"):format(m.name, m.unlock))
    else
      print(("Mission '%s' complete!"):format(m.name))
    end
  else
    print(("Mission '%s' failed. Try again."):format(m.name))
  end

  print("Press ENTER to continue.")
  io.read()
end

-- CORE SIMULATION LOOP
local function runSimulation(isCareer, rocketName, missionId)
  placeBodies()
  rebuildRingCache()
  local tpl    = ROCKET_TEMPLATES[rocketName]
  local rocket = {
    name = tpl.name,
    fuel = tpl.fuel,
    char = tpl.char,
    x    = EARTH.x,
    y    = EARTH.y + EARTH.r
  }

  -- track Apollo-11 flags here
  local state = {
    inFlight          = false,
    onSurface         = { Earth=true, Moon=false, Mars=false },
    returnedAfter     = { Moon=false, Mars=false },
    rocketName        = tpl.name,
    enteredAstroOnMoon= false,
    hasLaunchedAndReturned = false,
    leftEarth     = false,
    returnedEarth = false,
  }

  local astro     = { x=0, y=0, body=nil, ring=nil, idx=1 }
  local astroMode = false
  local mapView   = false

  while true do
    clearScreen()
    if mapView then
      drawMap(rocket, astroMode, astro)
    else
      drawViewport(rocket, astroMode, astro)
    end

    io.write(string.rep("-", (mapView and (MAX_X-MIN_X+1) or VIEW_W)) .. "\n")
    if astroMode then
      io.write("Mode: Astronaut  ")
    else
      local fstr = (rocket.fuel==math.huge) and "∞" or tostring(rocket.fuel)
      io.write(("Mode: Rocket [%s]  Fuel:%s  "):format(rocket.name, fstr))
    end

    if isCareer then
      local m   = MISSIONS[missionId]
      local ok  = m.check(state) and "[Done]" or "[In Progress]"
      io.write(("Mission: %s %s  "):format(m.name, ok))
    end

    if mapView then
      io.write("[F] Back to View  [Q] Quit\n")
    else
      local extra = isCareer and ", [R] End" or ""
      io.write("[W/A/S/D] Move  [E] Enter/Exit  [F] Map  [Q] Quit" .. extra .. "\n")
    end

    local cmd = (io.read() or ""):lower()
    if cmd == "q" then return end
    if isCareer and not astroMode and cmd == "r" then
      finalizeMission(missionId, state)
      return
    end

    if cmd == "f" then mapView = not mapView; goto CONT end
    if mapView then goto CONT end

    -- embark/disembark
    if cmd == "e" then
      if not astroMode then
        local surf = whichSurface(rocket.x, rocket.y)
        if surf then
          -- flag if we disembarked on the Moon
          if surf == "Moon" then
            state.enteredAstroOnMoon = true
          end
          astroMode  = true
          astro.body = surf
          local body = (surf=="Earth" and EARTH)
                     or (surf=="Moon"  and BODIES[1])
                     or                       BODIES[2]
          astro.ring = buildRing(body)
          for i,p in ipairs(astro.ring) do
            if p.x==rocket.x and p.y==rocket.y then astro.idx=i; break end
          end
          astro.x, astro.y = astro.ring[astro.idx].x, astro.ring[astro.idx].y
        end
      else
        if astro.x==rocket.x and astro.y==rocket.y then
          astroMode = false
        end
      end
      goto CONT
    end

    -- movement
    if not astroMode then
      -- rocket flight
      local dx,dy = 0,0
      local c = cmd:sub(1,1)
      if c=="w" then dy= 1 elseif c=="s" then dy=-1
      elseif c=="d" then dx= 1 elseif c=="a" then dx=-1 end

      if (dx~=0 or dy~=0) and rocket.fuel>0 then
        local nx,ny = rocket.x+dx, rocket.y+dy
        if nx>=MIN_X and nx<=MAX_X and ny>=MIN_Y and ny<=MAX_Y
           and not isInsideAnyPlanet(nx,ny)
        then
          rocket.x,rocket.y = nx,ny
          if rocket.fuel~=math.huge then rocket.fuel = rocket.fuel - 1 end
        end
      end

      -- career flags
      if isCareer then
        local surf = whichSurface(rocket.x, rocket.y)
        if not state.inFlight and not surf then
          state.inFlight = true
        end
        -- Detect lift-off from Earth
        if state.onSurface["Earth"] and not surf then
         state.leftEarth = true
        end
        -- Detect landing back on Earth
        if surf == "Earth" and state.leftEarth then
         state.returnedEarth = true
        end
        if surf then
          state.onSurface[surf] = true
          if surf=="Earth" then
            if state.onSurface["Moon"] then
              state.returnedAfter["Moon"] = true
            end
            if state.onSurface["Mars"] then
              state.returnedAfter["Mars"] = true
            end
          end
        end
      end

    else
      -- astronaut (ring) movement
      local key = cmd:sub(1,1)
      local body = (astro.body=="Earth" and EARTH)
                 or (astro.body=="Moon"  and BODIES[1])
                 or                       BODIES[2]
      local angle = math.deg(math.atan2(
        astro.y - body.y,
        astro.x - body.x
      ))
      if angle < 0 then angle = angle + 360 end

      local step = 0
      if angle>=45  and angle<135 then
        if key=="a" then step= 1 elseif key=="d" then step=-1 end
      elseif angle>=135 and angle<225 then
        if key=="w" then step=-1 elseif key=="s" then step= 1 end
      elseif angle>=225 and angle<315 then
        if key=="a" then step=-1 elseif key=="d" then step= 1 end
      else
        if key=="w" then step= 1 elseif key=="s" then step=-1 end
      end

      if step~=0 then
        local n = #astro.ring
        astro.idx = ((astro.idx - 1 + step) % n) + 1
        astro.x, astro.y = astro.ring[astro.idx].x, astro.ring[astro.idx].y
      end
    end

    ::CONT::
  end
end

-- TELEMETRY MODE
local function telemetryMenu()
  placeBodies()
  rebuildRingCache()
  local x, y = EARTH.x, EARTH.y + EARTH.r
  while true do
    clearScreen()
    print(string.format("Current Position: (x=%d, y=%d)\n", x, y))
    local function nearestRim(body)
      local a  = math.atan2(y - body.y, x - body.x)
      local rx = math.floor(body.x + math.cos(a) * body.r + 0.5)
      local ry = math.floor(body.y + math.sin(a) * body.r + 0.5)
      return rx, ry
    end
    local ex,ey = nearestRim(EARTH)
    print(string.format("Earth Rim: (x=%d, y=%d)", ex, ey))
    local mx,my = nearestRim(BODIES[1])
    print(string.format("Moon  Rim: (x=%d, y=%d)", mx, my))
    local rx,ry = nearestRim(BODIES[2])
    print(string.format("Mars  Rim: (x=%d, y=%d)", rx, ry))

    print("\nMove with [W/A/S/D], [Q] quit")
    local cmd = (io.read() or ""):lower()
    if cmd=="q" then return end
    local dx, dy = 0,0
    if cmd=="w" then dy= 1 elseif cmd=="s" then dy=-1
    elseif cmd=="d" then dx= 1 elseif cmd=="a" then dx=-1 end
    local nx, ny = x+dx, y+dy
    if nx>=MIN_X and nx<=MAX_X
      and ny>=MIN_Y and ny<=MAX_Y
      and not isInsideAnyPlanet(nx, ny)
    then
      x, y = nx, ny
    end
  end
end

-- CREATIVE MODE MENU
local function creativeMenu()
  while true do
    clearScreen()
    print("== Creative Mode ==")
    local list = UNLOCK_SEQUENCE
    for i, name in ipairs(list) do
     local t = ROCKET_TEMPLATES[name]
     local f = (t.fuel == math.huge and "∞" or t.fuel)
     print(string.format("%d) %-8s Fuel:%s", i, name, f))
    end
    print("R) Return")
    io.write("> ")
    local sel = io.read()
    if not sel or sel:lower() == "r" then return end
    local idx = tonumber(sel)
    local chosen = list[idx]
    if chosen then
     runSimulation(false, chosen, nil)
    end
  end
end

-- CAREER MODE MENU
local function careerMenu()
  while true do
    clearScreen()
    print("== Career Mode ==")
    local rockets = unlockedRocketsList()
    for i, name in ipairs(UNLOCK_SEQUENCE) do
    local t = ROCKET_TEMPLATES[name]
    local f = (t.fuel == math.huge and "∞" or t.fuel)
    local locked = unlockedRockets[name] and "" or "[Locked]"
    -- Apollo suffix
    local displayName = name
    local extraPad = 0
    if name == "Apollo" and completedMissions[6] then
     displayName = displayName .. " – peak history"
     extraPad = 1
    end
    local line = string.format("%d) %-20s %-8s", i, displayName, locked) .. string.rep(" ", extraPad)
    if #line < 34 then
     line = line .. string.rep(" ", 34 - #line)
    end
   print(line .. "Fuel:" .. tostring(f))
    end
    print("R) Return"); io.write("> ")
    local sel = io.read()
    if not sel or sel:lower()=="r" then return end
    local ri = tonumber(sel)
    local selectedName = UNLOCK_SEQUENCE[ri]
    -- Prevent launch if rocket is still locked
    if not unlockedRockets[selectedName] then
     print("That rocket hasn’t been unlocked yet. Complete missions to unlock it.")
     print("Press ENTER to continue.")
     io.read()
     goto SKIP
    end
      -- select rocket, then mission
      clearScreen()
      print("Select Mission:")
      for _,m in ipairs(MISSIONS) do
      local ok = (m.id==1) or completedMissions[m.id-1]
      local st = completedMissions[m.id] and "[Done]"
               or ok and "[Open]" or "[Locked]"
      print(string.format("%d) %-20s %s", m.id, m.name, st))
      end
      print("R) Back")
      io.write("> ")
      local ms = io.read()
      if not ms or ms:lower()=="r" then goto SKIP end
      local mi, mm = tonumber(ms), MISSIONS[tonumber(ms)]
      if mm and ((mm.id==1) or completedMissions[mm.id-1]) then
        runSimulation(true, selectedName, mi)
      end
    ::SKIP::
    end
  end

-- MAIN MENU
local function mainMenu()
  while true do
    clearScreen()
    print("=== Rocket Simulator ===")
    print("1) Creative Mode")
    print("2) Career Mode")
    print("3) Telemetry Mode")
    print("4) Exit")
    io.write("> ")
    local sel = io.read()
    if not sel or sel=="4" then break end
    if sel=="1" then creativeMenu()
    elseif sel=="2" then careerMenu()
    elseif sel=="3" then telemetryMenu() end
  end
end

mainMenu()