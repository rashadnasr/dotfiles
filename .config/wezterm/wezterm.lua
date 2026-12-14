-- ============================================================================
--  WezTerm configuration  ->  save as ~/.config/wezterm/wezterm.lua
-- ============================================================================
local wezterm = require 'wezterm'
local mux     = wezterm.mux
local act     = wezterm.action
local config  = wezterm.config_builder()

-- ============================================================================
--  USER TOGGLES  (the things you are most likely to want to change)
-- ============================================================================
local use_tabs       = false        -- true = show tab bar, false = tabs disabled
local start_mode     = 'fullscreen'  -- 'maximized' (respects WM) | 'fullscreen' | 'normal'
local use_wayland    = false        -- false = run via XWayland so KWin draws the
                                    --   titlebar and applies its window rules.
                                    -- true  = native Wayland (client-side decorations)
local follow_plasma  = true         -- true = build colours from Plasma's color scheme

-- ============================================================================
--  GENERAL
-- ============================================================================
config.enable_wayland            = use_wayland
config.scrollback_lines          = 10000
config.audible_bell              = 'SystemBeep'
config.check_for_updates         = false
config.automatically_reload_config = true
config.adjust_window_size_when_changing_font_size = false  -- keep window size when zooming

-- ============================================================================
--  STARTUP  (start maximized/fullscreen but still behave like a normal window)
-- ============================================================================
-- 'maximized' keeps the window manager's titlebar, borders, rules and shortcuts
-- intact. 'fullscreen' hides decorations until you toggle it back (F11).
wezterm.on('gui-startup', function(cmd)
  local _, _, window = mux.spawn_window(cmd or {})
  local gui = window:gui_window()
  if start_mode == 'maximized' then
    gui:maximize()
  elseif start_mode == 'fullscreen' then
    gui:toggle_fullscreen()
  end
end)

-- ============================================================================
--  FONT
-- ============================================================================
-- If the font isn't found, check the exact name with: fc-list | grep -i jetbrains
-- (the monospaced-only variant is called "JetBrainsMono Nerd Font Mono")
config.font      = wezterm.font 'JetBrainsMono Nerd Font'
config.font_size = 16.0
config.warn_about_missing_glyphs = false

-- ============================================================================
--  WINDOW  (decorations, opacity, padding)
-- ============================================================================
config.window_decorations = 'TITLE | RESIZE'   -- let the WM draw its normal frame
config.window_background_opacity = 0.85

-- Optional: blur behind the transparent window on KDE (Wayland only, recent builds)
-- config.kde_window_background_blur = true

config.window_padding = { left = 8, right = 8, top = 6, bottom = 6 }

-- ============================================================================
--  TABS
-- ============================================================================
config.enable_tab_bar               = use_tabs
config.hide_tab_bar_if_only_one_tab = true
config.use_fancy_tab_bar            = false
config.tab_bar_at_bottom            = false

-- ============================================================================
--  COLORS  (follow Plasma's color scheme when available)
-- ============================================================================
-- WezTerm cannot read Plasma's theme directly, so we parse ~/.config/kdeglobals
-- (where Plasma stores the active color scheme) and map it to terminal colors.
-- If the file or keys are missing, a built-in fallback palette is used.

local kdeglobals = wezterm.home_dir .. '/.config/kdeglobals'

-- Re-evaluate the config automatically when you change the Plasma color scheme
wezterm.add_to_config_reload_watch_list(kdeglobals)

local function rgb_to_hex(value)
  local r, g, b = value:match '^(%d+),%s*(%d+),%s*(%d+)'
  if not r then return nil end
  return string.format('#%02x%02x%02x', tonumber(r), tonumber(g), tonumber(b))
end

local function read_plasma_colors()
  local f = io.open(kdeglobals, 'r')
  if not f then return nil end

  local sections, current = {}, nil
  for line in f:lines() do
    local name = line:match '^%[(.-)%]$'
    if name then
      current = name
    elseif current and current:match '^Colors:' then
      local key, value = line:match '^(%w+)=(.+)$'
      local hex = value and rgb_to_hex(value)
      if key and hex then
        sections[current] = sections[current] or {}
        sections[current][key] = hex
      end
    end
  end
  f:close()

  local view, sel = sections['Colors:View'], sections['Colors:Selection']
  if not (view and view.BackgroundNormal and view.ForegroundNormal) then
    return nil
  end
  sel = sel or {}

  -- Semantic Plasma colors -> ANSI colors
  local red     = view.ForegroundNegative or '#da4453'
  local green   = view.ForegroundPositive or '#27ae60'
  local yellow  = view.ForegroundNeutral  or '#f67400'
  local blue    = view.ForegroundLink     or '#3daee9'
  local magenta = view.ForegroundVisited  or '#9b59b6'
  local cyan    = view.ForegroundActive   or '#1abc9c'

  return {
    foreground   = view.ForegroundNormal,
    background   = view.BackgroundNormal,
    cursor_bg    = view.DecorationFocus or view.ForegroundNormal,
    cursor_fg    = view.BackgroundNormal,
    cursor_border = view.DecorationFocus or view.ForegroundNormal,
    selection_bg = sel.BackgroundNormal or view.DecorationFocus or '#3daee9',
    selection_fg = sel.ForegroundNormal or '#ffffff',
    ansi    = { '#232627', red, green, yellow, blue, magenta, cyan, '#fcfcfc' },
    brights = { '#7f8c8d', red, green, yellow, blue, magenta, cyan, '#ffffff' },
  }
end

-- Fallback palette (Breeze-dark like) used if Plasma colors can't be read
local fallback_colors = {
  foreground   = '#fcfcfc',
  background   = '#1b1e20',
  cursor_bg    = '#3daee9',
  cursor_fg    = '#1b1e20',
  cursor_border = '#3daee9',
  selection_bg = '#3daee9',
  selection_fg = '#ffffff',
  ansi    = { '#232627', '#ed1515', '#11d116', '#f67400', '#1d99f3', '#9b59b6', '#1abc9c', '#fcfcfc' },
  brights = { '#7f8c8d', '#c0392b', '#1cdc9a', '#fdbc4b', '#3daee9', '#8e44ad', '#16a085', '#ffffff' },
}

config.colors = (follow_plasma and read_plasma_colors()) or fallback_colors

-- ============================================================================
--  CURSOR
-- ============================================================================
config.default_cursor_style = 'BlinkingBar'   -- 'BlinkingBlock' is even more visible
config.cursor_thickness     = '3px'            -- bar thickness (default is ~1px)
config.cursor_blink_rate    = 600              -- ms per blink cycle half (default 800)

-- White cursor, overriding the Plasma/fallback colors set above
config.colors.cursor_bg     = '#ffffff'
config.colors.cursor_border = '#ffffff'
config.colors.cursor_fg     = '#000000'        -- text color under a block cursor

-- ============================================================================
--  MOUSE
-- ============================================================================
-- Left drag        : select + highlight text
-- Left click       : open URL under the cursor
-- Right click      : copy current selection to the clipboard
-- Middle click     : paste the clipboard
-- CTRL + wheel     : zoom in / out
-- (Inside mouse-aware apps like tmux/vim hold SHIFT to use these bindings.)

-- Make URLs clickable (http(s), mailto, file:// etc.)
config.hyperlink_rules = wezterm.default_hyperlink_rules()

config.mouse_bindings = {
  -- ---- Selection (left button) ---------------------------------------------
  { event = { Down = { streak = 1, button = 'Left' } }, mods = 'NONE',
    action = act.SelectTextAtMouseCursor 'Cell' },
  { event = { Down = { streak = 2, button = 'Left' } }, mods = 'NONE',
    action = act.SelectTextAtMouseCursor 'Word' },
  { event = { Down = { streak = 3, button = 'Left' } }, mods = 'NONE',
    action = act.SelectTextAtMouseCursor 'Line' },

  { event = { Drag = { streak = 1, button = 'Left' } }, mods = 'NONE',
    action = act.ExtendSelectionToMouseCursor 'Cell' },
  { event = { Drag = { streak = 2, button = 'Left' } }, mods = 'NONE',
    action = act.ExtendSelectionToMouseCursor 'Word' },
  { event = { Drag = { streak = 3, button = 'Left' } }, mods = 'NONE',
    action = act.ExtendSelectionToMouseCursor 'Line' },

  -- ---- Left click: finish selection, or open the link under the cursor -----
  { event = { Up = { streak = 1, button = 'Left' } }, mods = 'NONE',
    action = act.CompleteSelectionOrOpenLinkAtMouseCursor 'PrimarySelection' },
  { event = { Up = { streak = 2, button = 'Left' } }, mods = 'NONE',
    action = act.CompleteSelection 'PrimarySelection' },
  { event = { Up = { streak = 3, button = 'Left' } }, mods = 'NONE',
    action = act.CompleteSelection 'PrimarySelection' },

  -- ---- Right click: copy selection (does nothing if nothing is selected) ---
  { event = { Down = { streak = 1, button = 'Right' } }, mods = 'NONE',
    action = wezterm.action_callback(function(window, pane)
      local selection = window:get_selection_text_for_pane(pane)
      if selection and selection ~= '' then
        window:perform_action(act.CopyTo 'ClipboardAndPrimarySelection', pane)
      end
    end) },

  -- ---- Middle click: paste clipboard ---------------------------------------
  { event = { Down = { streak = 1, button = 'Middle' } }, mods = 'NONE',
    action = act.PasteFrom 'Clipboard' },

  -- ---- CTRL + mouse wheel: zoom --------------------------------------------
  { event = { Down = { streak = 1, button = { WheelUp = 1 } } }, mods = 'CTRL',
    action = act.IncreaseFontSize },
  { event = { Down = { streak = 1, button = { WheelDown = 1 } } }, mods = 'CTRL',
    action = act.DecreaseFontSize },
}

-- ============================================================================
--  KEY BINDINGS
-- ============================================================================
config.keys = {
  -- Copy / paste
  { key = 'C', mods = 'CTRL|SHIFT', action = act.CopyTo 'Clipboard' },
  { key = 'V', mods = 'CTRL|SHIFT', action = act.PasteFrom 'Clipboard' },

  -- Zoom (keyboard equivalents of CTRL + wheel)
  { key = '=', mods = 'CTRL', action = act.IncreaseFontSize },
  { key = '-', mods = 'CTRL', action = act.DecreaseFontSize },
  { key = '0', mods = 'CTRL', action = act.ResetFontSize },

  -- Toggle true fullscreen on demand
  { key = 'F11', mods = 'NONE', action = act.ToggleFullScreen },

  -- Close the terminal (quits WezTerm and all its windows, no confirmation)
  { key = 'q', mods = 'SUPER', action = act.CloseCurrentPane { confirm = false } },
}

-- Tab shortcuts are only added when tabs are enabled
if use_tabs then
  local tab_keys = {
    { key = 't',   mods = 'CTRL|SHIFT', action = act.SpawnTab 'CurrentPaneDomain' },
    { key = 'w',   mods = 'CTRL|SHIFT', action = act.CloseCurrentTab { confirm = true } },
    { key = 'Tab', mods = 'CTRL',       action = act.ActivateTabRelative(1) },
    { key = 'Tab', mods = 'CTRL|SHIFT', action = act.ActivateTabRelative(-1) },
  }
  for _, k in ipairs(tab_keys) do
    table.insert(config.keys, k)
  end
end

-- ============================================================================
return config
