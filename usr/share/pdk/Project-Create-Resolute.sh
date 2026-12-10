#!/usr/bin/bash
###############################################################################
# Firmware Utility Tools
# Copyright (C) 2008-2026 by Thien Minh Management JS Co.
# Author: Hoang Le Minh <hlminh@cloudgate.vn>
# Last updated: 06 Oct 2026
###############################################################################
# The project directory holds the buildroot (a full Ubuntu system used to
# build the images) plus targets/.  Check for the buildroot itself, not just
# the directory: an existing /data/iTC-R with only targets/ inside cannot make
# images.  create-project installs a missing buildroot and keeps targets/.
# mksquashfs (squashfs-tools) is checked too: it is installed with the other
# buildroot packages after the base system, and a failed package install used
# to leave a buildroot that could not make images.
if [ ! -x "/data/iTC-R/bin/bash" ] || [ ! -x "/data/iTC-R/usr/bin/mksquashfs" ]
then
    /usr/bin/echo "#############################################################################"
    /usr/bin/echo "	Creating the iThunderClouds Project buildroot..."
    /usr/bin/echo "#############################################################################"
    /usr/bin/image-creator --command=create-project \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --project-desc='Resolute Raccoon (26.04.1 LTS)' \
                        --project-path='/data/iTC-R'
fi

if [ ! -x "/data/iTC-R/bin/bash" ] || [ ! -x "/data/iTC-R/usr/bin/mksquashfs" ]
then
    /usr/bin/echo "The firmware buildroot in /data/iTC-R is incomplete, see the errors above!"
    exit 1
fi
/usr/bin/mkdir -p /data/iTC-R/targets
/usr/bin/echo "#############################################################################"
/usr/bin/echo "	Firmware Utility for iThunderClouds. Please select a target name:"
/usr/bin/echo "#############################################################################"
cd /data/iTC-R/targets
select target in Init *;
do
    /usr/bin/echo You picked $target \($REPLY\)
    break;
done

while [ 1 ]
do
    /usr/bin/echo "#############################################################################"
    /usr/bin/echo "	Select a Task..."
    /usr/bin/echo "#############################################################################"
    select task in UpdateProject NewTarget UmountTarget CreateImage RunCommandInProject RunCommandInTarget InstallFSet Exit
    do
	/usr/bin/echo You picked $task \($REPLY\)
	break
    done

    case $task in
	CreateProject)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Creating a new Project..."
	/usr/bin/echo "#############################################################################"
	/usr/usr/bin/image-creator --command=create-project \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --project-desc='Resolute Raccoon (26.04.1 LTS)' \
                        --project-path='/data/iTC-R'
	;;

	UpdateProject)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Updating iThunderClouds Project..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/image-creator --command=update-project \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --project-desc='Resolute Raccoon (26.04.1 LTS)'
	;;

	RunCommandInProject)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Run a command inside a Project..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "Type a command"
	read command
	/usr/bin/image-creator --command=run-project \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --project-desc='Resolute Raccoon (26.04.1 LTS)' \
                        --run-command="$command"
	;;

	NewTarget)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Adding a new Target to an existing Project..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "Please type a new target name"
	read newTarget
	/usr/bin/image-creator --command=create-target \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --project-desc='Resolute Raccoon (26.04.1 LTS)' \
                        --target-name="$newTarget"
			#--run-command='/bin/cp -rf /usr/share/pdk/ithunder-resolute.list /data/iTC-N/targets/$newTarget/etc/apt/sources.list.d'
			#--run-command='/bin/cp -rf /usr/share/pdk/ithunder.asc /data/iTC-N/targets/$newTarget/etc/apt/trusted.gpg.d'
                        #--run-command='apt install -y wget'
	                #--run-command='apt install -y gnupg2'
	                #--run-command='wget http://127.0.0.1/ithunder/ithunder.asc'
	                #--run-command='apt-key add ithunder.asc'
	                #--run-command='tee /etc/apt/trusted.gpg.d/ithunder.asc'
	                #--run-command='apt update'
	                #--run-command='apt -y upgrade'
	;;

	UmountTarget)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Umount $target Target..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/image-creator --command=umount-target \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --target-name="$target"
	;;

	RunCommandInTarget)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Run a command inside $target Target..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "Please type a command name"
	read command
	/usr/bin/image-creator --command=run-target \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --target-name="$target" \
                        --run-command="$command"
	;;

	#UpdateTarget)
	#/bin/echo "#############################################################################"
	#/bin/echo "	Updating $target Target..."
	#/bin/echo "#############################################################################"
	#/usr/bin/image-creator  --command=update-target \
        #                --project-name='iThunderClouds' \
        #                --target-name="$target"
	#;;

	InstallFSet)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Installing a Function Set (fset) into $target Target..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "Please type a set name"
	read setname
	/usr/bin/image-creator --command=install-fset \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --target-name="$target" \
                        --fset="$setname"
	;;

	CreateImage)
	/usr/bin/echo "#############################################################################"
	/usr/bin/echo "	Create $target Image..."
	/usr/bin/echo "#############################################################################"
	/usr/bin/image-creator --command=create-live-usb \
                        --platform-name='ithunder-amd64-ubuntu-resolute' \
                        --project-name='iThunderClouds-Resolute' \
                        --target-name="$target" \
                        --image-name="$target.img"
	;;

	Exit)
	    break
	;;
    esac
done
