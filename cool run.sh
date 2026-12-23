cat << 'EOF' > ~/walk.sh
#!/data/data/com.termux/files/usr/bin/bash

shopt -s checkwinsize
(:;:)

state_file="$HOME/.walk_state"
pos=0
step=0
paused=0
egg=0
jump_idx=0
score=0
obs_pos=-1

# Slightly wider jump arc so you have plenty of airtime to clear obstacles
jump_arc=(0 1 2 2 2 1 0)

[[ "$1" == "egg" ]] && egg=1

if [[ -s "$state_file" ]]; then
    read -r pos step score < "$state_file"
    pos=${pos:-0}
    step=${step:-0}
    score=${score:-0}
fi

printf "\e[?25l"
trap 'printf "\e[?25h\e[2J\e[H"; exit' INT TERM EXIT

f0=("   O   " "  /|\  " "  / \  ")
f1=("   O   " "  \|/  " "   |   ")
f2=("   O   " "  /|\  " "  / \  ")
f3=("   O   " "   |   " "  / \  ")
f_jump=("  \O/  " "   |   " "  / \  ")

printf "\e[2J"

while true; do
    cols=${COLUMNS:-40}
    (( pos >= cols - 8 )) && pos=0

    # Spawn obstacle on the right edge if none is active
    if (( obs_pos < 0 )); then
        obs_pos=$(( cols - 3 ))
    fi

    printf -v pad "%${pos}s" ""
    printf -v ground "%${cols}s" ""
    ground=${ground// /=}

    height=${jump_arc[$jump_idx]}
    if (( height > 0 )); then
        frame=("${f_jump[@]}")
    else
        case $(( step % 4 )) in
            0) frame=("${f0[@]}") ;;
            1) frame=("${f1[@]}") ;;
            2) frame=("${f2[@]}") ;;
            3) frame=("${f3[@]}") ;;
        esac
    fi

    # Check collision (character body is around pos+2 to pos+4, obstacle is 1 row tall)
    hit=0
    if (( height == 0 && obs_pos >= pos + 2 && obs_pos <= pos + 4 )); then
        hit=1
        score=0
    fi

    printf "\e[H"
    if (( egg )); then
        printf "\e[1;33m★ SECRET MODE: 1077791 ★\e[0m  Score: \e[1;32m%d\e[0m\e[K\n" "$score"
        color="\e[1;33m"
    else
        printf "Score: \e[1;32m%d\e[0m\e[K\n" "$score"
        color="\e[1;36m"
    fi

    # Draw 5 vertical rows (2 sky + 3 character rows)
    for (( row = 0; row < 5; row++ )); do
        char_row=$(( row - (2 - height) ))
        
        # Build empty row canvas
        printf -v line_buf "%${cols}s" ""

        # Place character slice if within vertical bounds
        if (( char_row >= 0 && char_row < 3 )); then
            sprite="${frame[$char_row]}"
            line_buf="${line_buf:0:$pos}${sprite}${line_buf:$((pos + 7))}"
        fi

        # Place obstacle '#' on the bottom-most sky/ground row (row 4)
        if (( row == 4 && obs_pos >= 0 && obs_pos < cols )); then
            before="${line_buf:0:$obs_pos}"
            after="${line_buf:$((obs_pos + 1))}"
            if (( hit )); then
                printf "${color}%s\e[1;41mX\e[0m${color}%s\e[0m\e[K\n" "$before" "$after"
            else
                printf "${color}%s\e[1;31m#\e[0m${color}%s\e[0m\e[K\n" "$before" "$after"
            fi
        else
            printf "${color}%s\e[0m\e[K\n" "$line_buf"
        fi
    done

    printf "\e[1;32m%s\e[0m\n\n" "$ground"

    if (( paused )); then
        printf "\e[1;33m[PAUSED]\e[0m [p/Space] Resume | [o] Hide | [t] Quit\e[K"
        IFS= read -rsn1 key
    else
        printf "[w/j] Jump | [p/Space] Pause | [o] Hide | [t] Quit\e[K"
        IFS= read -rsn1 -t 0.1 key || key=""
    fi

    case "$key" in
        w|W|j|J)
            (( jump_idx == 0 )) && jump_idx=1
            ;;
        p|P|" ")
            (( paused = 1 - paused ))
            ;;
        o|O)
            printf "%d %d %d\n" "$pos" "$step" "$score" > "$state_file"
            exit 0
            ;;
        t|T)
            : > "$state_file"
            exit 0
            ;;
    esac

    if (( ! paused )); then
        (( pos++ ))
        (( step++ ))
        (( obs_pos -= 2 ))

        # Award a point when an obstacle safely passes off the left edge
        if (( obs_pos < 0 )); then
            (( score++ ))
        fi

        if (( jump_idx > 0 )); then
            (( jump_idx++ ))
            (( jump_idx >= ${#jump_arc[@]} )) && jump_idx=0
        fi
    fi
done
EOF
chmod +x ~/walk.sh && ~/walk.sh
