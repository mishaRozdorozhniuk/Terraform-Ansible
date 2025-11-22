# Terraform + Ansible: Розгортання Nginx на EC2

## Опис проєкту

Цей репозиторій демонструє повний цикл розгортання простої веб-інфраструктури в AWS за допомогою Terraform та Ansible.

- **Terraform** створює 2 EC2 інстанси та security group з необхідними правилами.
- **Ansible** підключається до створених інстансів, встановлює Docker та Docker Compose і піднімає контейнер Nginx через `docker-compose.yml`.
- У результаті у браузері за публічними IP EC2 відкривається сторінка Nginx.

Репозиторій підходить як демонстрація для ДЗ/лабораторної роботи по темі _"Terraform + Ansible"_.

---

## Інфраструктура Terraform

Основні файли:

- **`terraform.tf`** – ініціалізація провайдера AWS і базова конфігурація.
- **`variables.tf`** – змінні для реґіону, типу інстанса, AMI, key pair та дозволених IP.
- **`ec2.tf`** – опис EC2 інстансів та security group.

### Змінні (`variables.tf`)

- **`aws_region`** – реґіон AWS (за замовчуванням `eu-central-1`).
- **`vpc_cidr`, `vpc_pub_cidr`** – CIDR для VPC та публічної підмережі (у поточному варіанті можуть бути підготовлені до використання).
- **`ami`** – ID AMI (Ubuntu), який використовується для EC2.
- **`instance_type`** – тип EC2 інстансів (за замовчуванням `t3.micro`).
- **`list_of_open_ports`** – список портів, які можуть бути відкриті зовні.
- **`my_public_ip`** – публічний IP / CIDR, з якого дозволено SSH (порт 22).
- **`key_name`** – назва AWS key pair, який використовується для доступу по SSH (за замовчуванням `ssh`).

### EC2 та Security Group (`ec2.tf`)

Створюються:

- **2 EC2 інстанси**: `aws_instance.my-ec2-1` і `aws_instance.my-ec2-2`.

  - Використовують змінні `ami`, `instance_type`, `key_name`.
  - Повʼязані з security group `aws_security_group.my_sg`.
  - Мають lifecycle `create_before_destroy = true` для бездаунтаймового оновлення.

- **Security Group `aws_security_group.my_sg`** з правилами:
  - **ingress 22/tcp** – SSH лише з `var.my_public_ip`.
  - **ingress 80/tcp** – HTTP для всіх (`0.0.0.0/0`).
  - **egress any** – дозволено увесь вихідний трафік.

### Приклад життєвого циклу key pair

На одному зі скрінів показано:

![Key pair lifecycle](img/add-key-pair-and-recreate-it-with-zerodown-using-terrrafrom-lifycycle.png)

Це ілюструє використання Terraform lifecycle та оновлення ключів без простою інфраструктури.

---

## Ansible

Ansible використовується для конфігурації вже створених EC2 інстансів як вебсерверів.

Основні файли:

- **`ansible/inventory.ini`** – список хостів і SSH-параметри.
- **`ansible/ansible.cfg`** – базова конфігурація Ansible.
- **`ansible/playbook.yaml`** – плейбук для встановлення Docker/Docker Compose і запуску Nginx.

### Inventory (`ansible/inventory.ini`)

```ini
[webservers]
3.66.224.2
3.75.218.2

[all:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/ssh.pem
```

- Група **`webservers`** містить IP обох EC2 інстансів.
- Для всіх хостів налаштовано користувача `ubuntu` і шлях до приватного ключа `~/.ssh/ssh.pem`.

### Конфігурація Ansible (`ansible/ansible.cfg`)

```ini
[defaults]
host_key_checking = False
interpreter_python = auto_silent
```

- Вимкнута перевірка ключа хоста SSH (`host_key_checking = False`).
- Ansible автоматично підбирає інтерпретатор Python.

### Playbook (`ansible/playbook.yaml`)

Основні кроки плейбуку:

1. **Оновлення кешу пакетів APT**.
2. **Встановлення Docker (`docker.io`)**.
3. **Встановлення Docker Compose (`docker-compose`)**.
4. **Копіювання `docker-compose.yml`** з локальної машини на віддалені EC2 у `/home/ubuntu/docker-compose.yml`.
5. **Запуск Nginx** через `docker-compose up -d` у каталозі `/home/ubuntu/`.

---

## Docker Compose

Файл **`docker-compose.yml`** описує сервіс Nginx:

```yaml
version: '3.8'
services:
  nginx:
    image: nginx:latest
    ports:
      - '80:80'
    restart: always
```

- Піднімається контейнер `nginx:latest`.
- Порт **80** контейнера проброшено на порт **80** хоста.
- Контейнер автоматично перезапускається при падінні.

---

## Формат здачі ДЗ

Нижче – пояснення щодо кожного пункту формату здачі.

### 1. Код з створенням всього по завданню

У цьому репозиторії вже є всі необхідні Terraform-файли для розгортання інфраструктури:

- `terraform.tf`
- `variables.tf`
- `ec2.tf`

### 2. Код Ansible inventory, який створиться

Приклад `inventory.ini` для Ansible (заповнений IP створених інстансів):

```ini
[webservers]
3.66.224.2
3.75.218.2

[all:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/ssh.pem
```

Цей файл використовується для підключення Ansible до EC2.

### 3. Код Ansible playbook YAML file

Плейбук знаходиться у `ansible/playbook.yaml` та відповідає вимогам завдання:

- Встановлює Docker та Docker Compose.
- Копіює `docker-compose.yml`.
- Піднімає Nginx контейнер на кожному хості з групи `webservers`.

### 4. Скріни розгортання інфраструктури, роботи Ansible, результат підняття

Усі необхідні скріни розміщені в каталозі `img/` і продубльовані нижче.

#### 4.1. Розгортання інфраструктури Terraform

- **Створення key pair та оновлення без даунтайму**:

  ![Key pair lifecycle](img/add-key-pair-and-recreate-it-with-zerodown-using-terrrafrom-lifycycle.png)

- **Успішне створення 2 EC2 інстансів**:

  ![2 EC2 instances created](img/success-created-2-ec2-instances.png)

#### 4.2. Робота Ansible

- **Ping усіх хостів inventory (`ansible -i inventory.ini all -m ping`)**:

  ![Ansible ping all](img/sucess-ansible-i-inventory-ini-all-ping-pong.png)

- **Успішне встановлення необхідних пакетів Ansible на хости**:

  ![Ansible install to host](img/success-ansible-install-to-host.png)

- **Успішний запуск плейбуку**:

  ![Ansible run playbook](img/success-ansible-run-playbook.png)

#### 4.3. Результат підняття (перевірка в браузері)

- **Перевірка роботи Nginx по HTTP на першому IP**:

  ![Nginx works 1](img/success-show-nginx-work-by-http:ip.png)

- **Перевірка роботи Nginx по HTTP на другому IP**:

  ![Nginx works 2](img/success-show-nginx-work-by-http:ip-2.png)

### 5. Скріни видалення всього створеного

Для повноти ДЗ потрібно показати видалення всієї інфраструктури командою на кшталт:

```bash
terraform destroy
```

Скрін(и) з виконанням `terraform destroy` слід додати до каталогу `img/` (наприклад `img/terraform-destroy.png`) і, за потреби, доповнити цей README окремим підрозділом.

---

## Приклад послідовності дій

### Крок 1: Розгортання інфраструктури Terraform

```bash
terraform init
terraform plan
terraform apply
```

Після `terraform apply` будуть створені 2 EC2 інстанси та security group. Їхні IP можна використати для заповнення `ansible/inventory.ini`.

### Крок 2: Налаштування Ansible

1. Переконайся, що `ansible/inventory.ini` містить актуальні публічні IP.
2. Перевір підключення:

   ```bash
   ansible -i ansible/inventory.ini all -m ping
   ```

3. Запусти плейбук:

   ```bash
   ansible-playbook -i ansible/inventory.ini ansible/playbook.yaml
   ```

### Крок 3: Перевірка в браузері

Відкрий у браузері `http://<public_ip>` для кожного інстанса й переконайся, що відображається сторінка Nginx.

### Крок 4: Видалення інфраструктури

Після перевірки роботи:

```bash
terraform destroy
```

Це видалить EC2 інстанси та всі створені Terraform ресурси.

---

## Висновок

Цей проєкт показує, як обʼєднати Terraform (створення інфраструктури) та Ansible (конфігурація серверів) для автоматизованого розгортання контейнеризованого вебдодатку (Nginx) на EC2. README містить опис коду, формат здачі ДЗ та всі необхідні скріншоти для демонстрації виконаної роботи.
