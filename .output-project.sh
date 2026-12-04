#!/bin/bash

#############################################
## prevent running by root/sudo for security concern
if [[ $(id -u) -eq 0 ]];
then
	echo "[$(basename "${BASH_SOURCE[0]}")] ERROR: prevent running by root/sudo"
	echo "[$(basename "${BASH_SOURCE[0]}")] ERROR: you should not using root/sudo to run this application"
	exit
fi
#############################################


#############################################
## env settings
SELF=$(readlink -f "$0")
HERE=${SELF%/*}
#############################################

if [ -n "$KPAPP_NAME" ];
then
    echo "KPAPP_NAME=$KPAPP_NAME" > "$HERE/temp_var.config"
elif [ -f "$HERE/temp_var.config" ];
then
    source "$HERE/temp_var.config"
    echo "load from temp_var.config, KPAPP_NAME=$KPAPP_NAME"
elif (ls "$HERE"/usr/share/metainfo/*.appdata.xml)
then
    KPAPP_NAME=$(grep -zo "<provides>.*</provides>" "$HERE"/usr/share/metainfo/*.appdata.xml |grep "<binary>" -a|sed 's/^.*<binary>//'|sed 's/<\/binary>.*$//')
    echo "use default binary name from appdata.xml, KPAPP_NAME=$KPAPP_NAME"
fi

if [ -z "$KPAPP_NAME" ];
then
    echo "project name \$KPAPP_NAME not set, plsease specify a project name and run this script."
    echo "for example:"
    echo "KPAPP_NAME=YourProjectName ./.output-project.sh"
    exit 1
fi

RETURN_NUMBER="y"

if [ -e "${HERE}/output/" ];
then
    read -p "${HERE}/output/ exists, remove it?[y/u/N]:" RETURN_NUMBER
    case $RETURN_NUMBER in
        y| Y| yes| YES)
            RETURN_NUMBER="y"
            rm -rfv "${HERE}/output/"
            ;;
        u| U| update)
            RETURN_NUMBER="u"
            echo "Will only update files in output directory."
            ;;
        *)
            RETURN_NUMBER="n"
            echo "No action was taken." >&2
            exit 1
            ;;
    esac
fi

if [[ $RETURN_NUMBER == "u" ]];
then
    for i in "${HERE}/output/opt"/*;
    do
        if [[ "$(basename "$i")" != "${KPAPP_NAME}" ]];
        then
            rm -rf "$i"
        fi
    done
fi


if [[ $RETURN_NUMBER != "n" ]];
then
    mkdir -p "${HERE}/output/"
    cat << EOF > "${HERE}/output/AppRun"
#!/bin/bash

#############################################
## env settings
SELF=\$(readlink -f "\$0")
HERE=\${SELF%/*}
#############################################

KPAPP_NAME="$KPAPP_NAME" \\
LANG=\$LANG \\
APPIMAGE=\$APPIMAGE \\
APPDIR=\$APPDIR \\
OWD=\$OWD \\
ARGV0=\$ARGV0 \\
"\$HERE"/opt/"$KPAPP_NAME"/kpapp_script/main.sh "\$@"
EOF

    chmod 0755 "${HERE}/output/AppRun"
    cp -ruv "${HERE}"/*.png "${HERE}/output/"
    cp -ruv "${HERE}"/*.desktop "${HERE}/output/"
    cp -ruv "${HERE}"/usr "${HERE}/output/"
    mkdir -p "${HERE}/output/opt/${KPAPP_NAME}"
    mkdir -p "${HERE}/output/usr/bin"
    mkdir -p "${HERE}/output/usr/share/applications"
    mkdir -p "${HERE}/output/usr/share/metainfo"
    mkdir -p "${HERE}/output/usr/share/pixmaps"

    if [[ -d "${HERE}/opt/${KPAPP_NAME}" ]];
    then
        echo "${HERE}/opt/${KPAPP_NAME}"
        echo "copy to -->"
        echo "${HERE}/output/opt/${KPAPP_NAME}"
        cp -ruv "${HERE}/opt/${KPAPP_NAME}"/* "${HERE}/output/opt/${KPAPP_NAME}/"
    elif [[ -d "${HERE}/opt/kpapp" ]];
    then
        echo "${HERE}/opt/kpapp"
        echo "copy to -->"
        echo "${HERE}/output/opt/${KPAPP_NAME}"
        cp -ruv "${HERE}/opt/kpapp"/* "${HERE}/output/opt/${KPAPP_NAME}/"
    else
        echo "Failed to copy." >&2
        echo "Cannot find ${HERE}/opt/kpapp or ${HERE}/opt/${KPAPP_NAME}" >&2
    fi

    ln -sfv /opt/"${KPAPP_NAME}"/kpapp_script/main.sh "${HERE}/output/usr/bin/${KPAPP_NAME}"

    #required by appimagetool
    chmod -R a+rX "${HERE}/output"
fi

