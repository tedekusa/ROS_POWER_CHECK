:local ifName "ifName";  # e.g "ether2"
:local scheduleName "YOUR_SCHEDULE_NAME_HERE";

:local telegramBotTokenChannel "BOT_TOKEN_ONE";
:local telegramChatIdChannel "CHAT_ID_ONE";

:local telegramBotTokenPrivate "BOT_TOKEN_TWO";
:local telegramChatIdPrivate "CHAT_ID_TWO";

:local powerWasOnMessage "POWER_ON";
:local powerWasOffMessage "POWER_OFF";

:local currentFlag [/system scheduler get [find name=$scheduleName] comment];

:local getCurrentTime do={
    :local currentDate [/system clock get date];    # 2025-11-12
    :local currentTime [/system clock get time];    # 23:10:25
    :local currentDateTime ($currentDate."_".[:pick $currentTime 0 5]); # Format: yyyy-MM-DD_HH:mm

    :return $currentDateTime;
}

:local calculateDifference do={

    # --- input values ---
    :local currentTimeStr ($current); # Format: yyyy-MM-DD_HH:mm
    :local lastTimeStr    ($last);    # Format: yyyy-MM-DD_HH:mm

    # --- parse current date/time ---
    :local currentDate [:pick $currentTimeStr 0 10];
    :local currentTime [:pick $currentTimeStr 11 16];
    :local year [:tonum [:pick $currentDate 0 4]];
    :local month [:tonum [:pick $currentDate 5 7]];
    :local day [:tonum [:pick $currentDate 8 10]];
    :local hour [:tonum [:pick $currentTime 0 2]];
    :local minute [:tonum [:pick $currentTime 3 5]];

    # --- parse previous date/time from comment ---
    :local lastDate [:pick $lastTimeStr 0 10];
    :local lastTime [:pick $lastTimeStr 11 16];
    :local lastYear [:tonum [:pick $lastDate 0 4]];
    :local lastMonth [:tonum [:pick $lastDate 5 7]];
    :local lastDay [:tonum [:pick $lastDate 8 10]];
    :local lastHour [:tonum [:pick $lastTime 0 2]];
    :local lastMinute [:tonum [:pick $lastTime 3 5]];

    # --- days per month ---
    :local daysInMonth { "1"=31; "2"=28; "3"=31; "4"=30; "5"=31; "6"=30; "7"=31; "8"=31; "9"=30; "10"=31; "11"=30; "12"=31 };

    # check leap year (simple rule)
    :if (((($year % 4) = 0) && (($year % 100) != 0)) || (($year % 400) = 0)) do={
        :set ($daysInMonth->2) 29;
    }

    # --- initialize difference counters ---
    :local diffDays 0;
    :local diffHours 0;
    :local diffMinutes 0;

    # --- compare years ---
    :if ($year != $lastYear) do={
        :local yearDiff ($year - $lastYear);
        :set diffDays ($diffDays + ($yearDiff * 365));
    }

    # --- compare months ---
    :if ($month != $lastMonth) do={
        :local monthDays 0;

        :if ($month > $lastMonth) do={
            :for i from=$lastMonth to=($month - 1) do={
                :set monthDays ($monthDays + ($daysInMonth->[:tostr $i]))
            }
        } else={
            :for i from=$month to=($lastMonth - 1) do={
                :set monthDays ($monthDays - ($daysInMonth->[:tostr $i]))
            }
        }
        :set diffDays ($diffDays + $monthDays);
    }

    # --- compare days ---
    :if ($day != $lastDay) do={
        :set diffDays ($diffDays + ($day - $lastDay));
    }

    # --- compare hours ---
    :if ($hour != $lastHour) do={
        :set diffHours ($diffHours + ($hour - $lastHour));
    }

    # --- compare minutes ---
    :if ($minute != $lastMinute) do={
        :set diffMinutes ($diffMinutes + ($minute - $lastMinute));
    }

    # --- normalize values (handle negatives) ---
    :if ($diffMinutes < 0) do={
        :set diffMinutes ($diffMinutes + 60);
        :set diffHours ($diffHours - 1);
    }
    :if ($diffHours < 0) do={
        :set diffHours ($diffHours + 24);
        :set diffDays ($diffDays - 1);
    }
    
    :if ($diffDays < 1) do={
        /log/info ("[POWER CHECK] - Time difference: ".$diffHours."Ð³, ".$diffMinutes."Ñ…Ð².");
        :return ($diffHours."Ð³, ".$diffMinutes."Ñ…Ð².");                 # Example: "3 Ð³, 15 Ñ…Ð²."
    } else={
        /log/info ("[POWER CHECK] - Time difference: ".$diffDays."Ð´, ".$diffHours."Ð³, ".$diffMinutes."Ñ…Ð².");
        :return ($diffDays."Ð´, ".$diffHours."Ð³, ".$diffMinutes."Ñ…Ð²."); # Example: "1Ð´, 3Ð³, 15Ñ…Ð²."
    }
}

:if ([/interface ethernet get $ifName running]) do={

    :if ($currentFlag ~ $powerWasOffMessage) do={
        /log error "[POWER CHECK] - POWER ON";

        :local lastTime [:pick $currentFlag ([:len $powerWasOffMessage] + 1) [:len $currentFlag]];
        :local currentTime [$getCurrentTime];
        :local timeDiff [$calculateDifference current=$currentTime last=$lastTime];

        /system scheduler set [find name=$scheduleName] comment=($powerWasOnMessage."_".$currentTime);

        :local urlGroup ("https://api.telegram.org/bot".$telegramBotTokenChannel."/sendMessage?chat_id=".$telegramChatIdChannel."&text=âš¡ Ð¡Ð²Ñ–Ñ‚Ð»Ð¾ Ñ” âš¡%0A%0AÐ’Ñ–Ð´ÐºÐ»ÑŽÑ‡Ð°Ð»Ð¸ Ð½Ð° ".$timeDiff." ðŸ‘Œ");
        /tool fetch url=$urlGroup

        :local urlPrivate ("https://api.telegram.org/bot".$telegramBotTokenPrivate."/sendMessage\?chat_id=".$telegramChatIdPrivate."&text=ðŸ‘%20Good%20ðŸ‘%0A%0APOWER%20ON");
        /tool fetch url=$urlPrivate
    }
    
} else={

    :if ($currentFlag ~ $powerWasOnMessage) do={
        /log error "[POWER CHECK] - POWER OFF";

        :local lastTime [:pick $currentFlag ([:len $powerWasOnMessage] + 1) [:len $currentFlag]];
        :local currentTime [$getCurrentTime];
        :local timeDiff [$calculateDifference current=$currentTime last=$lastTime];

        /system scheduler set [find name=$scheduleName] comment=($powerWasOffMessage."_".$currentTime);;

        :local urlGroup ("https://api.telegram.org/bot".$telegramBotTokenChannel."/sendMessage?chat_id=".$telegramChatIdChannel."&text=ðŸ˜¢ Ð¡Ð²Ñ–Ñ‚Ð»Ð° Ð½ÐµÐ¼Ð°Ñ” ðŸ˜¢%0A%0AÐ¥Ð¾Ñ‡Ð° Ð±ÑƒÐ»Ð¾ Ñ†Ñ–Ð»Ð¸Ñ… ".$timeDiff." ðŸ˜”");
        /tool fetch url=$urlGroup

        :local urlPrivate ("https://api.telegram.org/bot".$telegramBotTokenPrivate."/sendMessage\?chat_id=".$telegramChatIdPrivate."&text=âš ï¸%20Warning%20âš ï¸%0A%0APOWER%20OFF");
        /tool fetch url=$urlPrivate
    }
}