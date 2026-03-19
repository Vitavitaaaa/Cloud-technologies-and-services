#!/bin/bash
# Детальне логування
exec > >(tee -a /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
echo "[INFO] Початок виконання user_data скрипта - $(date)"

# 1. Встановлення Apache2
if ! command -v apache2 &> /dev/null; then
  echo "[INFO] Встановлення Apache2..."
  apt-get update -y
  apt-get install -y apache2
else
  echo "[INFO] Apache2 вже встановлений."
fi

# 2. Налаштування кастомного TCP порту
echo "[INFO] Зміна порту прослуховування на ${WEB_PORT}..."
# Якщо ports.conf існує, міняємо Listen 80, інакше додаємо новий рядок
if [ -f /etc/apache2/ports.conf ]; then
  sed -i "s/Listen 80/Listen ${WEB_PORT}/" /etc/apache2/ports.conf
else
  echo "Listen ${WEB_PORT}" >> /etc/apache2/ports.conf
fi

# 3. Створення DocumentRoot
echo "[INFO] Створення директорії ${DOC_ROOT}..."
mkdir -p ${DOC_ROOT}

# 4. Індексна сторінка
cat <<EOF > ${DOC_ROOT}/index.html
<!DOCTYPE html>
<html>
<head>
 <meta charset="UTF-8">
 <title>Лабораторна робота №3 - IaC Terraform</title>
 <style>
 body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #e9ecef; color: #495057; text-align: center; padding-top: 10vh; }
 .container { background: white; padding: 40px; border-radius: 12px; box-shadow: 0 10px 20px rgba(0,0,0,0.1); display: inline-block; max-width: 600px; width: 100%; }
 h1 { color: #5c6bc0; font-size: 24px; margin-bottom: 20px; }
 p { font-size: 16px; margin: 10px 0; text-align: left; border-bottom: 1px solid #f1f3f5; padding-bottom: 5px; }
 .footer { margin-top: 30px; font-size: 12px; color: #adb5bd; }
 </style>
</head>
<body>
 <div class="container">
 <h1>AWS Інфраструктура успішно розгорнута (Terraform)</h1>
 <p><strong>Студент/Префікс:</strong> ${STUDENT}</p>
 <p><strong>Віртуальний хост (Server Name):</strong> ${SERVER_NAME}</p>
 <p><strong>Шлях до Document Root:</strong> ${DOC_ROOT}</p>
 <p><strong>Активний порт:</strong> ${WEB_PORT}</p>
 <div class="footer">Час генерації сторінки: $(date)</div>
 </div>
</body>
</html>
EOF

# 5. Права доступу
chown -R www-data:www-data ${DOC_ROOT}
chmod -R 755 ${DOC_ROOT}

# 6. VirtualHost
VHOST_CONF="/etc/apache2/sites-available/custom-site.conf"
cat <<EOF > $VHOST_CONF
<VirtualHost *:${WEB_PORT}>
 ServerName ${SERVER_NAME}
 DocumentRoot ${DOC_ROOT}

 AddDefaultCharset UTF-8

 ErrorLog /var/log/apache2/custom_error.log
 CustomLog /var/log/apache2/custom_access.log combined

 <Directory ${DOC_ROOT}>
     Options Indexes FollowSymLinks
     AllowOverride None
     Require all granted
 </Directory>
</VirtualHost>
EOF

# 7. Вмикаємо сайт
a2dissite 000-default.conf
a2ensite custom-site.conf

# 8. Перезапуск Apache
systemctl restart apache2
systemctl enable apache2

echo "[INFO] Ініціалізацію успішно завершено - $(date)"