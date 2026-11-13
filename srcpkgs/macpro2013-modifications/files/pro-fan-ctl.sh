#!/bin/sh
# Mac Pro 6,1: fan at min below 40C CPU, linear to max at 66C CPU.
# Any GPU reaching 66C forces max for 3 minutes, ignoring everything else;
# when the hold ends, a GPU still above 62C re-arms another 3 minutes.
set -- /sys/devices/platform/applesmc.*
smc=$1
lo=40 hi=66
ghi=66 gcool=62 ghold=180
g=""
for h in /sys/class/hwmon/hwmon*; do
  [ -r $h/name ] || continue
  case $(cat $h/name) in
    coretemp) t=$h/temp1_input ;;
    amdgpu)   g="$g $h/temp1_input" ;;
  esac
done
[ -r "$t" ] && [ -w "$smc/fan1_output" ] || exit 1
min=$(cat $smc/fan1_min)
max=$(cat $smc/fan1_max)
# Hand the fan back to the SMC on any exit, so a dead script never leaves it pinned.
trap 'echo 0 > $smc/fan1_manual' EXIT
trap 'exit 0' TERM INT
echo 1 > $smc/fan1_manual
hold=0
while :; do
  # An unreadable CPU sensor reads as hot: full speed is the safe failure.
  c=$(( $(cat $t 2>/dev/null || echo 999000) / 1000 ))
  gm=0
  for f in $g; do
    v=$(( $(cat $f 2>/dev/null || echo 0) / 1000 ))
    [ $v -gt $gm ] && gm=$v
  done
  if [ $hold -gt 0 ]; then
    hold=$(( hold - 1 ))
    [ $hold -eq 0 ] && [ $gm -gt $gcool ] && hold=$ghold
    r=$max
  elif [ $gm -ge $ghi ]; then hold=$ghold; r=$max
  elif [ $c -ge $hi ]; then r=$max
  elif [ $c -le $lo ]; then r=$min
  else r=$(( min + (max - min) * (c - lo) / (hi - lo) ))
  fi
  echo $r > $smc/fan1_output
  sleep 1
done
