args=()
clip=false
qr=false
perm=false
expire=false
custom=""
filename=false
content=false
non_upload=false
help=false

notify() {
    notify-send --app-name="Rustypaste" "$@" || true
}

die() {
    printf 'Error: %s\n' "$*" >&2

    notify \
        --icon=dialog-error \
        --urgency=critical \
        "Rustypaste error" "$*"

    exit 1
}

warning() {
    printf 'Warning: %s\n' "$*" >&2

    notify \
        --icon=dialog-warning \
        "Rustypaste warning" "$*"
}

tmpdir=$(mktemp -d)
trap 'rm -rf -- "$tmpdir"' EXIT

while (( $# > 0 )); do
    case "$1" in
        --clip)
            clip=true
            shift
            ;;

        --qr)
            qr=true
            shift
            ;;

        --perm)
            perm=true
            shift
            ;;

        --custom)
            (( $# >= 2 )) || die "--custom requires a name"
            custom="$2"
            [[ -n "$custom" ]] || die "Empty custom name"
            shift 2
            ;;

        --custom=*)
            custom="${1#*=}"
            [[ -n "$custom" ]] || die "Empty custom name"
            shift
            ;;

        --expire|-e)
            (( $# >= 2 )) || die "$1 requires a duration"
            expire=true
            args+=("$1" "$2")
            shift 2
            ;;

        --expire=*)
            expire=true
            args+=("$1")
            shift
            ;;

        --filename|-n)
            (( $# >= 2 )) || die "$1 requires a name"
            filename=true
            args+=("$1" "$2")
            shift 2
            ;;

        --filename=*)
            filename=true
            args+=("$1")
            shift
            ;;

        --url|--remote|-u|-r)
            (( $# >= 2 )) || die "$1 requires a URL"
            content=true
            args+=("$1" "$2")
            shift 2
            ;;

        --url=*|--remote=*)
            content=true
            args+=("$1")
            shift
            ;;

        --config|--server|--auth|-c|-s|-a)
            (( $# >= 2 )) || die "$1 requires a value"
            args+=("$1" "$2")
            shift 2
            ;;

        --help)
            help=true
            non_upload=true
            args+=("$1")
            shift
            ;;

        --version|--server-version|--list|--delete)
            non_upload=true
            args+=("$1")
            shift
            ;;

        --)
            shift

            if (( $# > 0 )); then
                content=true
                args+=(-- "$@")
            fi

            break
            ;;

        -)
            content=true
            args+=("$1")
            shift
            ;;

        --*)
            args+=("$1")
            shift
            ;;

        -?*)
            flags="${1:1}"
            original="$1"
            shift

            while [[ -n "$flags" ]]; do
                flag="${flags:0:1}"
                flags="${flags:1}"

                case "$flag" in
                    h)
                        help=true
                        non_upload=true
                        ;;

                    v|V|l|d)
                        non_upload=true
                        ;;

                    e|n|u|r|c|s|a)
                        case "$flag" in
                            e) expire=true ;;
                            n) filename=true ;;
                            u|r) content=true ;;
                        esac

                        if [[ -z "$flags" ]]; then
                            (( $# > 0 )) ||
                                die "-$flag requires a value"

                            args+=("$original" "$1")
                            shift
                            original=""
                        fi

                        break
                        ;;
                esac
            done

            if [[ -n "$original" ]]; then
                args+=("$original")
            fi
            ;;

        *)
            content=true
            args+=("$1")
            shift
            ;;
    esac
done

# Preserve native help and append wrapper options.
if "$help"; then
    "$RPASTE_NATIVE" "${args[@]}"

    cat <<'EOF'

Additional wrapper options:
    --clip          Upload clipboard contents
    --qr            Display a graphical QR code
    --perm          Set expiration to 100 years
    --custom NAME   Set a custom name
                    Requires --perm or --expire

Successful uploads are copied to the clipboard.
Without upload content, a file selection dialog opens.
EOF

    exit 0
fi

# Validate wrapper arguments.
if "$perm" && "$expire"; then
    die "--perm and --expire are mutually exclusive"
fi

if [[ -n "$custom" ]]; then
    if ! "$perm" && ! "$expire"; then
        die "--custom requires --perm or --expire"
    fi

    if "$filename"; then
        die "--custom conflicts with --filename"
    fi
fi

# Pass non-upload operations directly to rpaste.
if "$non_upload"; then
    if "$clip" || "$qr" || "$perm" || [[ -n "$custom" ]]; then
        die "Wrapper upload options require an upload operation"
    fi

    exec "$RPASTE_NATIVE" "${args[@]}"
fi

extra=()

if "$perm"; then
    extra+=(--expire 100years)
fi

if [[ -n "$custom" ]]; then
    extra+=(--filename "$custom")
fi

# Upload clipboard contents without binary conversion.
if "$clip"; then
    if "$content"; then
        die "--clip cannot be combined with another upload source"
    fi

    wl-paste --list-types > "$tmpdir/types" ||
        die "Unable to read clipboard"

    mime=""

    # Prefer binary content over textual representations.
    while IFS= read -r type; do
        case "$type" in
            text/*|UTF8_STRING|STRING|TEXT|TARGETS|TIMESTAMP|MULTIPLE)
                ;;

            image/*|application/*|audio/*|video/*)
                mime="$type"
                break
                ;;
        esac
    done < "$tmpdir/types"

    if [[ -z "$mime" ]]; then
        if grep -Fxq 'text/plain;charset=utf-8' "$tmpdir/types"; then
            mime='text/plain;charset=utf-8'
        elif grep -Fxq 'text/plain' "$tmpdir/types"; then
            mime='text/plain'
        else
            mime=$(head -n 1 "$tmpdir/types")
        fi
    fi

    [[ -n "$mime" ]] || die "Clipboard is empty"

    wl-paste --no-newline --type "$mime" > "$tmpdir/clipboard" ||
        die "Clipboard extraction failed"

    detected=$(file --brief --mime-type "$tmpdir/clipboard")

    case "$detected" in
        image/png)       ext=png ;;
        image/jpeg)      ext=jpg ;;
        image/webp)      ext=webp ;;
        image/gif)       ext=gif ;;
        image/svg+xml)   ext=svg ;;
        application/pdf) ext=pdf ;;
        application/zip) ext=zip ;;
        text/plain)      ext=txt ;;
        text/html)       ext=html ;;
        *)               ext=bin ;;
    esac

    mv "$tmpdir/clipboard" "$tmpdir/clipboard.$ext"

    args+=("$tmpdir/clipboard.$ext")
    content=true
fi

# Open native KDE file selection if no content was supplied.
if ! "$content"; then
    if ! selected=$(kdialog \
        --title "Select files to upload" \
        --getopenfilename "$HOME" \
        --multiple \
        --separate-output); then

        exit 0
    fi

    [[ -n "$selected" ]] || exit 0

    mapfile -t files <<< "$selected"
    args+=(-- "${files[@]}")
fi

# Perform the upload.
if ! "$RPASTE_NATIVE" \
    "${extra[@]}" \
    "${args[@]}" > "$tmpdir/output"; then

    cat "$tmpdir/output"
    die "Upload failed"
fi

# Preserve native output.
cat "$tmpdir/output"

# Extract resulting URLs.
mapfile -t urls < <(
    grep -Eo 'https?://[^[:space:][:cntrl:]]+' \
        "$tmpdir/output" || true
)

if (( ${#urls[@]} == 0 )); then
    warning "Upload completed, but no URL was found in the response"
    exit 0
fi

# Copy resulting URLs to the clipboard.
if printf '%s\n' "${urls[@]}" | wl-copy; then
    notify \
        --icon=edit-copy \
        "Upload successful" \
        "$(printf '%s\n' "${urls[@]}")

Copied to clipboard."
else
    warning "Upload succeeded, but clipboard copy failed"
fi

# Generate and display graphical QR codes.
if "$qr"; then
    for i in "${!urls[@]}"; do
        if ! qrencode \
            -o "$tmpdir/qr-$i.png" \
            -s 12 \
            -m 4 \
            -l M \
            -- "${urls[$i]}"; then

            warning "Unable to generate QR code"
        fi
    done

    shopt -s nullglob
    images=("$tmpdir"/qr-*.png)

    if (( ${#images[@]} > 0 )); then
        (
            trap 'rm -rf -- "$tmpdir"' EXIT

            display "${images[@]}"
        ) </dev/null >/dev/null 2>&1 &

        disown
        trap - EXIT
    fi
fi
