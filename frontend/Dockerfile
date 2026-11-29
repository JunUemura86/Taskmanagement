# 画面（React）のコンテナイメージを作る設定
# 2段構成：1段目で画面のファイル（dist）を作り、2段目は nginx と dist だけを持つ

# --- 1段目：ビルド（Node.js 26、手元と同じ） ---
FROM node:26-alpine AS build
WORKDIR /app

# Node.js のメモリを抑える（EC2 はメモリ 1GB）
ENV NODE_OPTIONS="--max-old-space-size=512"

# 先に依存パッケージだけを入れる（ソースだけ変えたときは、ここが使い回されて速い）
COPY package.json package-lock.json ./
RUN npm ci

# ソースをコピーして、型のチェックと画面のファイル作り（npm run build）を行う
COPY . .
RUN npm run build

# --- 2段目：配信（nginx） ---
FROM nginx:1.28-alpine

# nginx の設定（画面のファイルを返し、/api/ をサーバーへ中継する）
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 80
