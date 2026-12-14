import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// base './' để chạy được ở bất kỳ đường dẫn nào khi đưa lên mạng.
export default defineConfig({ base: './', plugins: [react()] });
