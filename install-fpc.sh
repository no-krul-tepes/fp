#!/bin/bash
commands='22'

RED='\033[1;91m'
CYAN='\033[1;96m'
PURPLE_LIGHT='\033[5;35m'
RESET='\033[0m'

# --- НАСТРОЙКИ ПРОКСИ ---
# Прокси для процесса установки и работы бота
PROXY_IP="23.229.83.176"
PROXY_PORT="9846"
PROXY_USER="ZbYQqr"
PROXY_PASS="M9Ndfk"
# Строка для конфигурации (формат curl/wget)
PROXY_STRING="socks5://${PROXY_USER}:${PROXY_PASS}@${PROXY_IP}:${PROXY_PORT}"
# Строка для systemd (формат ALL_PROXY)
SYSTEMD_PROXY="socks5://${PROXY_USER}:${PROXY_PASS}@${PROXY_IP}:${PROXY_PORT}"

# Включаем прокси для текущей сессии установки (для apt/wget/curl)
# Сначала обновим списки и поставим proxychains, чтобы wget/curl работали через socks5
sudo apt update
sudo apt install -y proxychains4

# Настроим proxychains4 (простейший конфиг)
sudo sed -i 's/^socks4.*/#&/' /etc/proxychains4.conf
echo "socks5 $PROXY_IP $PROXY_PORT $PROXY_USER $PROXY_PASS" | sudo tee -a /etc/proxychains4.conf

# Создаем алиасы для использования прокси в этом скрипте
shopt -s expand_aliases
alias wget='proxychains4 -q wget'
alias curl='proxychains4 -q curl'
alias apt='apt'

start_process_line="${PURPLE_LIGHT}################################################################################"
end_process_line="################################################################################${RESET}"

clear

echo -e "\n\n${RED} * GitHub ${CYAN}github.com/no-krul-tepes/fp${RESET}"
echo -e "${RED} * Используется модифицированный скрипт установки с поддержкой прокси ${RESET}"
echo -e "\n\n\n"

echo -ne "${CYAN}Введите имя пользователя, от имени которого будет запускаться бот (например, 'fpc' или 'cardinal'): ${RESET}"
while true; do
  read username

  if [[ "$username" =~ ^[a-zA-Z][a-zA-Z0-9_-]+$ ]]; then
    if id "$username" &>/dev/null; then
      echo -ne "\n${RED}Пользователь уже существует.${RESET} Использовать его? (y/n): "
      read use_existing

      if [[ "$use_existing" =~ ^[Yy]$ ]]; then
        echo -e "${CYAN}Будет использован существующий пользователь: $username${RESET}"
        break
      else
        echo -ne "${CYAN}Введите другое имя пользователя: ${RESET}"
      fi
    else
      break
    fi
  else
    echo -ne "\n${RED}Имя пользователя содержит недопустимые символы. ${CYAN}Имя должно начинаться с буквы и может включать только буквы, цифры, '_', или '-'. Пожалуйста, введите другое имя пользователя: ${RESET}"
  fi
done

distro_version=$(lsb_release -rs)

clear
echo -e "${start_process_line}\nДобавляю репозитории...\n${end_process_line}"

# 1
if ! sudo apt update ; then
  echo -e "${start_process_line}\nПроизошла ошибка при обновлении списка пакетов. (1/${commands})\n${end_process_line}"
  # Не выходим, так как proxychains может выдавать ошибку таймаута, но пакеты могут обновиться
fi

#2
if ! sudo apt install -y software-properties-common ; then
  echo -e "${start_process_line}\nПроизошла ошибка при установке software-properties-common. (2/${commands})\n${end_process_line}"
  exit 2
fi

#3
case $distro_version in
  "22.04" | "22.10" | "23.04" | "23.10" | "24.04" | "24.10")
    ;;
  "12")
    ;;
  "11")
    if ! sudo apt install -y gnupg ; then exit 2; fi
    if ! sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys BA6932366A755776 ; then exit 2; fi
    # Используем proxychains для добавления репозитория, если сеть закрыта
    if ! sudo proxychains4 -q add-apt-repository -s "deb https://ppa.launchpadcontent.net/deadsnakes/ppa/ubuntu focal main" ; then exit 2; fi
    sudo tee /etc/apt/preferences.d/10deadsnakes-ppa >/dev/null <<EOF
Package: *
Pin: release o=LP-PPA-deadsnakes
Pin-Priority: 100
EOF
    ;;
  *)
    if ! sudo proxychains4 -q add-apt-repository -y ppa:deadsnakes/ppa ; then exit 2; fi
    ;;
esac

#4
sudo apt update

clear
echo -e "$start_process_line\nУстанавливаю необходимые пакеты...\n$end_process_line"

#5
if ! sudo apt install -y curl ; then exit 2; fi
#6
if ! sudo apt install -y unzip ; then exit 2; fi

clear
echo -e "$start_process_line\nУстанавливаю Python...\n$end_process_line"

#7
case $distro_version in
  "24.04" | "24.10")
    if ! sudo apt install -y python3.12 python3.12-dev python3.12-gdbm python3.12-venv ; then exit 2; fi
    ;;
  *)
    if ! sudo apt install -y python3.11 python3.11-dev python3.11-gdbm python3.11-venv ; then exit 2; fi
    ;;
esac

clear
echo -e "$start_process_line\nСоздаю пользователя и устанавливаю/обновляю Pip...\n$end_process_line"

#8
if id "$username" &>/dev/null; then
    echo -e "${CYAN}Пользователь $username уже существует, пропускаем создание.${RESET}"
else
    if ! sudo useradd -m "$username"; then exit 2; fi
fi

#9
case $distro_version in
  "24.04" | "24.10")
    if ! sudo -u $username python3.12 -m venv /home/$username/pyvenv ; then exit 2; fi
    ;;
  *)
    if ! sudo -u $username python3.11 -m venv /home/$username/pyvenv ; then exit 2; fi
    ;;
esac

#10
if ! sudo /home/$username/pyvenv/bin/python -m ensurepip --upgrade ; then exit 2; fi

#11
if ! sudo -u $username /home/$username/pyvenv/bin/python -m pip install --upgrade pip ; then exit 2; fi

#12
if ! sudo chown -hR $username:$username /home/$username/pyvenv ; then exit 2; fi

clear
echo -e "$start_process_line\nУстанавливаю FunPayCardinal (Ваша версия)...\n$end_process_line}"

#13
if ! sudo mkdir -p "/home/$username/fpc-install"; then exit 2; fi

# --- ИЗМЕНЕННЫЙ РЕПОЗИТОРИЙ ---
gh_repo="no-krul-tepes/fp"
LOCATION=$(curl -sS https://api.github.com/repos/$gh_repo/releases/latest | grep "zipball_url" | awk '{ print $2 }' | sed 's/,$//' | sed 's/"//g' )

# Если релизов нет, берем основной архив (на случай, если это форк без релизов)
if [ -z "$LOCATION" ]; then
    LOCATION="https://github.com/$gh_repo/archive/refs/heads/main.zip"
fi

#14
if ! sudo curl -L $LOCATION -o /home/$username/fpc-install/fpc.zip ; then
  echo "Ошибка скачивания. Пытаюсь через git clone..."
  sudo apt install -y git
  sudo proxychains4 -q git clone https://github.com/$gh_repo.git /home/$username/fpc-install/repo
  if [ -d "/home/$username/fpc-install/repo" ]; then
     # Если качали гитом, структура папок другая
     sudo mkdir -p "/home/$username/FunPayCardinal"
     sudo cp -r /home/$username/fpc-install/repo/* /home/$username/FunPayCardinal/
     # Перепрыгиваем на этап настройки прав (пропускаем распаковку zip)
     skip_unzip=true
  else
    exit 2
  fi
fi

if [ "$skip_unzip" != true ]; then
    #15
    if ! sudo unzip -o -q "/home/$username/fpc-install/fpc.zip" -d "/home/$username/fpc-install"; then exit 2; fi
    #16
    if ! sudo mkdir -p "/home/$username/FunPayCardinal"; then exit 2; fi
    #17
    if ! sudo cp -r /home/$username/fpc-install/*/* /home/$username/FunPayCardinal/; then exit 2; fi
    #18
    sudo rm -rf /home/$username/fpc-install
fi

#19
if ! sudo chown -hR $username:$username /home/$username/FunPayCardinal ; then exit 2; fi

#20
# Добавляем PySocks для работы Python с прокси
sudo -u $username /home/$username/pyvenv/bin/pip install pysocks

if ! sudo -u $username /home/$username/pyvenv/bin/pip install -U -r /home/$username/FunPayCardinal/requirements.txt ; then exit 2; fi

clear
echo -e "$start_process_line\nСоздаю ссылку на файл фонового процесса...\n${end_process_line}"

#21
if ! sudo ln -sf /home/$username/FunPayCardinal/FunPayCardinal@.service /etc/systemd/system/FunPayCardinal@.service ; then exit 2; fi

# --- НАСТРОЙКА ПРОКСИ В SYSTEMD ---
# Создаем drop-in файл для переопределения переменных окружения
sudo mkdir -p /etc/systemd/system/FunPayCardinal@$username.service.d
sudo tee /etc/systemd/system/FunPayCardinal@$username.service.d/proxy.conf > /dev/null <<EOL
[Service]
Environment="ALL_PROXY=$SYSTEMD_PROXY"
Environment="http_proxy=$SYSTEMD_PROXY"
Environment="https_proxy=$SYSTEMD_PROXY"
EOL

sudo systemctl daemon-reload

clear
echo -e "$start_process_line\nНастраиваю кодировку сервера...\n${end_process_line}"

#22
case $distro_version in
  "11" | "12")
    if ! sudo apt install -y locales locales-all ; then exit 2; fi
    ;;
  *)
    if ! sudo apt install -y language-pack-en ; then exit 2; fi
    ;;
esac

clear

echo -e "\n\n\e[1;92m################################################################################"
echo -e "Установка завершена."
echo -e "Запускаю первичную настройку..."
echo -e "################################################################################\e[0m"
sleep 3
clear

CONFIG_FILE="/home/$username/FunPayCardinal/configs/_main.cfg"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "Файл конфигурации не найден. Запускаем первичную настройку..."
    # Запуск с прокси
    sudo -u $username ALL_PROXY="$SYSTEMD_PROXY" http_proxy="$SYSTEMD_PROXY" https_proxy="$SYSTEMD_PROXY" LANG=en_US.utf8 /home/$username/pyvenv/bin/python /home/$username/FunPayCardinal/main.py <&1
else
    echo -ne "\n${RED}Файл конфигурации найден.${RESET} Хотите добавить Telegram прокси? [y/n]:  "
    read edit_config
    case "$edit_config" in
        [yY]|[yY][eE][sS])
            echo -ne "${CYAN}Запускаем редактирование Telegram прокси...${RESET}\n\n"
            sudo -u $username LANG=en_US.utf8 /home/$username/pyvenv/bin/python -W ignore::SyntaxWarning /home/$username/FunPayCardinal/setup_telegram_proxy.py <&1
            ;;
        *)
            echo -ne "${CYAN}Редактирование пропущено.${RESET}"
            ;;
    esac

fi

sudo systemctl restart "FunPayCardinal@$username.service"

clear

echo -e "\n\n\e[1;92m################################################################################"
echo -e "${RED}!СДЕЛАЙ СКРИНШОТ!${CYAN}!СДЕЛАЙ СКРИНШОТ!${RED}!СДЕЛАЙ СКРИНШОТ!${CYAN}!СДЕЛАЙ СКРИНШОТ!"
echo -e "\nГотово!"
echo -e "FPC запущен как фоновый процесс через прокси $PROXY_IP:$PROXY_PORT"
echo -e "Теперь напиши своему Telegram-боту."
echo -e "\n\e[1;92mДля остановки FPC используй команду \e[93msudo systemctl stop FunPayCardinal@${username}\e[1;92m"
echo -e "Для запуска FPC используй команду \e[93msudo systemctl start FunPayCardinal@${username}\e[1;92m"
echo -e "Для просмотра логов используй команду \e[93msudo systemctl status FunPayCardinal@${username} -n100\e[1;92m"
echo -e "################################################################################\e[0m"

echo -ne "\n\n${CYAN}Сделал скриншот? ${PURPLE_LIGHT}Тогда нажми Enter, чтобы продолжить.${RESET}"
read
clear