#!/usr/bin/env bash
# Enjoy my dogshit code that idk works still because im not configuring it again
# 
# Im making this from an arch device, so if this doesnt work on different distros PLEASE tell me
# This installs wine and studio from wherever this script is, so find where you want to store wine and studio before running this

WINEPATH="wine-11.11"
WINETAR=$WINEPATH".tar.xz"
PATCHFILE="sfrdb5d.patch"
# Checksum for the patch file that univ sent, if this isnt correct then it shouldnt be, im only hosting this on my server so i dont have to remember a discord url
PATCHSHA256="d14e5204afa40c7c6b9fca9a44bfdb72e93c808ec9bc3a6e13a47a14ea57598b"
PATCHURL="https://cdn.chromenberg.com/vortex/"$PATCHFILE
DESKTOPENTRY="vortex-studio.desktop"
# courtesy of stackoverflow
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

incremental='false'
nobuild='false'
desktop='false'
studiodir=''
# verbose='false'

print_usage() {
	echo "Usage: ..."
  echo "	studio-linux.sh [OPTIONS] [path]"
  echo ""
  echo "	arguments:"
  echo "		-i : incremental, do not configure wine. recommended to be used if rebuilding wine"
  echo "		-n : nobuild, do not build wine"
  echo "		-d : desktop, configure the .desktop entry. REQUIRES ABSOLUTE PATH TO STUDIO EXE FOLDER AFTER"
  echo "			 example: ./studio-linux.sh -d /home/raine/Downloads/vortex/VortexStudio/"
  echo "			 -- Do not pass the EXE as the path, it is handles by itself"
}

while getopts 'ind:' flag; do
  case "${flag}" in
    i) incremental='true' ;;
    n) nobuild='true' ;;
    d) desktop='true' && studiodir="${OPTARG}" ;;
    # v) verbose='true' ;;
    *) print_usage
       exit 1 ;;
  esac
done

if ! ls ./ | grep $WINETAR; then
	echo "Downloading Wine 11.11"
	curl -o $WINETAR "https://dl.winehq.org/wine/source/11.x/wine-11.11.tar.xz"
fi

if [ "$nobuild" == 'false' ]; then
	tar -xf $WINETAR
	cd $WINEPATH

	if ! git log | grep "commit"; then
		echo "Initializing Repo"
		git init
		git add .
		git commit -m "init"
	else
		echo "There is already a commit in this repo, assuming it is already initialized..."
	fi

	if ! cat $PATCHFILE; then
		echo "Downloading Patch"
		curl -fLo "$PATCHFILE" "$PATCHURL" || { echo "Failed to download patch"; exit 1; }
	fi
	
	echo "Applying Patch"
	
	if ! git apply --check "$PATCHFILE"; then
		echo "Patch does not apply cleanly. Refusing to build unpatched Wine."
		git apply --check --verbose "$PATCHFILE" || true
		exit 1
	fi
	
	git apply "$PATCHFILE"
	
	# Note: i dont fucking know what clang is doing but it took longer to configure than a rust program takes to build
	# Note: And also almost OOMed my machine while keeping all my cores at 100%
	# Note: Nice nice caesar-chan!
	
	echo "Building Wine 11.11"
	echo "this is gonna take a while, sit tight and be patient!!!!!!!!!"
	
	if ! ls ./ | grep "build"; then
		mkdir build
	fi
	
	cd build
	
	if ! ls ../ | grep "configure"; then
		echo "Wine has not been configured yet. Configuring."
		../configure --enable-archs=x86_64
	fi
	make -j$(nproc)
	# just "make" but im still not sure
fi

# Set up desktop entry (if you dont have ~/.local/share/applications/ fuck you)

append() {
	echo $1 >> $2
}

desktop_line() {
	echo $1 >> $XDG_DATA_HOME/applications/$DESKTOPENTRY
}

runsh_line() {
	echo $1 >> $studiodir"/run-studio.sh"
}


if [ "$desktop" == 'true' ]; then
	runscript=$studiodir"/run-studio.sh"
	# cd $XDG_DATA_HOME/applications
	rm $XDG_DATA_HOME/applications/$DESKTOPENTRY
	touch $XDG_DATA_HOME/applications/$DESKTOPENTRY
	desktop_line "[Desktop Entry]" 
	desktop_line "Type=Application" 
	desktop_line "Name=Vortex Studio"
	desktop_line "Exec="$runscript" '%u'" 
	desktop_line "MimeType=x-scheme-handler/vortex-studio;"


	rm $runscript
	touch $runscript
	runsh_line "#!/usr/bin/env bash"
	runsh_line $SCRIPT_DIR"/wine-11.11/build/wine "$studiodir"/VortexStudio.exe \$1"

	chmod +x $runscript
	
	xdg-mime default $DESKTOPENTRY "x-scheme-handler/vortex-studio"
	update-desktop-database $XDG_DATA_HOME/applications
fi
