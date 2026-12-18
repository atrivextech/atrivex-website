'use client'

import Link from 'next/link'
import Image from 'next/image'
import { getProductBySlug } from '@/lib/products'
import { useLanguage } from '@/contexts/LanguageContext'
import { notFound } from 'next/navigation'
import { FaApple, FaGooglePlay } from 'react-icons/fa'
import { FiExternalLink } from 'react-icons/fi'
import PhoneMockup from './PhoneMockup'
import PlatformBadges from './PlatformBadges'

const statusColors: Record<string, string> = {
  live: 'bg-green-100 text-green-700 dark:bg-green-900/30 dark:text-green-400',
  beta: 'bg-amber-100 text-amber-700 dark:bg-amber-900/30 dark:text-amber-400',
  'coming-soon': 'bg-gray-100 text-gray-600 dark:bg-gray-800 dark:text-gray-400',
}

export default function ProductDetailContent({ slug }: { slug: string }) {
  const { t } = useLanguage()
  const product = getProductBySlug(slug)

  if (!product) {
    notFound()
  }

  const statusLabels: Record<string, string> = {
    live: t.products.statusLive,
    beta: t.products.statusBeta,
    'coming-soon': t.products.statusComingSoon,
  }
  const hasLiveLinks = Boolean(product.externalUrl || product.playStoreUrl || product.appStoreUrl)
  const stores = [product.playStoreUrl && 'Google Play', product.appStoreUrl && 'the App Store']
    .filter(Boolean)
    .join(' and ')
  const ctaDescription = hasLiveLinks
    ? product.externalUrl && stores
      ? `${product.name} is live — sign up on the web or install the app from ${stores}.`
      : product.externalUrl
        ? `${product.name} is live and ready to use.`
        : `${product.name} is now available to install from ${stores}.`
    : product.status === 'coming-soon'
      ? t.products.waitlistDesc
      : t.products.demoDesc

  return (
    <div className="pt-24 pb-20 px-4 sm:px-6 lg:px-8">
      <div className="max-w-5xl mx-auto">
        <div className="mb-8">
          <Link href="/products" className="text-primary-600 dark:text-primary-400 hover:underline font-medium">
            &larr; {t.products.allProducts}
          </Link>
        </div>

        <div className="bg-white dark:bg-gray-900 rounded-3xl shadow-lg overflow-hidden">
          <div className="h-3 bg-gradient-to-r from-primary-600 to-accent-500" />
          <div className="p-6 sm:p-10 md:p-14">
            <div className="flex flex-col md:flex-row md:items-start gap-6 mb-8">
              {product.logo ? (
                <div className="w-20 h-20 rounded-2xl overflow-hidden flex-shrink-0">
                  <Image src={product.logo} alt={product.name} width={80} height={80} className="w-full h-full object-cover" />
                </div>
              ) : (
                <div className="w-20 h-20 bg-gradient-to-br from-primary-600 to-accent-500 rounded-2xl flex items-center justify-center flex-shrink-0">
                  <product.icon className="text-white" size={36} />
                </div>
              )}
              <div className="flex-1">
                <div className="flex flex-wrap items-center gap-3 mb-2">
                  <span className="text-xs font-medium text-gray-500 dark:text-gray-500 uppercase tracking-wider">
                    {product.category}
                  </span>
                  <span className={`text-xs font-semibold px-3 py-1 rounded-full ${statusColors[product.status]}`}>
                    {statusLabels[product.status]}
                  </span>
                </div>
                <h1 className="text-4xl md:text-5xl font-bold mb-2">{product.name}</h1>
                <p className="text-xl text-primary-600 dark:text-primary-400 font-medium">
                  {product.tagline}
                </p>
                {product.launchDate && (
                  <p className="mt-2 text-sm text-gray-500 dark:text-gray-400">Launched {product.launchDate}</p>
                )}
                <PlatformBadges platforms={product.platforms} className="mt-4" />
              </div>
            </div>

            <p className="text-gray-600 dark:text-gray-400 text-lg leading-relaxed mb-10">
              {product.longDescription}
            </p>

            {/* Screenshots */}
            {product.screenshots && product.screenshots.length > 0 && (
              <div className="mb-12 -mx-4 rounded-2xl bg-gradient-to-br from-slate-100 to-blue-50 px-4 py-10 dark:from-gray-800 dark:to-gray-800/60 sm:mx-0 sm:px-8">
                <div className="mx-auto grid max-w-3xl grid-cols-2 gap-5 sm:grid-cols-4">
                  {product.screenshots.map((shot) => (
                    <PhoneMockup key={shot.src} src={shot.src} alt={shot.alt} className="w-full" />
                  ))}
                </div>
              </div>
            )}

            {/* Features */}
            <div className="mb-10">
              <h2 className="text-2xl font-semibold mb-6">{t.products.keyFeatures}</h2>
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {product.features.map((feature) => (
                  <div key={feature} className="flex items-start gap-3">
                    <div className="w-6 h-6 bg-green-100 dark:bg-green-900/30 rounded-full flex items-center justify-center flex-shrink-0 mt-0.5">
                      <svg className="w-3.5 h-3.5 text-green-600 dark:text-green-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={3}>
                        <path strokeLinecap="round" strokeLinejoin="round" d="M5 13l4 4L19 7" />
                      </svg>
                    </div>
                    <span className="text-gray-700 dark:text-gray-300">{feature}</span>
                  </div>
                ))}
              </div>
            </div>

            {/* Tech Stack */}
            <div className="mb-10">
              <h2 className="text-2xl font-semibold mb-4">{t.products.builtWith}</h2>
              <div className="flex flex-wrap gap-3">
                {product.techStack.map((tech) => (
                  <span
                    key={tech}
                    className="px-4 py-2 bg-gray-100 dark:bg-gray-800 text-gray-700 dark:text-gray-300 rounded-lg font-medium text-sm"
                  >
                    {tech}
                  </span>
                ))}
              </div>
            </div>

            {/* CTA */}
            <div className="bg-gradient-to-r from-primary-50 to-blue-50 dark:from-gray-800 dark:to-gray-800 rounded-2xl p-8 text-center">
              <h3 className="text-2xl font-bold mb-3">
                {product.status === 'coming-soon'
                  ? `${t.products.interestedIn} ${product.name}?`
                  : `${t.products.getStartedWith} ${product.name}`}
              </h3>
              <p className="text-gray-600 dark:text-gray-400 mb-6 max-w-lg mx-auto">
                {ctaDescription}
              </p>
              {hasLiveLinks ? (
                <div className="flex flex-col items-center justify-center gap-3 sm:flex-row">
                  {product.externalUrl && (
                    <a
                      href={product.externalUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center justify-center gap-2 rounded-xl bg-primary-600 px-8 py-3 text-white hover:bg-primary-700 transition font-semibold"
                    >
                      {product.externalLabel ?? 'Open App'}
                      <FiExternalLink size={16} />
                    </a>
                  )}
                  {product.playStoreUrl && (
                    <a
                      href={product.playStoreUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                      className={
                        product.externalUrl
                          ? 'inline-flex items-center justify-center gap-2 rounded-xl border border-gray-300 bg-white px-8 py-3 text-gray-900 hover:bg-gray-50 transition font-semibold dark:border-gray-600 dark:bg-gray-900 dark:text-white dark:hover:bg-gray-800'
                          : 'inline-flex items-center justify-center gap-2 rounded-xl bg-primary-600 px-8 py-3 text-white hover:bg-primary-700 transition font-semibold'
                      }
                    >
                      <FaGooglePlay size={16} />
                      View on Google Play
                    </a>
                  )}
                  {product.appStoreUrl && (
                    <a
                      href={product.appStoreUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                      className={
                        product.externalUrl || product.playStoreUrl
                          ? 'inline-flex items-center justify-center gap-2 rounded-xl border border-gray-300 bg-white px-8 py-3 text-gray-900 hover:bg-gray-50 transition font-semibold dark:border-gray-600 dark:bg-gray-900 dark:text-white dark:hover:bg-gray-800'
                          : 'inline-flex items-center justify-center gap-2 rounded-xl bg-primary-600 px-8 py-3 text-white hover:bg-primary-700 transition font-semibold'
                      }
                    >
                      <FaApple size={16} />
                      View on the App Store
                    </a>
                  )}
                </div>
              ) : (
                <Link
                  href="/contact"
                  className="inline-flex items-center justify-center rounded-xl bg-primary-600 px-8 py-3 text-white hover:bg-primary-700 transition font-semibold"
                >
                  {product.status === 'coming-soon' ? t.products.joinWaitlist : t.products.scheduleDemo}
                </Link>
              )}
            </div>

            {product.privacyUrl && (
              <p className="mt-6 text-center text-sm text-gray-500 dark:text-gray-400">
                <Link href={product.privacyUrl} className="hover:text-primary-600 hover:underline">
                  {product.name} privacy policy
                </Link>
              </p>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
