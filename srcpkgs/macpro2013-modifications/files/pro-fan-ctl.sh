#!/bin/sh
# Mac Pro 6,1: fan at min below 40C CPU, linear to max at 66C CPU.
# Any GPU reaching 66C forces max for 3 minutes, ignoring everything else;
# when the hold ends, a GPU still above 62C re-arms another 3 minutes.
# The fan is the applesmc hwmon device: pwm1_enable 1 is manual, 2 hands it
# back to the SMC; fan1_target is the manual speed between fan1_min and
# fan1_max.
lo=40 hi=66
ghi=66 gcool=62 ghold=180
smc="" t="" g=""
for h in /sys/class/hwmon/hwmon*; do
  [ -r $h/name ] || continue
  case $(cat $h/name) in
    applesmc) smc=$h ;;
    coretemp) t=$h/temp1_input ;;
    amdgpu)   g="$g $h/temp1_input" ;;
  esac
done
if [ ! -r "$t" ] || [ ! -w "$smc/fan1_target" ]; then
  echo "no coretemp sensor or no applesmc fan; the SMC keeps the fan"
  sleep 60
  exit 1
fi
min=$(cat $smc/fan1_min)
max=$(cat $smc/fan1_max)
# Hand the fan back to the SMC on any exit, so a dead script never leaves it pinned.
trap 'echo 2 > $smc/pwm1_enable' EXIT
trap 'exit 0' TERM INT
echo 1 > $smc/pwm1_enable
echo "manual fan control: $min to $max rpm, CPU $lo-${hi}C, GPU hold at ${ghi}C"
hold=0 last=-1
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
  if [ $r -ne $last ]; then
    echo $r > $smc/fan1_target
    echo "cpu ${c}C gpu ${gm}C -> $r rpm"
    last=$r
  fi
  sleep 1
done
