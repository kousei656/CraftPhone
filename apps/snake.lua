-- SNAKE: arrow keys, or tap left/right/above/below the snake's head
local phone = ...

local W, TOP, BOTTOM = phone.width, 3, phone.height
local best = (phone.load() or {}).best or 0
local snake, dx, dy, nextX, nextY, apple, score, dead, timer

local function hits(x, y)
  for _, part in ipairs(snake) do
    if part[1] == x and part[2] == y then return true end
  end
end

local function newApple()
  repeat apple = { math.random(1, W), math.random(TOP, BOTTOM) } until not hits(apple[1], apple[2])
end

local function start()
  snake = { { 8, 10 }, { 7, 10 }, { 6, 10 } }
  dx, dy, nextX, nextY, score, dead = 1, 0, 1, 0, 0, false
  newApple()
  timer = os.startTimer(0.3)
end

local function steer(x, y)
  -- No turning straight back
  if x ~= -dx or y ~= -dy then nextX, nextY = x, y end
end

local function move()
  dx, dy = nextX, nextY
  local x, y = snake[1][1] + dx, snake[1][2] + dy
  if x < 1 or x > W or y < TOP or y > BOTTOM or hits(x, y) then
    dead = true
    if score > best then
      best = score
      phone.save({ best = best })
    end
    return
  end
  table.insert(snake, 1, { x, y })
  if x == apple[1] and y == apple[2] then
    score = score + 1
    newApple()
  else
    table.remove(snake)
  end
  timer = os.startTimer(math.max(0.12, 0.3 - score * 0.01))
end

start()
phone.open({
  title = "Snake",
  draw = function()
    phone.put(1, 2, "Score " .. score .. "  Best " .. best, colours.yellow)
    phone.put(apple[1], apple[2], " ", nil, colours.red)
    for i, part in ipairs(snake) do
      phone.put(part[1], part[2], " ", nil, i == 1 and colours.lime or colours.green)
    end
    if dead then
      phone.put(9, 10, " Game over ", colours.white, colours.red)
      phone.put(8, 12, " Play again ", colours.black, colours.lime)
      phone.button(8, 12, 19, 12, start)
    end
  end,
  event = function(event, a, b, c)
    if event == "timer" and a == timer and not dead then
      move()
    elseif event == "key" then
      if a == keys.up then steer(0, -1) elseif a == keys.down then steer(0, 1)
      elseif a == keys.left then steer(-1, 0) elseif a == keys.right then steer(1, 0) end
    elseif event == "mouse_click" and c > 1 and not dead then
      local x, y = b - snake[1][1], c - snake[1][2]
      if math.abs(x) > math.abs(y) then steer(x > 0 and 1 or -1, 0)
      elseif y ~= 0 then steer(0, y > 0 and 1 or -1) end
    end
  end,
})
