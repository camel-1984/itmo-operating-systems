#!/bin/bash

ps -eo pid,stat | grep -E '^[[:space:]]*[0-9]+ [RSDZT]' | awk '{print $1}'

#!/bin/bash

ps -eo pid=,etimes= --sort=-start_time | tail -n 1 | awk '{ print $1, $2 }'

#!/bin/bash

ps -eo pid= --sort=-start_time | head -n 1

#!/bin/bash

sleep 10000 &
pid=$!

cd /proc/$pid || exit 1

sudo tail -n 5 stack

grep -E '^(Name|PPid|Kthread|Tgid|Pid):' status

#!/bin/bash

n=$1

for pid in $(ps -eo pid=,etimes= | awk -v n="$n" '$2 < n {print $1}'); do
    if [ "$pid" -ne "$$" ]; then
        kill "$pid" && echo "$pid" >> killed.log
    fi
done

#!/bin/bash

ps -eo pid=,rss= | \
awk '{ sum += $2; print $1, $2 } END { print "TOTAL", sum }' | \
sort -k2 -n

#!/bin/bash

strace -e trace=network -o troubleshooting_network.log ./troubleshooting_linux_arm64

strace -e trace=file -o troubleshooting_file.log ./troubleshooting_linux_arm64

tail -n 10 troubleshooting_file.log

mkdir /home/bigmuscles2010/requiredDir && \
touch /home/bigmuscles2010/requiredDir/requiredFile

#!/bin/bash

strace -e trace=signal -o signal.log ./troubleshooting_linux_arm64 ; \
grep -E 'SIGUSR1|SIGUSR2' signal.log 

# kill -SIGUSR1 $(pgrep -f troubleshooting_linux_arm64)

#!/bin/bash

for p in /proc/[0-9]*; do
  pid=$(basename "$p")

  ppid=$(awk '$1=="PPid:"{print $2}' "$p/status") || continue

  awk -F: -v pid="$pid" -v ppid="$ppid" '
    $1 ~ /sum_exec_runtime/ {sum=$2}   
    $1 ~ /^nr_switches/     {sw=$2}
    END{
      art = (sw>0 ? sum/sw : 0)
      printf "%s\tProcessID=%s : Parent_ProcessID=%s : Average_Running_Time=%.6f\n", \
	ppid, pid, ppid, art
    }' "$p/sched" 
done | sort -n -k1,1 | cut -f2- > 9.log


#!/bin/bash

awk -F'Parent_ProcessID=| : Average_Running_Time=' '
{
    ppid = $2
    art = $3

    if (prev_ppid != "" && ppid != prev_ppid) {
        printf "Average_Running_Children_of_ParentID=%s is %.6f\n", prev_ppid, (cnt ? sum/cnt : 0)
        sum = 0
        cnt = 0
    }

    print

    sum += art
    cnt++
    prev_ppid = ppid
}
END {
    if (prev_ppid != "")
        printf "Average_Running_Children_of_ParentID=%s is %.6f\n", prev_ppid, (cnt ? sum/cnt : 0)
}
' 9.log > 10.log

#!/bin/bash

max_rss=0
max_pid=0
max_name=""

for p in /proc/[0-9]*; do
    pid=$(basename "$p")

    rss=$(awk '$1=="VmRSS:"{print $2}' "$p/status")
    [ -z "$rss" ] && continue

    if [ "$rss" -gt "$max_rss" ]; then
        max_rss=$rss
        max_pid=$pid
        max_name=$(awk '$1=="Name:"{print $2}' "$p/status")
    fi
done

echo "PID=$max_pid NAME=$max_name RSS=$max_rss"

#!/bin/bash

N=$1

for p in /proc/[0-9]*; do
    pid=$(basename "$p")

    stat=$(cat "$p/stat") || continue

    utime=$(echo "$stat" | awk '{print $14}')
    stime=$(echo "$stat" | awk '{print $15}')

    total_ticks=$((utime + stime))

    hz=$(getconf CLK_TCK)

    runtime=$((total_ticks / hz))

    if [ "$runtime" -gt "$N" ]; then
        renice +5 -p "$pid"
    fi
done