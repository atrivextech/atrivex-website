'use client'

import { motion } from 'framer-motion'
import Image from 'next/image'
import Link from 'next/link'
import { FiArrowRight, FiCheck, FiExternalLink, FiGlobe, FiSmartphone } from 'react-icons/fi'
import { FaApple, FaGooglePlay } from 'react-icons/fa'
import { featuredProduct } from '@/lib/products'
import { useLanguage } from '@/contexts/LanguageContext'
import PhoneMockup from './PhoneMockup'

export default function DoctorLyncLaunch() {
  const { t } = useLanguage()
  const product = featuredProduct
  const [primaryShot, secondaryShot] = product.screenshots ?? []
  const points = [t.launch.point1, t.launch.point2, t.launch.point3, t.launch.point4]

  return (
    <section
      id="doctorlync"
      aria-labelledby="doctorlync-heading"
      className="relative overflow-hidden bg-[#0b1f3a] px-4 py-20 text-white sm:px-6 lg:px-8 lg:py-28"
    >
      {/* Soft brand glow */}
      <div aria-hidden className="pointer-events-none absolute inset-0">
        <div className="absolute -left-32 top-0 h-96 w-96 rounded-full bg-teal-500/20 blur-3xl" />
        <div className="absolute -right-24 bottom-0 h-[28rem] w-[28rem] rounded-full bg-primary-600/25 blur-3xl" />
        <div className="absolute inset-0 bg-[radial-gradient(rgba(255,255,255,0.06)_1px,transparent_1px)] [background-size:22px_22px]" />
      </div>

      <div className="relative mx-auto grid max-w-7xl items-center gap-14 lg:grid-cols-2 lg:gap-20">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, margin: '-80px' }}
          transition={{ duration: 0.6 }}
        >
          <div className="mb-6 flex flex-wrap items-center gap-3">
            <span className="inline-flex items-center gap-2 rounded-full bg-teal-400/15 px-3 py-1 text-xs font-semibold uppercase tracking-wider text-teal-300 ring-1 ring-inset ring-teal-400/30">
              <span className="relative flex h-2 w-2">
                <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-teal-400 opacity-75 motion-reduce:hidden" />
                <span className="relative inline-flex h-2 w-2 rounded-full bg-teal-400" />
              </span>
              {t.launch.badge}
            </span>
            <span className="text-xs font-medium uppercase tracking-wider text-blue-200/80">{t.launch.eyebrow}</span>
          </div>

          <div className="mb-5 flex items-center gap-4">
            <Image
              src={product.logo!}
              alt=""
              width={56}
              height={56}
              className="h-14 w-14 rounded-2xl ring-1 ring-white/15"
            />
            <h2 id="doctorlync-heading" className="text-4xl font-bold tracking-tight sm:text-5xl">
              {t.launch.heading}
            </h2>
          </div>

          <p className="mb-4 text-xl font-medium text-teal-200">{t.launch.subheading}</p>
          <p className="mb-8 max-w-xl text-base leading-relaxed text-blue-100/80 sm:text-lg">{t.launch.description}</p>

          <ul className="mb-10 grid gap-3 sm:grid-cols-2">
            {points.map((point) => (
              <li key={point} className="flex items-start gap-3 text-sm text-blue-50/90">
                <span className="mt-0.5 flex h-5 w-5 flex-shrink-0 items-center justify-center rounded-full bg-teal-400/20 text-teal-300">
                  <FiCheck size={12} strokeWidth={3} />
                </span>
                {point}
              </li>
            ))}
          </ul>

          <div className="flex flex-col gap-3 sm:flex-row sm:flex-wrap">
            <a
              href={product.externalUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center justify-center gap-2 rounded-xl bg-teal-400 px-6 py-3 font-semibold text-[#0b1f3a] shadow-lg shadow-teal-500/20 transition hover:bg-teal-300 focus:outline-none focus-visible:ring-2 focus-visible:ring-teal-200 focus-visible:ring-offset-2 focus-visible:ring-offset-[#0b1f3a]"
            >
              {t.launch.visitSite}
              <FiExternalLink size={16} />
            </a>
            {product.playStoreUrl && (
              <a
                href={product.playStoreUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center justify-center gap-2 rounded-xl bg-white/10 px-6 py-3 font-semibold text-white ring-1 ring-inset ring-white/20 transition hover:bg-white/15 focus:outline-none focus-visible:ring-2 focus-visible:ring-white"
              >
                <FaGooglePlay size={16} />
                {t.launch.googlePlay}
              </a>
            )}
            {product.appStoreUrl && (
              <a
                href={product.appStoreUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center justify-center gap-2 rounded-xl bg-white/10 px-6 py-3 font-semibold text-white ring-1 ring-inset ring-white/20 transition hover:bg-white/15 focus:outline-none focus-visible:ring-2 focus-visible:ring-white"
              >
                <FaApple size={16} />
                {t.launch.appStore}
              </a>
            )}
            <Link
              href={`/products/${product.slug}`}
              className="inline-flex items-center justify-center gap-2 px-2 py-3 font-medium text-blue-100 transition hover:text-white"
            >
              {t.launch.learnMore}
              <FiArrowRight size={16} />
            </Link>
          </div>

          <div className="mt-8 flex flex-wrap items-center gap-x-5 gap-y-2 text-sm text-blue-200/70">
            <span>{t.launch.availableOn}</span>
            <span className="inline-flex items-center gap-1.5">
              <FiGlobe size={14} /> {t.launch.web}
            </span>
            <span className="inline-flex items-center gap-1.5">
              <FiSmartphone size={14} /> {t.launch.android}
            </span>
            <span className="inline-flex items-center gap-1.5">
              <FaApple size={14} /> {t.launch.ios}
            </span>
          </div>
        </motion.div>

        {primaryShot && (
          <motion.div
            initial={{ opacity: 0, y: 30 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true, margin: '-80px' }}
            transition={{ duration: 0.7, delay: 0.1 }}
            className="relative mx-auto flex w-full max-w-md items-start justify-center pb-6 lg:max-w-lg"
          >
            {secondaryShot && (
              <div className="w-[44%] max-w-[230px] translate-x-6 translate-y-12 -rotate-6 opacity-90">
                <PhoneMockup src={secondaryShot.src} alt={secondaryShot.alt} className="w-full" />
              </div>
            )}
            <div className="relative z-10 w-[50%] max-w-[270px] -translate-x-2 rotate-2">
              <PhoneMockup src={primaryShot.src} alt={primaryShot.alt} className="w-full" />
            </div>
          </motion.div>
        )}
      </div>
    </section>
  )
}
