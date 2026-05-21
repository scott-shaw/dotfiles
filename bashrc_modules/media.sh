# ==============================================================================
# Media Processing
# ==============================================================================

montage_tile() {
	local w="$1"
	local h="$2"
	shift 2

	local border=5
	local bordercolor="black"
	local extra_args=()

	while [[ "$1" == --* ]]; do
		case "$1" in
		--border)
			border="$2"
			shift 2
			;;
		--bordercolor)
			bordercolor="$2"
			shift 2
			;;
		--*)
			extra_args+=("-${1#--}" "$2")
			shift 2
			;;
		esac
	done

	local output="${@: -1}"
	local inputs=("${@:1:$#-1}")

	montage -tile "${w}x${h}" -geometry +0+0 "${inputs[@]}" \
		-border "$border" -bordercolor "$bordercolor" \
		"${extra_args[@]}" "$output"
}

icat_dir() {
	DIR="${1:-.}"
	COLS="${2:-}"

	if [[ ! -d "$DIR" ]]; then
		echo "Error: '$DIR' is not a directory" >&2
		exit 1
	fi

	# Collect image files
	mapfile -t IMAGES < <(find "$DIR" -maxdepth 1 -type f \
		\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
		   -o -iname '*.gif' -o -iname '*.webp' -o -iname '*.bmp' \
		   -o -iname '*.tiff' -o -iname '*.tif' -o -iname '*.avif' \
		   -o -iname '*.svg' \) | sort)

	if [[ ${#IMAGES[@]} -eq 0 ]]; then
		echo "No images found in '$DIR'" >&2
		exit 1
	fi

	TERM_COLS=$(tput cols)
	TERM_ROWS=$(tput lines)

	# Auto-select column count: roughly sqrt(n), clamped to image count
	if [[ -z "$COLS" ]]; then
		COUNT=${#IMAGES[@]}
		COLS=$(awk "BEGIN { c=int(sqrt($COUNT)); print (c<1)?1:c }")
	fi

	ROWS=$(( (${#IMAGES[@]} + COLS - 1) / COLS ))

	# Terminal pixel dimensions
	read -r PX_W PX_H < <(kitten icat --print-window-size | tr 'x' ' ')

	# Single character cell size in pixels
	read -r CHAR_PX_W CHAR_PX_H < <(awk "BEGIN { printf \"%d %d\", int($PX_W/$TERM_COLS), int($PX_H/$TERM_ROWS) }")

	# Cell width in terminal columns and pixels (columns drive layout)
	CELL_COLS=$(( TERM_COLS / COLS ))
	CELL_PX_W=$(( CHAR_PX_W * CELL_COLS ))

	# Derive cell height from the first image's aspect ratio so images fill their
	# column width exactly — eliminating blank horizontal space between columns.
	read -r IMG_W IMG_H < <(identify -format "%w %h\n" "${IMAGES[0]}" 2>/dev/null | head -1)
	if [[ -z "$IMG_W" || "$IMG_W" -eq 0 ]]; then IMG_W=1; IMG_H=1; fi
	CELL_PX_H=$(awk "BEGIN { printf \"%d\", int($CELL_PX_W * $IMG_H / $IMG_W) }")
	CELL_ROWS=$(awk "BEGIN { r=int($CELL_PX_H / $CHAR_PX_H); printf \"%d\", (r<1)?1:r }")

	clear

	# Process one grid row at a time.  Printing blank lines row-by-row lets the
	# terminal scroll in controlled increments; querying the real cursor position
	# after each scroll gives the correct absolute Y for --place, avoiding the
	# staircase that results from using pre-computed TOP values against an origin
	# that shifts whenever the viewport scrolls.
	for (( IROW=0; IROW < ROWS; IROW++ )); do
		# Reserve vertical space for this image row and jump back to its top.
		printf '\n%.0s' $(seq 1 "$CELL_ROWS")
		tput cuu "$CELL_ROWS"

		# Query actual cursor row (1-indexed) via ANSI DSR, convert to 0-indexed.
		IFS='[;' read -sdR -p $'\033[6n' _ CURR_Y _ < /dev/tty
		CURR_Y=$(( CURR_Y - 1 ))

		for (( ICOL=0; ICOL < COLS; ICOL++ )); do
			IDX=$(( IROW * COLS + ICOL ))
			[[ $IDX -ge ${#IMAGES[@]} ]] && break
			LEFT=$(( ICOL * CELL_COLS ))

			convert "${IMAGES[$IDX]}" \
				-resize "${CELL_PX_W}x${CELL_PX_H}" \
				png:- \
			| kitten icat \
				--place "${CELL_COLS}x${CELL_ROWS}@${LEFT}x${CURR_Y}" \
				--align left \
				--scale-up \
				--stdin=yes
		done

		# Advance cursor past this image row.
		tput cud "$CELL_ROWS"
	done
}

# Create GIF from video
# Usage: vid-gif input.mp4 00:00:10 00:00:20 [output.gif] [speed] [scale]
vid-gif() {
    local input="$1"
    local start="$2"
    local end="$3"
    local output="${4:-video.gif}"
    local speed="${5:-4.0}"
    local scale="${6:-640}"
    local fps=20
    local palette="/tmp/palette_$$.png"

    if [[ -z "$input" || -z "$start" || -z "$end" ]]; then
        echo "Usage: vid-gif input.mp4 start end [output.gif] [speed] [scale]"
        echo "  Defaults: output=video.gif, speed=4.0x, scale=640px"
        return 1
    fi

    echo "Generating palette..."
    ffmpeg -y -ss "$start" -to "$end" -i "$input" \
        -vf "setpts=(1/${speed})*PTS,fps=$fps,scale=$scale:-1:flags=lanczos,palettegen=stats_mode=diff" \
        "$palette"

    echo "Creating GIF..."
    ffmpeg -ss "$start" -to "$end" -i "$input" -i "$palette" -filter_complex \
        "[0:v] setpts=(1/${speed})*PTS,fps=$fps,scale=$scale:-1:flags=lanczos [x]; \
         [x][1:v] paletteuse=dither=floyd_steinberg:diff_mode=rectangle" \
        -loop 0 "$output"

    rm -f "$palette"
    echo "Done: $output"
}

# Compress video
vid-compress() {
    if [ "$#" -lt 1 ]; then
        echo "Usage: vid-compress <input> [crf=23] [preset=slow]"
        return 1
    fi
    local input="$1"
    local crf="${2:-23}"
    local preset="${3:-slow}"
    local output="${input%.*}-compressed.mp4"
    ffmpeg -i "$input" -vcodec libx264 -crf "$crf" -preset "$preset" -c:a aac -b:a 128k "$output"
    echo "Done: $output"
}

# Trim video
vid-trim() {
    if [ "$#" -lt 3 ]; then
        echo "Usage: vid-trim <input> <start> <duration>"
        echo "Example: vid-trim input.mp4 00:01:30 30"
        return 1
    fi
    local input="$1"
    local start="$2"
    local duration="$3"
    local output="${input%.*}-trimmed.mp4"
    ffmpeg -i "$input" -ss "$start" -t "$duration" -c copy "$output"
    echo "Done: $output"
}

# Resize video
vid-resize() {
    if [ "$#" -lt 2 ]; then
        echo "Usage: vid-resize <input> <width>x<height>"
        echo "Example: vid-resize input.mp4 1280x720"
        return 1
    fi
    local input="$1"
    local resolution="$2"
    local output="${input%.*}-${resolution}.mp4"
    ffmpeg -i "$input" -vf "scale=$resolution" -c:a copy "$output"
    echo "Done: $output"
}

# Extract audio
vid-audio() {
    if [ "$#" -lt 1 ]; then
        echo "Usage: vid-audio <input>"
        return 1
    fi
    local input="$1"
    local output="${input%.*}.mp3"
    ffmpeg -i "$input" -q:a 0 -map a "$output"
    echo "Done: $output"
}

# Remove audio
vid-mute() {
    if [ "$#" -lt 1 ]; then
        echo "Usage: vid-mute <input>"
        return 1
    fi
    local input="$1"
    local output="${input%.*}-noaudio.mp4"
    ffmpeg -i "$input" -an -c:v copy "$output"
    echo "Done: $output"
}

# Change speed
vid-speed() {
    if [ "$#" -lt 2 ]; then
        echo "Usage: vid-speed <input> <factor>"
        echo "Example: vid-speed input.mp4 1.5 (faster) or 0.5 (slower)"
        return 1
    fi
    local input="$1"
    local speed="$2"
    local output="${input%.*}-${speed}x.mp4"
    ffmpeg -i "$input" -filter:v "setpts=$(echo "1/$speed" | bc -l)*PTS" -filter:a "atempo=$speed" "$output"
    echo "Done: $output"
}

# Concatenate videos
vid-concat() {
    if [ "$#" -lt 2 ]; then
        echo "Usage: vid-concat <output> <input1> <input2> ..."
        return 1
    fi
    local output="$1"
    shift
    local list="/tmp/concat_$$.txt"
    rm -f "$list"
    for f in "$@"; do
        echo "file '$f'" >> "$list"
    done
    ffmpeg -f concat -safe 0 -i "$list" -c copy "$output"
    rm -f "$list"
    echo "Done: $output"
}
