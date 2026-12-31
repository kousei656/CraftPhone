# CraftPhone

A phone for CC:Tweaked pocket computers, with an app store and wireless updates.

## Put it on a phone

Use an advanced pocket computer with an ender modem and type:

    wget run https://raw.githubusercontent.com/YOURNAME/craftphone/main/install.lua

## Send an update

Change `phone.lua` or a file in `apps` and commit it. Phones check when they
start and every 30 minutes, and show the update in the App Store. GitHub can
take about 5 minutes to hand out a new version.

Never put passwords, keys or private links in this repository. It is public.

## Add an app

1. Put the code in `apps/myapp.lua`.
2. Add an entry with `"id": "myapp"` to `apps.json`.

The smallest app:

```lua
local phone = ...
phone.open({
  title = "Hello",
  lines = function()
    return { { { 2, "Hello, world!", colours.lime } } }
  end,
})
```

`lines` returns the rows on screen. Each row is a list of pieces:
`{ x, text, colour, function when tapped }`.

An app can also have:

- `input = { text = "", hint = "Type here", max = 50, submit = function(text) return true end }`
- `poll = function() end`: runs about once a second, use it for downloads
- `footer = { "Button", function() end }`
- `draw = function() end` and `event = function(event, a, b, c) end`: for games

Helpers: `phone.notify(text)`, `phone.back()`, `phone.save(table)`, `phone.load()`,
`phone.getJSON(url)`, `phone.encode(text)`, `phone.wrap(text, width)`,
`phone.put(x, y, text, colour, background)`, `phone.button(x1, y1, x2, y2, function)`,
`phone.width`, `phone.height`, `phone.myName()`.
