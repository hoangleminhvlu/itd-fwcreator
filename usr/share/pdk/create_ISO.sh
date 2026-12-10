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
    /usr/bin/echo "Creating ISO file for iThunderClouds. Please select a list of BoxID, separated by a space:"
    read boxlist
    if [ -z "$boxlist" ]
    then
	boxlist="no"
	/usr/bin/echo "You selected no box"
    fi
    /usr/bin/echo "Please select a prefix (only needed for cloudbox/server):"
    read pflist
    if [ -z "$pflist" ]
    then
	pflist="no"
	/usr/bin/echo "You selected no prefix"
    fi
    /usr/bin/echo "Please sesect a firmware:"
    cd isos
    select fwlist in *;
    do
	/usr/bin/echo You picked $fwlist \($REPLY\)
	break
    done

    for firmware in $fwlist
    do
	[ "$firmware" = "AIPC" ] && f="AIPC" || f="$firmware"
	cd $f
	for box in $boxlist
	do
	    if [ "$box" = "no" ]
	    then
		box=""
	    fi
	    for pf in $pflist
	    do
		if [ "$pf" = "no" ]
		then
		    pf=""
		fi
		if [ -n "$box" ]
		then
		    prefix="$f-$box$pf"
		else
		    prefix="$f"
		fi
		iso="$prefix.iso"
		/usr/bin/echo "#############################################################################"
		/usr/bin/echo "		Building ISO file $iso..."
		/usr/bin/echo "#############################################################################"
		[ "$USER" = "local" ] && /usr/bin/rsync -auv --progress rsync://local@$support_ip/Deploy/iThunder/Firmware/$f/* boot || /usr/bin/sudo -u local /usr/bin/rsync -auv --progress rsync://local@$support_ip/Deploy/iThunder/Firmware/$f/* boot
		[ "$USER" = "local" ] && /usr/bin/rsync -auv --progress rsync://local@$support_ip/Deploy/Boot/* boot || /usr/bin/sudo -u local /usr/bin/rsync -auv --progress rsync://local@$support_ip/Deploy/Boot/* boot
		[ "$USER" = "local" ] && /usr/bin/sed -E "s/title iThunderClouds .+$/title iThunderClouds $f/g" -i "/data/isos/$f/boot/grub/menu.lst" || /usr/bin/sudo -u local /bin/sed -E "s/title iThunderClouds .+$/title iThunderClouds $f/g" -i "/data/isos/$f/boot/grub/menu.lst"
		[ "$USER" = "local" ] && /usr/bin/rsync -av --progress rsync://local@$support_ip/Deploy/iThunder/Config/cloudbox.conf-$prefix boot/cloudbox.conf || /usr/bin/sudo -u local /usr/bin/rsync -av --progress rsync://local@$support_ip/Deploy/iThunder/Config/cloudbox.conf-$prefix boot/cloudbox.conf
		/usr/bin/echo "Making ISO file $iso..."
		[ "$USER" = "local" ] && /usr/bin/mkisofs -v -J -r -V $prefix -input-charset=utf-8 -cache-inodes -J -l -b boot/grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o /data/ISOs/$iso . || /usr/bin/sudo -u local /usr/bin/mkisofs -v -J -r -V $prefix -input-charset=utf-8 -cache-inodes -J -l -b boot/grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o /data/ISOs/$iso .
		/usr/bin/cp -rf /data/ISOs/$iso /export/community/Deploy/ISOs
	    done
	done
    done
    /usr/bin/echo "Done."
else
    /usr/bin/echo "No support server found!"
fi
exit 0
