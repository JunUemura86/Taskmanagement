import tailwindcss from '@tailwindcss/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), tailwindcss()],
  // 「@/」の別名（tsconfig.json の paths）を、Vite でも使う
  resolve: { tsconfigPaths: true },
  server: {
    // 自分のパソコン（127.0.0.1）からだけ開けるようにする
    host: '127.0.0.1',
    port: 5173,
    // 5173 が使われていたら、別の番号で起動せずに止める（サーバーの CORS で許可するのは 5173 だけのため）
    strictPort: true,
    // 画面が呼ぶ /api を、Spring Boot（8080）へ中継する。
    // 画面とサーバーが同じ場所（5173）に見えるので、本番の nginx と同じ呼び方になる
    proxy: {
      '/api': 'http://127.0.0.1:8080',
    },
  },
})
