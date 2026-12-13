function __fastfetch_setup_greeting
    if not isatty stdout; or not command -q fastfetch; or not command -q python3
        return
    end

    functions -q fish_prompt
    functions -c fish_prompt __fastfetch_original_prompt
    if set -q -g fish_transient_prompt
        set -g __fastfetch_saved_transient "$fish_transient_prompt"
    end
    set -g fish_transient_prompt 1

    function fish_prompt
        set -l prompt (__fastfetch_original_prompt $argv | string collect)
        # Keep the opening screen out of scrollback when the first command runs.
        if contains -- --final-rendering $argv
            printf '%s' "$prompt"
            return
        end
        set -l size "$COLUMNS/$LINES"
        if not set -q __fastfetch_greeting_size; or test "$__fastfetch_greeting_size" != "$size"
            set -g __fastfetch_greeting_size "$size"
            set -l renderer (path dirname "$__fish_config_dir")/fastfetch/render.py
            if not set -q __fastfetch_greeting_source
                set -l snapshot (command python3 -S "$renderer" --snapshot \
                    --columns "$COLUMNS" --lines "$LINES" | string split0)
                set -g __fastfetch_greeting_source "$snapshot[1]"
                set -g __fastfetch_greeting_text "$snapshot[2]"
            else if test -n "$__fastfetch_greeting_source"
                set -g __fastfetch_greeting_text (printf '%s' "$__fastfetch_greeting_source" | \
                    command python3 -S "$renderer" --layout --columns "$COLUMNS" --lines "$LINES" | string collect)
            end
        end
        if test -n "$__fastfetch_greeting_text"
            printf '%s\n' "$__fastfetch_greeting_text"
        end
        printf '%s' "$prompt"
    end

    function __fastfetch_end_greeting --on-event fish_preexec
        functions -e fish_prompt
        functions -c __fastfetch_original_prompt fish_prompt
        functions -e __fastfetch_original_prompt __fastfetch_end_greeting
        set -e __fastfetch_greeting_size __fastfetch_greeting_text __fastfetch_greeting_source
        if set -q __fastfetch_saved_transient
            set -g fish_transient_prompt "$__fastfetch_saved_transient"
            set -e __fastfetch_saved_transient
        else
            set -e -g fish_transient_prompt
        end
    end
end
