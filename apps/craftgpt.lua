-- CRAFTGPT: ask the AI on the data center owner's PC
local phone = ...

local chat = (phone.load() or {}).chat or {} -- { question, answer }, newest last
local waiting, problem = nil, nil

local function save() phone.save({ chat = chat }) end

-- The phone can only show simple letters
local function plain(text) return (tostring(text):gsub("[^\32-\126]", "")) end

phone.open({
  title = "craftGPT", stick = true,
  poll = function() -- runs beside the screen, so you can keep scrolling
    if not waiting or waiting.sent then return end
    waiting.sent = true
    local history = {}
    for i = math.max(1, #chat - 2), #chat do history[#history + 1] = { chat[i][1], chat[i][2] } end
    local answer, err = phone.askBrain({ question = waiting.question, history = history }, 45)
    if answer and type(answer.reply) == "string" then
      chat[#chat + 1] = { waiting.question, plain(answer.reply) }
      while #chat > 15 do table.remove(chat, 1) end
      save()
      problem = nil
    else
      problem = { waiting.question, tostring(answer and answer.err or err) }
    end
    waiting = nil
  end,
  lines = function()
    local lines = {}
    local function add(text, colour)
      for _, part in ipairs(phone.wrap(text, phone.width - 2)) do lines[#lines + 1] = { { 2, part, colour } } end
    end
    if #chat == 0 and not waiting and not problem then
      add("Hi! Ask me anything.", colours.lime)
      lines[#lines + 1] = {}
      add("I'm a small AI and I make mistakes, so check important things.", colours.lightGrey)
      lines[#lines + 1] = {}
      add("Don't type passwords or private things.", colours.lightGrey)
      return lines
    end
    if #chat > 0 then
      lines[1] = { { 2, "Start a new chat", colours.grey, function()
        chat, problem = {}, nil
        save()
      end } }
      lines[2] = {}
    end
    for _, entry in ipairs(chat) do
      add(entry[1], colours.cyan)
      add(entry[2], colours.white)
      lines[#lines + 1] = {}
    end
    if waiting then
      add(waiting.question, colours.cyan)
      add("Thinking" .. ("."):rep(math.floor(os.clock()) % 3 + 1), colours.grey)
    elseif problem then
      add(problem[1], colours.cyan)
      add(problem[2], colours.red)
    end
    return lines
  end,
  input = { text = "", hint = "Ask something", max = 300, submit = function(text)
    if waiting then return phone.notify("Still thinking...") end
    if not text:match("%S") then return end
    waiting, problem = { question = text }, nil
    return true
  end },
})
