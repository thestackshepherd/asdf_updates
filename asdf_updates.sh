#!/opt/homebrew/bin/bash

# Bash I run on my machine is installed via homebrew, you may wish to change to /bin/usr/bash or
# /bin/bash here.
# also will need something > bash 4.0 for the mapfile command
# so, if you are on macOs, you will need to install bash via homebrew
# and run this bash. default macos bash is 3.2, which does not have the mapfile command.
# if you use asdf on linux, you should be fine with the default bash.

# I like to use colors in my scripts, so I check if terminal supports this and define some colors.
if [ -t 1 ] && [ -n "$TERM" ] && [ "$TERM" != "dumb" ]; then
    COLOR_SUPPORTED=true
fi
if [ "$COLOR_SUPPORTED" = true ]; then
    RED="\033[0;31m"
    GREEN="\033[0;32m"
    YELLOW="\033[0;33m"
    CYAN="\033[0;36m"
    BOLD="\033[1m"
    RESET="\033[0m"
fi

# Check if asdf is installed
if ! command -v asdf &> /dev/null; then
    echo -e "${RED}asdf is not installed. Please install asdf first.${RESET}"
    exit 1
fi

# Update ASDF plugins
(
    echo -e "${CYAN}Updating ASDF plugins...${RESET}"
    echo -e "${BOLD}==============================${RESET}"
    asdf plugin update --all
) || {
    echo -e "${BOLD}===============================${RESET}"
    echo -e "${RED}Failed to update ASDF plugins. Please check your ASDF installation and try again.${RESET}"
    exit 1
}

# Get a list of all the current set runtime versions.
# This works for some runtimes but not all.
# For example it doesn't work for java or python, but it does work for most languages.
# Because of this, we have to make the assumption that
# for now.. if the output is a semantic version, we can preform the update check
# otherwise we will just skip it.
# in the future, we can add some more checks for other types of versioning.
# perhaps, python has like PEP 440 versioning, java have like company-major.minor.patch.
# these could be included later.

mapfile -t RT_VERSIONS < <(asdf current | awk 'NR > 1 {print $2}')
mapfile -t RT_NAMES < <(asdf current | awk 'NR > 1 {print $1}')

SEMVER_REGEX="^([0-9]+)\.([0-9]+)\.([0-9]+)(-[a-zA-Z0-9._-]+)?(\+[a-zA-Z0-9._-]+)?$"

# Main Logic
counter=1
declare -a RTS_CAN_UPDATE
for v in "${!RT_VERSIONS[@]}"; do
    echo -e "${BOLD}==============================${RESET}"
    echo -e "${CYAN}RUNTIME $counter${RESET}"
    echo -e "${CYAN}Runtime       =>  ${RT_NAMES[$v]}${RESET}"
    echo -e "${CYAN}V. Installed  =>  ${RT_VERSIONS[$v]}${RESET}"

    LT_VERSION=$(asdf latest "${RT_NAMES[$v]}")

    if [[ ! $LT_VERSION =~ $SEMVER_REGEX ]]; then
        echo -e "${YELLOW}The Runtime ${RT_NAMES[$v]}:${RT_VERSIONS[$v]} does not have a semantic version, skipping update check.${RESET}"
        continue
    elif [[ "${RT_VERSIONS[$v]}" == "$LT_VERSION" ]]; then
        echo -e "${GREEN}The Runtime ${RT_NAMES[$v]}:${RT_VERSIONS[$v]} is up to date.${RESET}"
    else
        echo -a "${CYAN}Runtime => ${RT_NAMES[$v]}:${RT_VERSIONS[$v]} Can Be Updated To => ${RT_NAMES[$v]}:$LT_VERSION${RESET}"
        RTS_CAN_UPDATE+=("${RT_VERSIONS[$v]}")
    fi

    read -p "${CYAN} Update ${RT_NAMES[$v]} to $LT_VERSION and set globally? [y/n]: ${RESET}" -n 1 -r REPLY
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "\n${YELLOW}[DEBUG] WILL RUN => asdf install ${RT_NAMES[$v]} $LT_VERSION <=${RESET}"
    else
        echo -e "${YELLOW}\nSkipped updating ${RT_NAMES[$v]} to ${LT_VERSION[$v]}."
    fi

    echo "${YELLOW}[DEBUG] - Current Runtimes that can update:${RESET}"
    echo "${RTS_CAN_UPDATE[@]}"

    ((counter++))
done
