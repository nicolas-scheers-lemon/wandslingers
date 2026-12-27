#!/bin/zsh
# Pick a boss and fight it. Double-click this in Finder, or run it in a terminal, with a name if you like: ./bosses.command wolf
# Kill it and the next one comes. Close the game and you are back at this list.
cd "${0:A:h}" || exit 1
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin:/Applications/Godot.app/Contents/MacOS"
godot=$(command -v godot || command -v Godot) || { echo "Godot is not installed, or not where I can find it."; exit 1; }
bosses=(wolf bouncer gunslinger shade wraith lion)

fight() { "$godot" --path . -- "--bosses=$1"; }

if [[ -n $1 ]]; then
	(( ${bosses[(Ie)$1]} )) || { echo "No such boss. Choose from: $bosses"; exit 1; }
	fight "$1"
	exit
fi
while true; do
	echo "\nWho do you want to fight?"
	for i in {1..6}; do echo "  $i  ${bosses[i]}"; done
	read -r "pick?Number, or Enter to stop: " || exit 0
	[[ -z $pick ]] && exit 0
	[[ $pick == [1-6] ]] && fight "${bosses[pick]}" || echo "A number from 1 to 6, please."
done
