#!/bin/bash

##############################################
## Bash source setting
if [[ $KPAPP_PLUGIN_IMAGESHOW_SOURCED -eq 1 ]];
then
    return
else
    KPAPP_PLUGIN_IMAGESHOW_SOURCED=1
    export KPAPP_PLUGIN_IMAGESHOW_SOURCED
fi


# only for code analysis with coc.vim
source ./kpapp-debug.sh 2>/dev/null
##############################################


##############################################
## detect terminal type
# Export env:
#   $KPAPP_IMAGESHOW_TYPE
function imageshow_test_terminal() {

    declare -g KPAPP_IMAGESHOW_TYPE

    # if support sixel
    IFS=";?c" read -a REPLY -s -t 1 -d "c" -p $'\e[c' >&2
    for code in "${REPLY[@]}"; do
	if [[ $code == "4" ]]; then
        export KPAPP_IMAGESHOW_TYPE="sixel"
	    #break
        return
	fi
    done

    # if using terminology
    if [ -n "$TERMINOLOGY" ];
    then
        export KPAPP_IMAGESHOW_TYPE="terminology"
        return
    fi

    # if support kitty
    if (kitten icat > /dev/null 2>&1);
    then
        export KPAPP_IMAGESHOW_TYPE="kitty"
        return
    fi

    # if none of above was supported
    export KPAPP_IMAGESHOW_TYPE="none"

}
##############################################


#############################################
## show game cover image
# Required env:
#   $APPDIR
#   $KPAPP_NAME
#   $KPAPP_IMAGESHOW_TYPE
#
function imageshow_show_coverimage() {
    if [ -z "$APPDIR" ];
    then
        echo "(APPDIR not found, cannot find cover image)"
        return
    fi

    if [ -z "$KPAPP_NAME" ];
    then
        KPAPP_NAME="kpapp"
    fi

    if [[ "$KPAPP_IMAGESHOW_TYPE" == "sixel" ]];
    then
        cat "${APPDIR}"/opt/"${KPAPP_NAME}"/kpapp_other/cover/*.sixel
    elif [[ "$KPAPP_IMAGESHOW_TYPE" == "terminology" ]] && (command -v tycat >/dev/null 2>&1);
    then
        tycat "${APPDIR}"/opt/"${KPAPP_NAME}"/kpapp_other/cover/*.png
    elif [[ "$KPAPP_IMAGESHOW_TYPE" == "kitty" ]] && (command -v kitten >/dev/null 2>&1);
    then
        kitten icat "${APPDIR}"/opt/"${KPAPP_NAME}"/kpapp_other/cover/*.png
    else
        echo "(terminal does not support showing image)"
    fi

}
#############################################
