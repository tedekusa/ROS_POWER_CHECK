:local ifName "ifName";  # e.g "ether2"
:local scheduleName "YOUR_SCHEDULE_NAME_HERE";

:local telegramBotTokenChannel "BOT_TOKEN_ONE";
:local telegramChatIdChannel "CHAT_ID_ONE";

:local telegramBotTokenPrivate "BOT_TOKEN_TWO";
:local telegramChatIdPrivate "CHAT_ID_TWO";

:local powerWasOnMessage "POWER_ON";
:local powerWasOffMessage "POWER_OFF";

:local currentFlag [/system scheduler get [find name=$scheduleName] comment];

:if ([/interface ethernet get $ifName running]) do={

    :if ($currentFlag = $powerWasOffMessage) do={
        /log error "POWER ON"
        /system scheduler set [find name=$scheduleName] comment=$powerWasOnMessage;

        :local urlGroup ("https://api.telegram.org/bot".$telegramBotTokenChannel."/sendMessage?chat_id=".$telegramChatIdChannel."&text=%E2%9A%A1%20%D0%A1%D0%B2%D1%96%D1%82%D0%BB%D0%BE%20%D1%94%20%E2%9A%A1");
        /tool fetch url=$urlGroup

        :local urlPrivate ("https://api.telegram.org/bot".$telegramBotTokenPrivate."/sendMessage\?chat_id=".$telegramChatIdPrivate."&text=👍%20Good%20👍%0A%0APOWER%20ON");
        /tool fetch url=$urlPrivate
    }
    
} else={

    :if ($currentFlag = $powerWasOnMessage) do={
        /log error "POWER OFF"
        /system scheduler set [find name=$scheduleName] comment=$powerWasOffMessage;

        :local urlGroup ("https://api.telegram.org/bot".$telegramBotTokenChannel."/sendMessage?chat_id=".$telegramChatIdChannel."&text=%F0%9F%98%A2%20%D0%A1%D0%B2%D1%96%D1%82%D0%BB%D0%B0%20%D0%BD%D0%B5%D0%BC%D0%B0%D1%94%20%F0%9F%98%A2");
        /tool fetch url=$urlGroup

        :local urlPrivate ("https://api.telegram.org/bot".$telegramBotTokenPrivate."/sendMessage\?chat_id=".$telegramChatIdPrivate."&text=⚠️%20Warning%20⚠️%0A%0APOWER%20OFF");
        /tool fetch url=$urlPrivate
    }
}