#!/usr/bin/bash
# The rsync password and support server addresses come from a site config
# file that is not kept in git. See itd-fwcreator.conf.sample.
ITD_CONF="${ITD_FWCREATOR_CONF:-/etc/itd-fwcreator.conf}"
if [ ! -f "$ITD_CONF" ]
then
    /usr/bin/echo "Missing config file $ITD_CONF (copy itd-fwcreator.conf.sample and fill it in)"
    exit 1
fi
. "$ITD_CONF"
ports="${SUPPORT_SSH_PORTS:-1022}"
export RSYNC_PASSWORD
support_ips="${SUPPORT_IPS:-127.0.0.1}"
s_ips=$( /usr/bin/echo $support_ips )
for support_ip in $s_ips
do
    /usr/bin/echo "Checking support server at $support_ip..."
    check_rsync=$( /usr/bin/nc -z -n -w5 $support_ip 873 && /bin/echo "OK" )
    [ "$check_rsync" = "OK" ] && break
    for ssh_port in $ports
    do
	check_port_open=$( /usr/bin/nc -z -n -w5 $support_ip $ssh_port && /bin/echo "OK" )
	[ "$check_port_open" = "OK" ] && break
    done
    if [ "$check_port_open" = "OK" ]
    then
	[ "$USER" = "local" ] && check_support_rsync=$( /usr/bin/ssh -q -x -M -O check -o ConnectTimeout=20 -p $ssh_port $support_ip /usr/bin/nmap -p 873 127.0.0.1 | /bin/grep "873/tcp open" ) || check_support_rsync=$( /usr/bin/sudo -u local /usr/bin/ssh -q -x -M -O check -o ConnectTimeout=20 -p $ssh_port $support_ip /usr/bin/nmap -p 873 127.0.0.1 | /bin/grep "873/tcp open" )
    fi
    local_rsync=$( /usr/bin/pgrep -f "ssh -fN -q -x -M -O check -o ConnectTimeout=20 -T .+ -L 127.0.0.1:10873:127.0.0.1:873" )
    if [ -z "$local_rsync" -a -n "$check_support_rsync" ]
    then
	[ "$USER" = "local" ] && /usr/bin/ssh -fN -q -x -M -O check -o ConnectTimeout=20 -T -p $ssh_port -L 127.0.0.1:10873:127.0.0.1:873 $support_ip || /usr/bin/sudo -u local /usr/bin/ssh -fN -q -x -M -O check -o ConnectTimeout=20 -T -p $ssh_port -L 127.0.0.1:10873:127.0.0.1:873 $support_ip
    fi
    sleep 3
    check_rsync=$( /usr/bin/nc -z -n -w5 127.0.0.1 10873 && /bin/echo "OK" )
    if [ "$check_rsync" = "OK" ]
    then
	support_ip="127.0.0.1:10873"
	break
    fi
done

if [ "$check_rsync" = "OK" ]
then
    cd isos/AIPC
    iso="AIPC.iso"
    /usr/bin/echo "#############################################################################"
    /usr/bin/echo "		Building ISO file $iso..."
    /usr/bin/echo "#############################################################################"
    [ "$USER" = "local" ] && /usr/bin/rsync -auv --progress rsync://local@$support_ip/Deploy/iThunder/Firmware/AIPC/* live || /usr/bin/sudo -u local /usr/bin/rsync -auv --progress rsync://local@$support_ip/Deploy/iThunder/Firmware/AIPC/* live
    /bin/echo "Making ISO file $iso..."
    [ "$USER" = "local" ] && /usr/bin/mkisofs -v -J -r -V AIPC -input-charset=utf-8 -cache-inodes -J -l -b grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o /data/ISOs/$iso . || /usr/bin/sudo -u local /usr/bin/mkisofs -v -J -r -V AIPC -input-charset=utf-8 -cache-inodes -J -l -b grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o /data/ISOs/$iso .
    /usr/bin/echo "Done."
else
    /usr/bin/echo "No support server found!"
fi
exit 0
