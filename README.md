# 个人主页 Docker 部署实践

## 项目说明
本项目使用纯 HTML 编写了一个个人简介页，通过 Docker 构建 Nginx 镜像，并使用 Docker Compose 配合反向代理完成部署。

## 运行方式
1. 构建并运行单容器：
   `docker build -t my-homepage:v1 .`
   `docker run -d --name my-web -p 12312:80 my-homepage:v1`
2. 使用 Compose 启动双容器（web + proxy）：
   `docker compose up -d --build`
3. 浏览器访问：`http://localhost:12312`

---

## 任务三：Dockerfile 与单容器

**1. Dockerfile 里需要哪些指令？每一行分别做什么？**
- `FROM nginx:1.27-alpine`：指定基础镜像为 nginx 1.27 的 alpine 版本。
- `COPY index.html /usr/share/nginx/html/index.html`：把宿主机的 index.html 复制到容器内 nginx 的默认网站根目录。
- `EXPOSE 80`：声明容器内服务监听 80 端口。

**2. 为什么选 nginx 作为基础镜像？页面文件应该放进容器里的哪个目录？**
Nginx 是轻量级、高性能的 Web 服务器，配置简单，开箱即用，适合静态页面。页面文件需要放入容器的 `/usr/share/nginx/html` 目录，因为这个是 Nginx 官方镜像默认指定的网站根目录，只要把文件放在这里，Nginx 启动后就能自动识别并展示出来。

**3. `EXPOSE` 声明的端口，和运行时把端口映射到宿主机，有什么区别？**
`EXPOSE` 只是文档声明（相当于贴标签），告诉使用者容器内部打算使用80端口，并不实际开放，不会打开端口；运行时使用 `-p 12312:80` 才是真正将宿主机的 12312 端口映射到容器的 80 端口打通，让浏览器通过12312访问容器内的服务

**4. 修改页面后为什么要重新构建镜像？只重启容器行不行？**
不行。`COPY` 指令是在构建镜像时执行的，页面文件已经被打包进镜像层。修改宿主机页面后，如果不重新 `build`，镜像里还是旧文件，重启容器毫无作用，会依旧显示旧内容。

**5. Dockerfile 里的 `ENV` 是什么？如何指定环境变量？什么情况下需要设置环境变量？**
`ENV` 用于设置容器内的环境变量。格式如 `ENV APP_ENV=production`。在需要区分开发/生产环境、传递密钥配置、动态修改应用参数时需要设置。

---

## 任务四：镜像仓库、命名空间和版本

**1. `nginx:1.27-alpine` 和 `nginx:latest` 有什么区别？`alpine`、`slim`、`bookworm` 这些后缀代表什么？**
- `1.27-alpine` 锁定了版本 1.27，且基于 Alpine Linux，体积非常小；`latest` 是浮动标签，每次拉取可能不同，缺乏稳定性保障。
- `alpine`（极简版）：基于 Alpine Linux，极简，体积最小，只保留最核心部分；
- `slim`（精简版）：基于 Debian 的精简版，去除了不必要的文档等，比`alpine`大，比`bookworm`小；
- `bookworm`（完整版）：基于完整的 Debian 12 系统，功能齐全。

**2. `library/nginx` 和 `bitnami/nginx` 不同命名空间下的镜像有什么区别？**
`library/` 是 Docker 官方维护的镜像，最通用；`bitnami/` 是第三方公司 Bitnami 维护的镜像，通常配置方式、目录结构可能有所不同。选官方 `library` 更可靠。

---

## 任务五：Compose 两服务与网络说明

**1. docker-compose 是什么？和手动起单个容器相比有什么好处？**
Compose 是用于定义和运行多容器 Docker 应用的工具。通过 YAML 文件管理，一键启动/停止所有服务，自动创建网络，比手动敲一堆 `docker run` 更高效、清晰。

**2. Compose 文件里怎么定义两个服务？哪个服务需要发布端口？**
在 `services:` 下定义 `web` 和 `proxy`。只有 `proxy` 服务需要发布端口（`ports: - "12312:80"`），因为它需要被浏览器访问。

**3. proxy 如何用服务名访问 web？为什么 web 不需要发布端口？**
Compose 会自动创建默认网络，代理配置中的 `proxy_pass http://web:80;` 会用服务名 `web` 作为主机名去请求。因为在同一个 Docker 网络内，容器可以通过服务名互相通信，不需要对外暴露端口，这样更安全。

**4. 两个容器默认在什么网络里？服务名是怎么解析成 IP 的？**
默认在 Compose 创建的 `my-homepage_default` (<项目名>_default) 桥接网络中。Docker 内置 DNS 服务器会自动把服务名（如 web）解析为对应容器的内部 IP。

**5. `depends_on` 能保证 web 已经准备好接收请求吗？**
不能。`depends_on` 仅保证启动顺序（先启动 web，再启动 proxy）。它不保证 web 内部的 Nginx 服务已经启动完毕。如需严格等待就绪，需配合 `healthcheck` 使用。
![运行截图](screenshot.png)