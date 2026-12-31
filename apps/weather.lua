-- WEATHER: data from open-meteo.com
local phone = ...

local saved = phone.load() or {}
local city = saved.city
local report, problem, nextLoad = nil, nil, 0

local SKY = {
  [0] = "Clear sky", "Mostly clear", "Partly cloudy", "Cloudy",
  [45] = "Fog", [48] = "Icy fog", [51] = "Light drizzle", [53] = "Drizzle", [55] = "Heavy drizzle",
  [56] = "Icy drizzle", [57] = "Icy drizzle", [61] = "Light rain", [63] = "Rain", [65] = "Heavy rain",
  [66] = "Freezing rain", [67] = "Freezing rain", [71] = "Light snow", [73] = "Snow", [75] = "Heavy snow",
  [77] = "Snow grains", [80] = "Showers", [81] = "Showers", [82] = "Heavy showers",
  [85] = "Snow showers", [86] = "Snow showers", [95] = "Thunderstorm", [96] = "Hail storm", [99] = "Hail storm",
}
local function degrees(value) return math.floor(value + 0.5) .. "\176C" end

local function loadWeather()
  report, problem = nil, nil
  local places = phone.getJSON("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" .. phone.encode(city))
  if not places then problem = "No internet right now" return end
  local place = places.results and places.results[1]
  if not place then problem = "City not found" return end
  local data = phone.getJSON("https://api.open-meteo.com/v1/forecast?latitude=" .. place.latitude
    .. "&longitude=" .. place.longitude
    .. "&current=temperature_2m,weather_code,wind_speed_10m"
    .. "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=4&timezone=auto")
  if not (data and data.current and data.daily) then problem = "No weather data" return end
  report = { place = place, now = data.current, days = data.daily }
end

phone.open({
  title = "Weather",
  poll = function()
    if city and os.clock() >= nextLoad then
      nextLoad = os.clock() + (problem and 30 or 900)
      loadWeather()
    end
  end,
  lines = function()
    if not city then return { { { 2, "Type a city below" } } } end
    if problem then return { { { 2, problem, colours.red } } } end
    if not report then return { { { 2, "Loading...", colours.grey } } } end
    local now, days = report.now, report.days
    local lines = {
      { { 2, report.place.name, colours.yellow } },
      { { 2, report.place.country or "", colours.grey } }, {},
      { { 2, degrees(now.temperature_2m) .. "  " .. (SKY[now.weather_code] or "") } },
      { { 2, "Wind " .. math.floor(now.wind_speed_10m + 0.5) .. " km/h", colours.lightGrey } }, {},
    }
    for i = 1, #days.time do
      lines[#lines + 1] = {
        { 2, i == 1 and "Today" or i == 2 and "Tomorrow" or days.time[i]:sub(6), colours.lightBlue },
        { 12, degrees(days.temperature_2m_min[i]) .. " to " .. degrees(days.temperature_2m_max[i]) },
      }
      lines[#lines + 1] = { { 2, SKY[days.weather_code[i]] or "", colours.lightGrey } }
    end
    return lines
  end,
  input = { text = "", hint = "Change city", max = 40, submit = function(text)
    city, report, problem, nextLoad = text, nil, nil, 0
    phone.save({ city = city })
    return true
  end },
})
