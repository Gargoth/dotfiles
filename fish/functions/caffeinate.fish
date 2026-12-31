function caffeinate
    if test (uname) = Darwin
        if test (count $argv) -gt 0
            /usr/bin/caffeinate $argv
        else
            echo "Preventing idle, display, and disk sleep. Press Ctrl+C to stop."
            /usr/bin/caffeinate -dims
        end
        return
    end

    set -l display_config org.gnome.Mutter.DisplayConfig /org/gnome/Mutter/DisplayConfig org.gnome.Mutter.DisplayConfig PowerSaveMode
    if command -q gdbus; and command -q busctl; and busctl --user get-property $display_config >/dev/null 2>&1
        echo "Preventing sleep on closed lid (screen turns off when lid closes). Press Ctrl+C to stop."
        # shortcut: GNOME Mutter DisplayConfig only; add other compositors if needed.
        systemd-inhibit --what=handle-lid-switch --why="Temporary lid override" \
            (status fish-path) --no-config -c '
                set -g _dc $argv
                function _restore_display --on-signal INT --on-signal TERM
                    busctl --user set-property $_dc i 0 2>/dev/null
                    exit 0
                end
                gdbus monitor --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower | while read -l line
                    if string match -q "*'\''LidIsClosed'\'': <true>*" -- $line
                        busctl --user set-property $_dc i 3 2>/dev/null
                    else if string match -q "*'\''LidIsClosed'\'': <false>*" -- $line
                        busctl --user set-property $_dc i 0 2>/dev/null
                    end
                end
                busctl --user set-property $_dc i 0 2>/dev/null
            ' -- $display_config
    else
        echo "Preventing sleep on closed lid. Press Ctrl+C to stop."
        systemd-inhibit --what=handle-lid-switch --why="Temporary lid override" sleep infinity
    end
end
