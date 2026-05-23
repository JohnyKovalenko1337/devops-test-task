# Harbor OCI + k3d + Argo CD deployment

В цьому репозиторії я зробив локальний GitOps-пайплайн, максимально схожий на реальний production flow. Harbor використовується як приватний OCI registry для Docker image і Helm chart. k3d дає легкий k3s-кластер без зайвого навантаження на ресурси.

Argo CD відповідає за декларативний деплой у два середовища. Helm chart містить базові production-практики: probes, resource requests/limits, service, ingress і окремі values для `dev` та `prod`.

TLS реалізований через self-signed certificates, бо це локальне тестове завдання без реального домену.

## Архітектура

```text
Docker host
├── Harbor v2.12+ on https://harbor.local:8443
│   └── project: library
│       ├── docker image: library/solar-system:v9
│       └── OCI Helm chart: library/solar-system:0.1.1
└── k3d cluster: solar-system
    ├── Traefik ingress on localhost:80
    ├── Argo CD in namespace argocd
    ├── dev namespace
    │   └── solar-system-dev from Harbor Helm OCI
    └── prod namespace
        └── solar-system-prod from Harbor Helm OCI
```

Основна перевірка додатку:

```bash
curl -I http://localhost/
```

Перевірка `dev` середовища:

```bash
curl -I -H 'Host: dev.solar.local' http://localhost/
```

## Структура репозиторію

```text
.
├── argocd/
│   ├── application-dev.yaml
│   ├── application-prod.yaml
│   ├── harbor-repository-secret.example.yaml
│   ├── namespace.yaml
│   └── projects.yaml
├── charts/
│   └── solar-system/
│       ├── Chart.yaml
│       ├── values.yaml
│       ├── values-dev.yaml
│       ├── values-prod.yaml
│       └── templates/
├── docs/
│   └── evidence/
├── harbor/
│   └── certs/
└── scripts/
```

## Requirements

Потрібні інструменти:

- Docker
- Helm 3.8+
- kubectl
- k3d
- curl
- openssl

Поточне локальне середовище можна перевірити так:

```bash
docker --version
helm version --short
kubectl version --client
```

Якщо `k3d` не встановлений на macOS:

```bash
brew install k3d
```

Запуск перевірки prerequisites для репозиторію:

```bash
./scripts/00-prereq-check.sh
```

## Налаштування Harbor

Harbor спеціально винесений на порт `8443`, а не `443`, щоб Kubernetes ingress міг використовувати `localhost:80` і, за потреби, `localhost:443`.

Додати локальні hostnames:

```bash
sudo sh -c 'grep -q "harbor.local" /etc/hosts || echo "127.0.0.1 harbor.local dev.solar.local" >> /etc/hosts'
```

Згенерувати локальні self-signed certificates:

```bash
./scripts/01-generate-harbor-certs.sh
```

Згенерувати конфігурацію Harbor:

```bash
./scripts/02-render-harbor-config.sh
```

Завантажити Docker installer для Harbor v2.12+ з офіційної сторінки releases, розпакувати його в `harbor/`, скопіювати `harbor/harbor.yml` у розпаковану директорію installer і запустити:

```bash
cd harbor/harbor
sudo ./install.sh
```

Створити Harbor project:

```bash
./scripts/03-create-harbor-project.sh
```

Локальні credentials, які використовують скрипти за замовчуванням:

```text
url:      https://harbor.local:8443
user:     admin
password: Harbor12345
project:  library
```

Для реального середовища пароль потрібно змінити, а secrets не можна комітити в репозиторій.

## k3d cluster

Створити локальний k3s-compatible cluster:

```bash
./scripts/04-create-k3d-cluster.sh
```

Додати довіру до Harbor CA і прописати `harbor.local` всередині k3d nodes:

```bash
./scripts/05-trust-harbor-in-k3d.sh
```

Створити image pull secrets у двох цільових namespaces:

```bash
./scripts/06-create-harbor-pull-secret.sh
```

## Завантаження image і Helm chart в Harbor

Скопіювати потрібний Docker image у Harbor:

```bash
./scripts/07-mirror-image-to-harbor.sh
```

Очікуваний image у Harbor:

```text
harbor.local:8443/library/solar-system:v9
```

Перевірити, запакувати і запушити Helm chart як OCI artifact:

```bash
./scripts/08-package-and-push-chart.sh
```

Очікуваний Helm chart у Harbor:

```text
oci://harbor.local:8443/library/solar-system:0.1.1
```

## Налаштування Argo CD

Встановити Argo CD:

```bash
./scripts/09-install-argocd.sh
```

Налаштувати Harbor як private OCI Helm repository і застосувати два Argo CD Applications:

```bash
./scripts/10-configure-argocd.sh
```

Argo CD repository secret використовує стандартний OCI Helm pattern:

```yaml
type: helm
enableOCI: "true"
url: host.k3d.internal:8443/library
```

`host.k3d.internal` використовується саме для Argo CD, бо repo-server працює всередині k3d/Docker мережі. Для браузера, Docker/Helm CLI і Kubernetes image pull використовується `harbor.local:8443`.

## Перевірка

Запустити повну перевірку:

```bash
./scripts/11-verify.sh
```

Ручні перевірки:

```bash
kubectl get nodes
kubectl -n argocd get pods
kubectl -n dev get deploy,svc,ingress,pods
kubectl -n prod get deploy,svc,ingress,pods
curl -I http://localhost/
curl -I -H 'Host: dev.solar.local' http://localhost/
```

В Argo CD обидва Applications мають бути в стані `Synced` і `Healthy`.

## Evidence

Скріншоти зібрані в [docs/evidence](docs/evidence/).

Harbor project `library`, який використовується як приватний registry project.

![Harbor library project](docs/evidence/02-harbor-lib-project.png)

Docker image `library/solar-system:v9` завантажений у Harbor.

![Harbor Docker image](docs/evidence/03-harbor-docker-image.png)

Helm chart `library/solar-system:0.1.1` опублікований у Harbor як OCI artifact.

![Harbor Helm chart](docs/evidence/04-harbor-helm-chart.png)

k3d nodes готові, Argo CD pods працюють, Argo CD applications `Synced` і `Healthy`.

![k3d and Argo CD status](docs/evidence/5-6-7-argo-kube-image.png)

`dev` namespace містить deployment, service, ingress і pod для `solar-system-dev`.

![Dev environment](docs/evidence/08-dev-env.png)

`prod` namespace містить deployment, service, ingress і два pod для `solar-system-prod`.

![Prod environment](docs/evidence/09-prod-env.png)

Додаток відкривається через `dev.solar.local`.

![Dev application](docs/evidence/10-dev-app.png)

Production ingress відкриває додаток через `localhost:80/`.

![Prod application](docs/evidence/11-prod-app.png)
