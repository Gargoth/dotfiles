function hd
    if not command -q herdr
        echo "hd requires herdr." >&2
        return 127
    end

    if test "$HERDR_ENV" = 1
        herdr workspace create --cwd "$PWD" --focus
    else if herdr status server 2>/dev/null | string match -q 'status: running'
        herdr workspace create --cwd "$PWD" --focus >/dev/null; and herdr
    else
        herdr
    end
end
