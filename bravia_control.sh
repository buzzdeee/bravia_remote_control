#!/bin/sh

#echo "$1" >>/tmp/log

# OpenBSD native Sony Bravia Simple IP Controller (With Station Mapping)

TV_IP="10.66.0.6" # Replace with your TV's static IP
PORT=20060

# --- CHANNEL STATION MAPPER ---
# Format: map_to_number "STATION_NAME"
# Maps friendly station names directly to your working 1-50 channel numbers.
map_to_number() {
    case "$1" in
        "ARD")       echo "1" ;;
        "ZDF")       echo "2" ;;
        "ZDF_NEO")  	echo "3" ;;
        "ZDF_INFO")  echo "4" ;;
        "3SAT")		echo "5" ;;
        "KiKa")		echo "6" ;;
        "Arte")		echo "7" ;;
        "Phoenix")	echo "8" ;;
        "RBB")		echo "9" ;;
        "MDR")		echo "10" ;;
        "SWR")		echo "11" ;;
        "BR")		echo "12" ;;
        "NDR")		echo "13" ;;
        "WDR")		echo "14" ;;
        "HR")		echo "15" ;;
        "Pro7")		echo "16" ;;
        "SAT1")		echo "17" ;;
        "VOX")		echo "18" ;;
        "RTL2")		echo "19" ;;
        "Tele5")	echo "20" ;;
        "Kabel1")	echo "21" ;;
        "Kabel1Doku")	echo "22" ;;
        "Welt")		echo "23" ;;
        "Nitro")	echo "24" ;;
        "Pro7MAXX")	echo "25" ;;
        "RTLup")	echo "26" ;;
        "SuperRTL")	echo "27" ;;
        "ToggoPlus")	echo "28" ;;
        "TLC")		echo "29" ;;
        "SAT1Gold")	echo "30" ;;
        "DeepHouse")	echo "31" ;;
        *)           echo ""  ;; # Unknown station
    esac
}

# Reverse Mapper: Translates numeric TV response indexes back to station names
map_to_name() {
    case "$1" in
        "1") echo "ARD" ;;
        "2") echo "ZDF" ;;
        "3") echo "ZDF Neo" ;;
        "4") echo "ZDF Info" ;;
        "5") echo "3 Sat" ;;
        "6") echo "KiKa" ;;
        "7") echo "Arte" ;;
        "8") echo "Phoenix" ;;
        "9") echo "RBB" ;;
        "10") echo "MDR" ;;
        "11") echo "SWR" ;;
        "12") echo "BR" ;;
        "13") echo "NDR" ;;
        "14") echo "WDR" ;;
        "15") echo "HR" ;;
        "16") echo "Pro 7" ;;
        "17") echo "Sat 1" ;;
        "18") echo "VOX" ;;
        "19") echo "RTL 2" ;;
        "20") echo "Tele 5" ;;
        "21") echo "Kabel 1" ;;
        "22") echo "Kabel 1 Doku" ;;
        "23") echo "Welt" ;;
        "24") echo "Nitro" ;;
        "25") echo "Pro 7 MAXX" ;;
        "26") echo "RTLup" ;;
        "27") echo "SuperRTL" ;;
        "28") echo "Toggo Plus" ;;
        "29") echo "TLC" ;;
        "30") echo "Sat 1 Gold" ;;
        "31") echo "Deep House" ;;
        *)   echo "Unknown Channel ($1)" ;;
    esac
}

case "$1" in
    POWER_ON|ON)
        /usr/local/bin/wol -i 10.66.0.255 fc:f1:52:3c:d7:95 2>>/dev/null >>/dev/null
	echo "ON"
        ;;
    POWER_OFF|OFF)
        printf '*SCPOWR0000000000000000\n' | nc -w 2 $TV_IP $PORT 2>>/dev/null >>/dev/null
	echo "OFF"
        ;;
    POWER_STATUS|"")
        # Query TV power state
        RAW_POW=$(printf '*SEPOWR################\n' | nc -w 2 $TV_IP $PORT)
        # Expected replies: *SAPOWR0000000000000001 (ON) or *SAPOWR0000000000000000 (OFF)
        case "$RAW_POW" in
            *1) echo "ON" ;;
            *)  echo "OFF" ;;
        esac
        ;;
    VOLUME_UP)
        printf '*SCVOLU0000000000000001\n' | nc -w 2 $TV_IP $PORT
        ;;
    VOLUME_DOWN)
        printf '*SCVOLU0000000000000000\n' | nc -w 2 $TV_IP $PORT
        ;;
    MUTE)
        printf '*SCMUTI0000000000000001\n' | nc -w 2 $TV_IP $PORT
        ;;
    UNMUTE)
        printf '*SCMUTI0000000000000000\n' | nc -w 2 $TV_IP $PORT
        ;;
    CHAN_STATUS)
        # 1. Query current channel index from TV firmware
        RAW_RESPONSE=$(printf '*SECHNN################\n' | nc -w 2 $TV_IP $PORT)
        
        # 2. Extract numeric section from answer payload (*SACHNN00000002.0000000)
        # Cuts out characters 9 to 16
        RAW_NUM=$(echo "$RAW_RESPONSE" | cut -c 9-15)
        
        if [ -z "$RAW_NUM" ]; then
            echo "Error: Could not retrieve status from TV."
            exit 1
        fi
        
        # 3. Strip padding zeros to get the clean decimal number
        CLEAN_NUM=$(echo "$RAW_NUM" | sed 's/^0*//')
        [ -z "$CLEAN_NUM" ] && CLEAN_NUM=0
        
        # 4. Perform reverse-lookup map to print station name
        map_to_name "$CLEAN_NUM"
        ;;
    CHAN_*)
        # 1. Extract name parameter, normalizing spaces to underscores
        STATION_PARAM=$(echo "$1" | cut -d'_' -f2- | tr ' ' '_')
        
        # 2. Check if input is a direct station name mapping
        CLEAN_NUM=$(map_to_number "$STATION_PARAM")
        
        # 3. Fallback: If it's not a named station, treat it as a direct numeric channel
        if [ -z "$CLEAN_NUM" ]; then
            CLEAN_NUM=$(echo "$STATION_PARAM" | sed 's/^0*//')
        fi
        
        # Safety catch for null values
        if [ -z "$CLEAN_NUM" ]; then
            echo "Invalid Channel or Station: $1"
            exit 1
        fi
        
        # 4. Format strictly as an 8-digit Base-10 Decimal integer
        FORMATTED_CHAN=$(printf "%08d" "$CLEAN_NUM")
        
        # 5. Fire command to the TV
        printf "*SCCHNN%s.0000000\n" "$FORMATTED_CHAN" | nc -w 2 $TV_IP $PORT
        ;;
    *)
        echo "Usage: $0 {POWER_ON|POWER_OFF|VOLUME_UP|VOLUME_DOWN|MUTE|UNMUTE|STATUS|CHAN_[STATION/NUM]}"
        exit 1
        ;;
esac
