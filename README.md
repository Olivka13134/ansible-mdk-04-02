# Практические работы по Ansible

МДК.04.02 «Обеспечение качества функционирования компьютерных систем». Учебный стенд содержит один управляющий узел и два изолированных контейнера Ubuntu 24.04, доступных по SSH. Стенд не публикует порты узлов наружу.

## Файлы

| Файл | Назначение |
| --- | --- |
| `inventory.ini` | `web1` в `staging`, `web2` в `production`, обе группы в `webservers`. Локальный хост задан явно. |
| `playbook.yml` | Установка Nginx через APT, запуск службы и включение автозапуска. |
| `install-git.yml`, `remove-git.yml` | Установка и удаление Git отдельными сценариями. |
| `site.yml`, `templates/` | Настраиваемый сайт с шаблоном HTML и полным конфигом Nginx. Перед заменой конфига выполняется `nginx -t`. |
| `site-improved.yml` | Тема 10. Условия, цикл, словарь параметров и обработчик Nginx. |

## Запуск на Docker

Из корня репозитория запустите в Linux:

```sh
docker build -t ansible2047-node -f lab/Node.Dockerfile lab
docker build -t ansible2047-control -f lab/Control.Dockerfile lab
sh lab/setup.sh
docker exec ansible2047-control sh lab/verify.sh
```

Команда подготовки рассчитана на новый стенд. Она создаёт отдельную сеть и временные ключи внутри контейнеров. Адреса и SSH-пользователь определены в инвентаризации, а плейбуки обращаются к группе `webservers`.

## Проверки

- `ansible-inventory -i inventory.ini --graph` показывает состав групп. `ansible.builtin.ping` отдельно проверяет обе машины, группу staging, ограничение до web2 и локальное подключение.
- При повторном запуске основного плейбука проверяется счётчик `changed`. Версия Git проверяется после установки, отсутствие команды — после удаления.
- Плейбук сайта проверяется через `--syntax-check`, `--check --diff` и применением. После смены названия и порта выполняется запрос через SSH-туннель, затем повторяется тот же запуск. Задачи с каталогом и шаблонами возвращают `ok`, перечитывание службы даёт `changed`.
- В контейнерах без systemd состояние Nginx проверяет `service nginx status`. На сервере Ubuntu с systemd для этой проверки используйте `systemctl is-active nginx`. Для сервера с парольным sudo добавьте к запуску плейбука аргумент `-K`.

## Практическая работа «Переменные и шаблоны»

Внутри контейнера `ansible2047-control` выполните команды ниже. Плейбук `site.yml` рассчитан на Ubuntu с установленным и запущенным Nginx. На свежем стенде это делает `playbook.yml`.

```sh
ansible-playbook -i inventory.ini playbook.yml
ansible-playbook -i inventory.ini site.yml --syntax-check
ansible-playbook -i inventory.ini site.yml --check --diff --tags site_directories
ansible-playbook -i inventory.ini site.yml --tags site_directories
ansible-playbook -i inventory.ini site.yml --check --diff
ansible-playbook -i inventory.ini site.yml
ssh -fNT -o ExitOnForwardFailure=yes -L 127.0.0.1:18080:127.0.0.1:8080 student@ansible-lab-web1
curl -fsS http://127.0.0.1:18080/

params='{"app_name":"Ansible Lab v2","nginx_port":8081}'
ansible-playbook -i inventory.ini site.yml --check --diff -e "$params"
ansible-playbook -i inventory.ini site.yml -e "$params"
ssh -fNT -o ExitOnForwardFailure=yes -L 127.0.0.1:18081:127.0.0.1:8081 student@ansible-lab-web1
curl -fsS http://127.0.0.1:18081/
ansible-playbook -i inventory.ini site.yml -e "$params"
```

На первом полном предварительном прогоне каталог готовится отдельно. Режим `--check` показывает его создание, а шаблону при проверке нужен существующий каталог. После смены параметров версия `Ansible Lab v2` открывается через локальный порт 18081. Повторный запуск оставляет каталог и шаблоны в состоянии `ok`; явная перезагрузка конфигурации отвечает `changed`.

## Улучшение playbook

`site-improved.yml` использует те же шаблоны, что и `site.yml`. Список каталогов обрабатывается через `loop`. Настройки шаблона Nginx собраны в словаре. Задачи для Debian и Ubuntu объединены в `block` с общим условием. Изменение проверенного конфига отправляет `notify`; обработчик с `listen` перечитывает конфигурацию Nginx. Изменение одного HTML перечитывания не требует.

```sh
ansible-playbook -i inventory.ini playbook.yml
ansible-playbook -i inventory.ini site-improved.yml --syntax-check
ansible-playbook -i inventory.ini site-improved.yml
ansible-playbook -i inventory.ini site-improved.yml
```

На тестовом узле Debian 12 первый запуск дал `changed=4 failed=0`, вызвал обработчик, а страница открылась на порту 8081. Повторный запуск с теми же параметрами дал `changed=0 failed=0`; обработчик не запускался.

## Результаты прогона

Проверка SSH вернула `pong` от обоих узлов. На них запустился Nginx 1.24.0, повторный запуск основного плейбука показал `ok=3 changed=0 failed=0` на каждом узле. Git 2.43.0 появился после установки и перестал находиться после удаления. Повторное удаление показало `changed=0`; Nginx продолжил работу.

Через SSH-туннель проверена исходная страница на порту 8080 и обновлённая страница «Ansible Lab v2» на порту 8081. Повторный запуск с теми же параметрами сайта показал `ok=5 changed=1 failed=0` на каждом узле. Единственное изменение — перечитывание службы.
