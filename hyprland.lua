-- orbit's part of the Hyprland config. hyprland.lua loads it when it exists;
-- orbit/install.sh links it to ~/.config/orbit/hyprland.lua.

-- Power menu: SUPER+Escape opens it, again closes it
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs ipc -c orbit call power toggle"))

-- Blur the desktop behind the power menu
hl.layer_rule({ match = { namespace = "power-menu" }, blur = true })
