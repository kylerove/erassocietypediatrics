# Production Hosting, Deployment & Operations Runbook

Target domain: `https://erassocietypeds.org` · Public email: `admin@erassocietypeds.org`

## 1. DigitalOcean VM Provisioning & Hardening
1. Provision an Ubuntu 24.04 LTS droplet and set timezone:
   ```bash
   sudo timedatectl set-timezone America/Los_Angeles
   ```
2. Create a non-root `deploy` user with SSH-key auth only, then harden `/etc/ssh/sshd_config`:
   - `PermitRootLogin no`
   - `PasswordAuthentication no`
   - `KbdInteractiveAuthentication no`
3. Enable UFW firewall (allow SSH from admin IPs and HTTP/HTTPS — restrict 80/443 to [Cloudflare IP ranges](https://www.cloudflare.com/ips/) once DNS is proxied):
   ```bash
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow OpenSSH
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   sudo ufw enable
   ```
4. Install Apache 2.4 and Certbot, enable/disable modules, and prepare release directories:
   ```bash
   sudo apt-get update && sudo apt-get install -y apache2 certbot python3-certbot-apache
   sudo a2enmod ssl headers rewrite deflate expires
   sudo a2dismod -f autoindex status 2>/dev/null || true
   sudo mkdir -p /var/www/erassocietypeds/releases /var/www/letsencrypt/.well-known/acme-challenge
   sudo chown -R deploy:www-data /var/www/erassocietypeds
   ```
5. Obtain origin TLS certificate (apex + `www`) with automated renewal, install [`apache/erassocietypeds.org.conf`](apache/erassocietypeds.org.conf), test, and reload:
   ```bash
   sudo certbot certonly --webroot -w /var/www/letsencrypt -d erassocietypeds.org -d www.erassocietypeds.org
   sudo cp deploy/apache/erassocietypeds.org.conf /etc/apache2/sites-available/erassocietypeds.org.conf
   sudo a2dissite 000-default.conf && sudo a2ensite erassocietypeds.org.conf
   sudo apache2ctl configtest && sudo systemctl reload apache2
   ```

## 2. Cloudflare Configuration
0. **Local API Credentials (outside git):** Run `./deploy/cloudflare/setup-credentials.sh` to store a zone-scoped Cloudflare API token in `~/.config/erassocietypeds/cloudflare.env` (`chmod 600`), then inspect current settings with `./deploy/cloudflare/check-zone.sh`.
1. **DNS:** Proxy (`orange cloud`) `A` record for `erassocietypeds.org` and `www` → droplet IP.
2. **SSL/TLS:** Set encryption mode to **`Full (strict)`** and minimum TLS version to **TLS 1.2**.
3. **Analytics:** Use **Cloudflare aggregate edge analytics only** (keep Web Analytics JS beacon disabled so zero third-party scripts or cookies are injected).
4. **Email Routing:** Enable Cloudflare Email Routing for `admin@erassocietypeds.org` → maintainer destination inbox; configure SPF/DKIM/DMARC DNS records; do **not** run SMTP/IMAP on the droplet.
5. **HSTS:** After verifying HTTPS on both `erassocietypeds.org` and `www.erassocietypeds.org`, uncomment the `Strict-Transport-Security` header in `erassocietypeds.org.conf` and reload Apache.

## 3. Atomic Deployment & Rollback
Configure repository secrets in GitHub (`DEPLOY_HOST`, `DEPLOY_USER`, `DEPLOY_SSH_KEY`, optional `DEPLOY_PORT`) and enable branch protection on `main` requiring the `CI` workflow.

- **Deploy:** Run the GitHub Actions **`Deploy Production`** workflow (`.github/workflows/deploy.yml`). It runs `bundle exec rake test`, uploads `_site/` to `/var/www/erassocietypeds/releases/<git-sha>`, atomically flips `/var/www/erassocietypeds/current`, keeps the 5 most recent releases, and runs a post-deploy smoke test.
- **Instant rollback (1 command on the server):**
  ```bash
  ls -1t /var/www/erassocietypeds/releases
  ln -sfn /var/www/erassocietypeds/releases/<previous-sha> /var/www/erassocietypeds/current
  ```

## 4. Monitoring, Backups & Post-Deploy Verification
- Enable **DigitalOcean Uptime** check on `https://erassocietypeds.org/` and droplet **weekly automated backups** (plus GitHub `main` as canonical source of truth for all site data & deploy configs).
- After any deploy, verify live headers, routes, SHA, and absence of unapproved content:
  ```bash
  curl -sI https://erassocietypeds.org/
  curl -sS https://erassocietypeds.org/release-sha.txt
  curl -sI https://erassocietypeds.org/sitemap.xml https://erassocietypeds.org/robots.txt
  curl -sI https://erassocietypeds.org/nonexistent-check-404 | head -n 1
  ```
