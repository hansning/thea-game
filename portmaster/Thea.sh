#!/bin/bash
# Thea.sh: the PortMaster launcher for Thea on the R36 Max (ArkOS).
# Based on the standard PortMaster launcher for LÖVE games.
# It finds PortMaster, sets up the controls, and starts the game with
# PortMaster's own copy of LÖVE 11.5 (the "love_11.5" runtime).

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR=/$directory/ports/thea
CONFDIR="$GAMEDIR/conf/"
mkdir -p "$GAMEDIR/conf"
cd $GAMEDIR

# Everything the game prints goes to ports/thea/log.txt (handy when something breaks)
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

# Keep save files inside the port folder
export XDG_DATA_HOME="$CONFDIR"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

if [ ! -f "$GAMEDIR/gamedata/main.lua" ]; then
  pm_message "Thea: game files missing. Copy them into ports/thea/gamedata/"
  sleep 5
  exit 1
fi

RUNTIME_FILE="$controlfolder/runtimes/love_11.5/love.txt"
if [ ! -f "$RUNTIME_FILE" ]; then
  pm_message "Thea needs the love_11.5 runtime. Install it from PortMaster's Runtimes menu."
  sleep 5
  exit 1
fi
source "$RUNTIME_FILE"

# gptokeyb lets Start + Select quit the game
$GPTOKEYB "$LOVE_GPTK" &
pm_platform_helper "$LOVE_BINARY"
$LOVE_RUN "$GAMEDIR/gamedata"

pm_finish
