# Jenkins CI/CD Project: Docker App with Auto-Rollback

Every push to GitHub makes Jenkins **build** a Docker image, **test** it,
**deploy** it, and **roll back automatically** if the new version is unhealthy.

```
git push → Jenkins → Build image → Smoke test → Deploy (port 8081) → Health check → Rollback if failed
```

## Project structure
```
jenkins-cicd-project/
├── app/index.html          # the website (shows the Jenkins build number)
├── Dockerfile              # nginx:alpine + the site
├── Jenkinsfile             # the pipeline
└── scripts/
    ├── smoke_test.sh       # checks the site responds correctly
    └── deploy.sh           # deploys and rolls back on failure
```

---

## Phase 0: Server
- Ubuntu 24.04 (VM or AWS EC2), **at least 2 GB RAM** (t2.medium/t3.small on EC2)
- Open ports: **22** (SSH), **8080** (Jenkins), **8081** (the app)
  - EC2: add them to the Security Group
  - Ubuntu firewall: `sudo ufw allow 8080 && sudo ufw allow 8081`

## Phase 1: Install Docker, Java and Jenkins

```bash
# Docker
sudo apt update
sudo apt install -y docker.io git
sudo systemctl enable --now docker

# Java 21 (required by Jenkins)
sudo apt install -y fontconfig openjdk-21-jre wget
java -version

# Jenkins (official LTS repository)
sudo mkdir -p /etc/apt/keyrings
sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt update
sudo apt install -y jenkins
sudo systemctl enable --now jenkins

# Let Jenkins run docker commands (important!)
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
```

> If the key download fails, check the current key name at
> https://www.jenkins.io/doc/book/installing/linux/ (Jenkins rotates it every few years).

**First login:**
1. Open `http://<server-ip>:8080`
2. Get the password: `sudo cat /var/lib/jenkins/secrets/initialAdminPassword`
3. Choose **Install suggested plugins** (this includes Git and Pipeline)
4. Create your admin user

**Check:** `systemctl status jenkins` shows active (running).

## Phase 2: Put the code on GitHub
1. Create a new GitHub repo, e.g. `jenkins-cicd-project` (public is simplest)
2. On your machine:
```bash
cd jenkins-cicd-project
git init
git add .
git commit -m "Initial CI/CD project"
git branch -M main
git remote add origin https://github.com/<your-username>/jenkins-cicd-project.git
git push -u origin main
```

## Phase 3: Create the pipeline job in Jenkins
1. Jenkins → **New Item** → name `myapp-pipeline` → **Pipeline** → OK
2. Scroll to **Pipeline** section:
   - Definition: **Pipeline script from SCM**
   - SCM: **Git**
   - Repository URL: your GitHub repo URL
   - Branch: `*/main`
   - Script Path: `Jenkinsfile`
3. Save → **Build Now**
4. Click the build → **Console Output** to watch every step
5. Open `http://<server-ip>:8081` and you'll see **Build #1**

## Phase 4: Automatic trigger on every push
**Option A: GitHub webhook (server has a public IP, e.g. EC2)**
1. Jenkins job → Configure → Triggers → tick **GitHub hook trigger for GITScm polling**
2. GitHub repo → Settings → Webhooks → Add webhook
   - Payload URL: `http://<server-ip>:8080/github-webhook/` (trailing slash matters)
   - Content type: `application/json`
   - Event: Just the push event

**Option B: Poll SCM (local VM with no public IP)**
- Jenkins job → Configure → Triggers → **Poll SCM** → `H/2 * * * *`
  (Jenkins checks GitHub every ~2 minutes)

**Test it:** edit `app/index.html` (change the text), commit, push, and watch Jenkins start
on its own. Refresh port 8081 and the build number changes.

## Phase 5: Break it on purpose (the best learning)
1. **Failed test:** in `app/index.html`, change `<h1>CI/CD Demo</h1>` to `<h1>Hello</h1>`
   and push. The **Test** stage goes red and nothing is deployed. The old version keeps running.
   Revert it afterwards.
2. **Syntax error:** break a line in the `Jenkinsfile` and push. See how Jenkins reports it.
3. **Rollback:** run `bash scripts/deploy.sh nginx:alpine` on the server.
   The default nginx page doesn't contain "CI/CD Demo", so the health check fails and
   the script restores the previous version automatically.

## Phase 6: Level up (do these next)
- [ ] **Nginx reverse proxy + Blue-Green:** run two containers (8081 blue, 8082 green),
      switch the Nginx `upstream`, then `nginx -s reload` for zero-downtime deploys
- [ ] **Push images to Docker Hub** using Jenkins Credentials (`withCredentials`)
- [ ] **Manual approval** before deploy: add a stage with `input message: 'Deploy?'`
- [ ] **Notifications:** email or Slack in the `post { failure { ... } }` block
- [ ] **Separate agent:** add a second server as a Jenkins agent

---

## Troubleshooting
| Error | Fix |
|---|---|
| `permission denied ... docker.sock` | `sudo usermod -aG docker jenkins && sudo systemctl restart jenkins` |
| `port is already allocated` | `docker ps` → `docker rm -f <container>` using that port |
| Jenkins page doesn't open | `systemctl status jenkins`, check port 8080 in firewall/Security Group |
| Jenkins won't start | `journalctl -u jenkins -n 50`; usually wrong/missing Java version |
| Webhook not triggering | check the trailing `/` in the URL; GitHub → Webhooks → Recent Deliveries |

---

## How to talk about this in an interview
> "I built a CI/CD pipeline on a Linux server using Jenkins and Docker. The pipeline is
> defined in a Jenkinsfile stored in GitHub. A webhook triggers it on every push. It builds
> a Docker image tagged with the build number, runs a smoke test in a temporary container,
> and deploys only if the test passes. The deploy script, written in Bash, does a health check
> after deployment and automatically rolls back to the previous image if it fails. I tested
> failure cases on purpose: a failing test, a broken Jenkinsfile, and a bad deployment."
