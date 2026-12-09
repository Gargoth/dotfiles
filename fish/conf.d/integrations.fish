if status is-interactive
    # Optional interactive integrations.
    if type -q atuin
        atuin init fish --disable-up-arrow | source
    end

    # mise
    if type -q mise
        mise activate fish | source
    end
end
