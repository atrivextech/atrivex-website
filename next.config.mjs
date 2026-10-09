/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  images: {
    domains: [],
  },
  async redirects() {
    return [
      // DocLync was renamed to DoctorLync at launch (October 2026).
      { source: '/products/doclync', destination: '/products/doctorlync', permanent: true },
    ]
  },
}

export default nextConfig
