import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

/** @type {import('next').NextConfig} */
const nextConfig = {
  output: 'standalone',
  outputFileTracingRoot: __dirname,
  images: {
    remotePatterns: [
      {
        protocol: 'http',
        hostname: 'localhost',
        port: '2000',
        pathname: '/uploads/**',
      },
      {
        protocol: 'http',
        hostname: '127.0.0.1',
        port: '2000',
        pathname: '/uploads/**',
      },
    ],
  },
  async rewrites() {
    return [
      { source: '/api/:path*', destination: 'http://127.0.0.1:9100/api/:path*' },
      { source: '/health', destination: 'http://127.0.0.1:9100/health' },
      { source: '/uploads/:path*', destination: 'http://127.0.0.1:9100/uploads/:path*' },
      { source: '/privacy', destination: '/legal/privacy.html' },
      { source: '/terms', destination: '/legal/terms.html' },
    ];
  },
};

export default nextConfig;
