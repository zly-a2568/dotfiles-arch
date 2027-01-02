choice=$(cliphist list | rofi -dmenu -i -config "$HOME/.config/rofi/config-clipboard.rasi" -mesg "Wipe:Ctrl+Delete    Delete:Alt+Delete")
ret=$?
case $ret in
  0) printf "$choice"|cliphist decode|wl-copy;;
  1) exit 0;;
  10) cliphist wipe;;
  11) cliphist delete <<< "$choice";;
esac
