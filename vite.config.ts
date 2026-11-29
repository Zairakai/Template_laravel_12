import { defineConfig } from 'vite'
import { createViteConfig } from './vite.modules.ts'

export default defineConfig(({ mode }) => createViteConfig({ mode }))
