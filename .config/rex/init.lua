-- Rex keybindings, migrated from tmux, Herdr and iTerm2.

-- tmux (~/.tmux.conf), prefix ctrl+a
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>t", "pane.split", { direction = "right" })
rex.bind("ctrl+a>v", "pane.split", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>q", "pane.close")

-- Herdr (~/.config/herdr/config.toml), prefix ctrl+a
rex.bind("ctrl+a>p", "client.tab.previous")
rex.bind("ctrl+h", "client.tab.previous")
rex.bind("ctrl+a>n", "client.tab.next")
rex.bind("ctrl+l", "client.tab.next")
rex.bind("ctrl+j", "client.tab.next")
rex.bind("ctrl+k", "client.tab.previous")
rex.bind("ctrl+a>shift+x", "client.tab.close")
rex.bind("ctrl+w", "client.tab.close")
rex.bind("ctrl+t", "client.tab.new")
rex.bind("ctrl+a>b", "client.sidebar.toggle")
rex.bind("ctrl+g", "client.sidebar.toggle")
rex.bind("ctrl+shift+k", "session.previous")
rex.bind("ctrl+shift+j", "session.next")
rex.bind("ctrl+shift+w", "session.close")
rex.bind("ctrl+shift+n", "session.new")

-- iTerm2 global key map
rex.bind("shift+cmd+h", "pane.focus_previous")
rex.bind("shift+cmd+l", "pane.focus_next")
rex.bind("shift+cmd+left", "client.tab.move", { direction = "backward" })
rex.bind("shift+cmd+right", "client.tab.move", { direction = "forward" })

-- iTerm2 "Default" profile key map: hex codes of one key
rex.bind("ctrl+2", "pane.send_key", { key = "ctrl+space" })
rex.bind("ctrl+3", "pane.send_key", { key = "esc" })
rex.bind("ctrl+4", "pane.send_key", { key = "ctrl+\\" })
rex.bind("ctrl+5", "pane.send_key", { key = "ctrl+]" })
rex.bind("ctrl+6", "pane.send_key", { key = "ctrl+shift+6" })
rex.bind("ctrl+7", "pane.send_key", { key = "ctrl+shift+-" })
rex.bind("ctrl+8", "pane.send_key", { key = "backspace" })
rex.bind("ctrl+-", "pane.send_key", { key = "ctrl+shift+-" })
