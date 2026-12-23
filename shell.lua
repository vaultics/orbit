-- orbit's part of the Hyprland config. The Hyprland config loads it from
-- ~/.config/ricequark/shell.lua (install.sh copies it there).

-- Power menu: SUPER+Escape opens it, again closes it. unbind first: the base config may
-- bind the same key to its own menu, and both would open.
hl.unbind("SUPER + Escape")
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs ipc -c orbit call power toggle"))

-- Blur the desktop behind the power menu
hl.layer_rule({ match = { namespace = "power-menu" }, blur = true })

-- Blur behind the bar pills and the panels that hang from them
hl.layer_rule({match = {namespace = "orbit-bar"}, blur = true, blur_popups = true, ignore_alpha = 0.1})
