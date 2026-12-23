#!/bin/bash

projectname="$1"
deviceport="/dev/ttyUSB3"
PYTHON_PATH=""
BASETEMPLATE="https://github.com/programmervsworld/wildbits-basic-template.git"

if command -v python3 > /dev/null 2>&1; then
	PYTHON_PATH=$(command -v python3)
elif command -v python > /dev/null 2>&1; then
	PYTHON_PATH=$(command -v python)
else
	echo "Python isn't installed. You have to have it to run this script."
	exit
fi

echo "Python found at $PYTHON_PATH..."

wildbits_banner() {
    local -a art=(
        '█   █ █████ █     ████  ████  █████ █████  ████'
        '█   █   █   █     █   █ █   █   █     █   █'
        '█ █ █   █   █     █   █ ████    █     █    ███'
        '██ ██   █   █     █   █ █   █   █     █       █'
        '█   █ █████ █████ ████  ████  █████   █   ████'
    )

    local -a colors=(196 208 226 82 51)
    local i

    printf '\n'

    for i in "${!art[@]}"; do
        if [[ -t 1 && ${TERM:-dumb} != dumb && ! -v NO_COLOR ]]; then
            printf '\033[1;38;5;%sm%s\033[0m\n' \
                "${colors[i]}" "${art[i]}"
            sleep 0.06
        else
            printf '%s\n' "${art[i]}"
        fi
    done

    printf '\n'
}

wildbits_banner

printf 'Creating your Wildbits starter project...\n'


if [ -z "$projectname" ]; then
	echo "Error: You must specific a project name." >&2
	exit 1
fi

echo "Creating project: $projectname"

projectdir="./$projectname"

if [ -e "$projectdir" ] || [ -L "$projectdir" ]; then
	echo "Error: Destination '$projectname' already exists. Choose a new project name." >&2
	exit 1
fi

echo "Writing basic starting template to $projectname"
git clone -- "$BASETEMPLATE" "$projectdir" || exit 1

cd -- "$projectdir" || exit 1

# Only discard Git metadata from the template we just cloned.
rm -rf -- .git || exit 1

"$PYTHON_PATH" fnxmgr.zip --list-ports

output=""

until [[ -n $output ]]; do
	echo "I need to see what port the device is on, if I ask again assume I couldn't reach it...."
	read -r -e -p "While device port should I use? [$deviceport]:" -i "$deviceport" deviceport
	echo "Trying to communicate with port...."
	output=$(timeout 5 "$PYTHON_PATH" fnxmgr.zip --port "$deviceport" --revision)
done


echo "Received: $output"
echo "Device is on $deviceport. Setting up your foenixmgr.ini"

sed -i "s#^port=.*#port=${deviceport}#" foenixmgr.ini || exit 1

echo "Configuring build script for project name"

sed -i "s#projectname=.*#projectname=${projectname}#" build.sh || exit 1
sed -i "s#PROJECT :=.*#PROJECT := ${projectname}#" Makefile || exit 1
sed -i "s|^\([[:space:]]*#define[[:space:]]\+PROJECT_NAME[[:space:]]\+\).*|\1${projectname}|I" src/game.bas || exit 1
sed -i "s|^\([[:space:]]*#define[[:space:]]\+SPRITE_FILE[[:space:]]\+\).*|\1spr_${projectname}|I" src/game.bas || exit 1

echo "Initializing a fresh Git repository for your project"
git init || exit 1

wildbits_banner

echo "You are all setup! Enter your $projectname dir and use the make options in README.md to test!"
echo "Your project has fresh Git history and no remote. Create your first commit when you're ready."

