# 🛒 Aimeos Shop — Cloud Full-Stack Deployment on AWS

> E-commerce full-stack (Laravel + Aimeos) yang di-deploy ke AWS EC2 + RDS MySQL
> dengan pipeline CI/CD otomatis, monitoring Prometheus/Grafana, dan scaling horizontal.

| | |
|---|---|
| 🌍 Aplikasi | http://ISI_IP_ATAU_DOMAIN |
| 🔁 Pipeline | https://github.com/USERNAME/REPO/actions |
| 📦 Container image | ghcr.io/USERNAME/REPO |

## 📸 Preview
| Storefront | Admin Aimeos | Dashboard Grafana |
|---|---|---|
| ![shop](docs/shop.png) | ![admin](docs/admin.png) | ![grafana](docs/grafana.png) |

## 🧰 Tech Stack
| Layer | Teknologi |
|---|---|
| Aplikasi | Laravel 12, Aimeos (e-commerce), Breeze (auth) |
| Web / Runtime | PHP 8.3 + Apache (container), Nginx (reverse proxy & load balancer) |
| Database | Amazon RDS MySQL (private, tanpa public access) |
| Container | Docker, Docker Compose |
| CI/CD | GitHub Actions + GitHub Container Registry |
| Cloud | AWS EC2 (Ubuntu) |
| Monitoring | Prometheus, Grafana, node-exporter, cAdvisor |

## 🏗️ Arsitektur
```
Developer ─push─▶ GitHub ─▶ Actions (test → build image → deploy via SSH)
                                      │
                         GHCR (image) ▼
Internet ─▶ Nginx :80 ─▶ app (Apache+PHP) × N ─▶ RDS MySQL (private subnet/SG)
                         │
   Prometheus ◀─ node-exporter, cAdvisor        Grafana (SSH tunnel only)
```

## ⚙️ CI/CD Pipeline (`.github/workflows/deploy.yml`)
1. **Test** — install dependency, lint PHP, jalankan unit test
2. **Build** — build image multi-stage (composer → vite → php-apache), push ke GHCR dengan tag commit SHA
3. **Deploy** — salin config ke EC2, `docker compose pull`, migrasi DB (`aimeos:setup`), `up -d`
4. **Smoke test** — cek endpoint `/up` setelah deploy

## 🔐 Keamanan
- Tidak ada secret di repository: kredensial disimpan di **GitHub Secrets** dan file `.env` di server
- RDS **tidak public**; Security Group hanya mengizinkan port 3306 dari SG milik EC2
- Login SSH memakai **key pair**, firewall UFW (22/80/443)
- Grafana hanya listen di `127.0.0.1` (akses lewat SSH tunnel), Prometheus tidak dipublish
- Security header Apache, `APP_DEBUG=false`, versi server disembunyikan

## 📈 Monitoring & Logging
- **Log**: aplikasi & nginx ke stdout → `docker compose logs -f app nginx`
- **Metrik**: CPU/RAM/disk host (node-exporter), metrik per container (cAdvisor)
- **Dashboard**: Grafana → import ID `1860` (Node Exporter Full) dan `14282` (cAdvisor)
- Akses: `ssh -L 3000:localhost:3000 user@IP` lalu buka http://localhost:3000

## 📊 Scaling
Manual scaling horizontal; Nginx membagi trafik ke semua replika `app`:
```bash
docker compose up -d --scale app=3
```
Atau lewat pipeline: set GitHub Variable `APP_REPLICAS` (mis. `3`). Session & cache disimpan
di database sehingga aman untuk banyak replika.
(Catatan: upload file masih di volume lokal; untuk multi-server gunakan S3.)

## 🚀 Cara Setup dari Nol
1. `./bootstrap.sh` → membuat Laravel + Aimeos di repo ini, lalu commit & push
2. EC2: `bash scripts/server-setup.sh`
3. Di server, buat `/opt/aimeos/.env` dari `.env.production.example`
4. Tambah GitHub Secrets: `SSH_HOST`, `SSH_USER`, `SSH_KEY`
5. Push ke `main` → pipeline berjalan otomatis
6. Buat admin: `docker compose run --rm -it setup php artisan aimeos:account --super email@kamu.com`

## 📝 Yang Saya Pelajari
- (isi: kendala yang kamu hadapi dan cara menyelesaikannya)
- (isi: apa yang akan ditingkatkan, mis. HTTPS, S3, autoscaling group)

## 👤 Author
Nama Kamu · [LinkedIn](#) · [GitHub](#)
