#!/bin/bash
# ==============================================
#    HOTEL ZAFRAN - ADVANCED MANAGEMENT SYSTEM
# ==============================================

SEP="========================================"
SUBSEP="----------------------------------------"
DB_FILE="bookings_database.txt"
STATUS_FILE="room_status.txt"
touch "$DB_FILE"

# --------- ROOM DATA ---------
ROOM_NUMBERS=(101 102 103 104 105 106 107 108 109 110 111 112 113 114 115 116 117 118 119 120)
ROOM_TYPES=("King" "Queen" "Deluxe" "Suite" "Simple" "Penthouse" "Royal" "Executive" "Luxury" "Standard" "Family" "Twin" "Studio" "Honeymoon" "Budget" "Grand" "Economy" "Super Deluxe" "VIP" "Cottage")
ROOM_PRICES=(25000 20000 15000 18000 5000 50000 35000 30000 22000 8000 15000 12000 10000 25000 4000 60000 7000 30000 45000 35000)

# Initialize or Load Room Availability
if [[ ! -f "$STATUS_FILE" ]]; then
    for i in {1..20}; do echo "1" >> "$STATUS_FILE"; done
fi
mapfile -t ROOM_AVAILABLE < "$STATUS_FILE"

save_room_status() {
    printf "%s\n" "${ROOM_AVAILABLE[@]}" > "$STATUS_FILE"
}

# --------- AMENITY PRICES ---------
PR_LAUNDRY=500; PR_WIFI=200; PR_SPA=3000; PR_POOL=1000
PR_BRK=300; PR_LUN=600; PR_DIN=700; PR_SNK=200

# --------- UTILITY FUNCTIONS ---------
pause() {
    echo; read -rp $'\t\t\t\tPress Enter to continue...' _;
}

success_msg() {
    echo -e "\n\t\t\t\t################################"
    echo -e "\t\t\t\t   >>> $1 <<<"
    echo -e "\t\t\t\t################################\n"
}

error_msg() {
    echo -e "\n\t\t\t\t!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!" >&2
    echo -e "\t\t\t\t   ERROR: $1" >&2
    echo -e "\t\t\t\t!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n" >&2
}

# Date Validator Function
get_valid_date() {
    local prompt_msg="$1"
    local input_date=""
    while true; do
        read -rp $'\t\t\t\t'"$prompt_msg" input_date
        if [[ "$input_date" =~ ^[0-9]{2}/[0-9]{2}/[0-9]{4}$ ]]; then
            local formatted_date="${input_date:6:4}-${input_date:3:2}-${input_date:0:2}"
            if date -d "$formatted_date" >/dev/null 2>&1; then
                # Trim any possible whitespace to avoid calculation errors
                echo -n "$input_date"
                return
            fi
        fi
        error_msg "Invalid Date! Please use DD/MM/YYYY (e.g. 21/01/2026)."
    done
}

find_room_index_by_number() {
    local room="$1"
    for i in "${!ROOM_NUMBERS[@]}"; do
        if [[ "${ROOM_NUMBERS[$i]}" = "$room" ]]; then echo "$i"; return; fi
    done
    echo -1
}

# ======================================================
#                AMENITIES SYSTEM
# ======================================================

calculate_amenities() {
    SERVICE_TOTAL=0
    while true; do
        echo -e "\n\t\t\t\t$SUBSEP\n\t\t\t\t  SELECT EXTRA AMENITIES\n\t\t\t\t$SUBSEP"
        echo -e "\t\t\t\t1. Laundry ($PR_LAUNDRY)\n\t\t\t\t2. Wi-fi ($PR_WIFI)\n\t\t\t\t3. Food Service\n\t\t\t\t4. Spa ($PR_SPA)\n\t\t\t\t5. Pool ($PR_POOL)\n\t\t\t\t0. Finish Selecting Amenities"
        read -rp $'\t\t\t\tChoice: ' choice
        [[ "$choice" -eq 0 ]] && break
        case "$choice" in
            1|2|4|5) 
                local p=$PR_LAUNDRY; [[ $choice -eq 2 ]] && p=$PR_WIFI; [[ $choice -eq 4 ]] && p=$PR_SPA; [[ $choice -eq 5 ]] && p=$PR_POOL
                read -rp $'\t\t\t\tDays: ' d; SERVICE_TOTAL=$((SERVICE_TOTAL + (p * d))) ;;
            3)
                while true; do
                    echo -e "\n\t\t\t\t\t1.Breakfast 2.Lunch 3.Dinner 4.Snacks 0.Back"
                    read -rp $'\t\t\t\t\tSelect Option: ' mc
                    [[ "$mc" -eq 0 ]] && break
                    read -rp $'\t\t\t\t\tDays: ' fd
                    case $mc in 1) p=$PR_BRK;; 2) p=$PR_LUN;; 3) p=$PR_DIN;; 4) p=$PR_SNK;; esac
                    SERVICE_TOTAL=$((SERVICE_TOTAL + (p * fd)))
                done ;;
        esac
    done
}

# ======================================================
#                BOOKING & CHECKOUT LOGIC
# ======================================================

process_booking() {
    local user_type="$1" name="$2"
    read -rp $'\t\t\t\tEnter Room Number: ' rnum
    local idx=$(find_room_index_by_number "$rnum")

    if [[ "$idx" -ge 0 && "${ROOM_AVAILABLE[$idx]}" -eq 1 ]]; then
        # Ensure days is a valid number
        while true; do
            read -rp $'\t\t\t\tEnter Number of Days: ' days
            [[ "$days" =~ ^[0-9]+$ ]] && break
            error_msg "Please enter a valid number of days."
        done

        local serv=0
        read -rp $'\t\t\t\tAdd amenities/meals? (y/n): ' am_opt
        [[ "$am_opt" == "y" ]] && { calculate_amenities; serv=$SERVICE_TOTAL; }

        cindate=$(get_valid_date "Check-in Date (DD/MM/YYYY): ")
        read -rp $'\t\t\t\tCheck-in Time (HH:MM): ' cintime
        read -rp $'\t\t\t\tCheck-out Time (HH:MM): ' couttime

        # --- REVISED CALCULATION LOGIC ---
        local base_price=${ROOM_PRICES[$idx]}
        local room_cost=$(( base_price * days ))
        local total_amount=$(( room_cost + serv ))
        
        ROOM_AVAILABLE[$idx]=0
        save_room_status
        
        local entry="$name|$rnum|$days|$room_cost|$serv|$total_amount|$cindate|$cintime|$couttime"
        echo "$entry" >> "$DB_FILE"
        echo "$entry" >> "${name}_bookings.txt"
        
        success_msg "BOOKING SUCCESSFUL"
        echo -e "\t\t\t\tRoom Number: $rnum"
        echo -e "\t\t\t\tDuration: $days Day(s)"
        echo -e "\t\t\t\tRoom Cost: $room_cost Tk."
        echo -e "\t\t\t\tService Cost: $serv Tk."
        echo -e "\t\t\t\tCheck-in: $cindate at $cintime"
        echo -e "\t\t\t\t--------------------------------"
        echo -e "\t\t\t\tTotal Amount: $total_amount Tk."
    else
        error_msg "Room $rnum is already booked or invalid."
    fi
}

admin_checkout() {
    read -rp $'\t\t\t\tEnter Room Number to Checkout: ' rnum
    local idx=$(find_room_index_by_number "$rnum")

    if [[ "$idx" -ge 0 ]]; then
        if [[ "${ROOM_AVAILABLE[$idx]}" -eq 0 ]]; then
            ROOM_AVAILABLE[$idx]=1
            save_room_status
            success_msg "CHECKOUT SUCCESSFUL"
            echo -e "\t\t\t\tRoom $rnum is now Available."
        else
            error_msg "Room $rnum is already Available."
        fi
    else
        error_msg "Invalid Room Number."
    fi
}

# ======================================================
#                HISTORY VIEW
# ======================================================

display_history() {
    local target_user="$1"
    local file_to_read="$DB_FILE"
    [[ -n "$target_user" ]] && file_to_read="${target_user}_bookings.txt"
    
    if [[ ! -f "$file_to_read" ]]; then
        error_msg "No booking records found."
        return
    fi

    echo -e "\n\t\t$SEP$SEP"
    printf "\t\t%-10s %-5s %-5s %-10s %-10s %-10s %-12s %-8s %-8s\n" "Name" "Room" "Days" "Room-Tk" "Serv-Tk" "Total-Tk" "Date" "In" "Out"
    echo -e "\t\t$SUBSEP$SUBSEP"

    while IFS='|' read -r name room days rcost scost total cdate cin cout; do
        printf "\t\t%-10s %-5s %-5s %-10s %-10s %-10s %-12s %-8s %-8s\n" "$name" "$room" "$days" "$rcost" "$scost" "$total" "$cdate" "$cin" "$cout"
    done < "$file_to_read"
}

# ======================================================
#                MENUS
# ======================================================

admin_menu() {
    while true; do
        echo -e "\n\t\t\t\t$SEP\n\t\t\t\t              ADMIN MENU\n\t\t\t\t$SEP"
        echo -e "\t\t\t\t1. View Room Availability\n\t\t\t\t2. Display Rooms By Budget\n\t\t\t\t3. Book A Room For A Customer\n\t\t\t\t4. View Customer Data \n\t\t\t\t5. Customer Checkout\n\t\t\t\t6. Logout"
        read -rp $'\n\t\t\t\tChoice: ' ch
        case $ch in
            1)  echo -e "\n\t\t\tRoom\tType\t\tStatus\t\tPrice"
                for i in "${!ROOM_NUMBERS[@]}"; do
                    local st="Available"; [[ ${ROOM_AVAILABLE[$i]} -eq 0 ]] && st="Booked"
                    printf "\t\t\t%-5s\t%-12s\t%-12s\t%d Tk\n" "${ROOM_NUMBERS[$i]}" "${ROOM_TYPES[$i]}" "$st" "${ROOM_PRICES[$i]}"
                done; pause ;;
            2)  read -rp $'\t\t\t\tBudget: ' b
                echo -e "\n\t\t\tRoom\tType\t\tStatus\t\tPrice"
                for i in "${!ROOM_NUMBERS[@]}"; do
                    if [[ ${ROOM_AVAILABLE[$i]} -eq 1 && ${ROOM_PRICES[$i]} -le $b ]]; then
                        printf "\t\t\t%-5s\t%-12s\t%-12s\t%d Tk\n" "${ROOM_NUMBERS[$i]}" "${ROOM_TYPES[$i]}" "Available" "${ROOM_PRICES[$i]}"
                    fi
                done; pause ;;
            3) read -rp $'\t\t\t\tCustomer Name: ' cn; process_booking "Admin" "$cn"; pause ;;
            4) display_history ""; pause ;;
            5) admin_checkout; pause ;;
            6) success_msg "ADMIN LOGGED OUT"; break ;;
        esac
    done
}

user_menu() {
    local u="$1"
    while true; do
        echo -e "\n\t\t\t\t$SEP\n\t\t\t\t              USER MENU ($u)\n\t\t\t\t$SEP"
        echo -e "\t\t\t\t1. View Room Availability\n\t\t\t\t2. Display Rooms By Budget\n\t\t\t\t3. Make A Booking\n\t\t\t\t4. View My Booking History\n\t\t\t\t5. Logout"
        read -rp $'\n\t\t\t\tChoice: ' ch
        case $ch in
            1)  echo -e "\n\t\t\tRoom\tType\t\tStatus\t\tPrice"
                for i in "${!ROOM_NUMBERS[@]}"; do
                    local st="Available"; [[ ${ROOM_AVAILABLE[$i]} -eq 0 ]] && st="Booked"
                    printf "\t\t\t%-5s\t%-12s\t%-12s\t%d Tk\n" "${ROOM_NUMBERS[$i]}" "${ROOM_TYPES[$i]}" "$st" "${ROOM_PRICES[$i]}"
                done; pause ;;
            2)  read -rp $'\t\t\t\tBudget: ' b
                echo -e "\n\t\t\tRoom\tType\t\tStatus\t\tPrice"
                for i in "${!ROOM_NUMBERS[@]}"; do
                    if [[ ${ROOM_AVAILABLE[$i]} -eq 1 && ${ROOM_PRICES[$i]} -le $b ]]; then
                        printf "\t\t\t%-5s\t%-12s\t%-12s\t%d Tk\n" "${ROOM_NUMBERS[$i]}" "${ROOM_TYPES[$i]}" "Available" "${ROOM_PRICES[$i]}"
                    fi
                done; pause ;;
            3) process_booking "User" "$u"; pause ;;
            4) display_history "$u"; pause ;;
            5) success_msg "USER LOGGED OUT"; break ;;
        esac
    done
}

# ======================================================
#                MAIN LOOP
# ======================================================

while true; do
    echo -e "\n\n\t\t\t\t\t      HOTEL ZAFRAN"
    echo -e "\t\t\t\t$SEP\n\t\t\t\t\tHOTEL MANAGEMENT SYSTEM\n\t\t\t\t$SEP"
    echo -e "\t\t\t\t 1. Admin Login\n\t\t\t\t 2. User Signup / Login\n\t\t\t\t 3. Exit"
    read -rp $'\n\t\t\t\tEnter Choice: ' choice
    case "$choice" in
        1) read -rp $'\t\t\t\tUser: ' u; read -rsp $'\t\t\t\tPass: ' p; echo
           if [[ "$u" == "admin" && "$p" == "admin@123" ]]; then success_msg "ADMIN LOGIN SUCCESS"; admin_menu; else error_msg "Invalid Admin Credentials!"; fi ;;
        2) echo -e "\t\t\t\t1. Login 2. Sign Up"
           read -rp $'\t\t\t\tChoice: ' o
           if [[ "$o" -eq 1 ]]; then
               read -rp $'\t\t\t\tUser: ' u; read -rsp $'\t\t\t\tPass: ' p; echo
               if [[ -f "${u}.txt" && "$(head -n 1 "${u}.txt")" == "$p" ]]; then success_msg "LOGIN SUCCESSFUL"; user_menu "$u"; else error_msg "Login Failed!"; fi
           else
               read -rp $'\t\t\t\tNew User: ' u; read -rsp $'\t\t\t\tPass: ' p; echo; read -rp $'\t\t\t\tContact: ' c
               echo "$p" > "${u}.txt"; echo "User: $u | Contact: $c" >> "${u}.txt"
               success_msg "SIGNUP SUCCESSFUL"; user_menu "$u"
           fi ;;
        3) exit 0 ;;
    esac
done
