'use client'

import { motion } from 'framer-motion'
import Image from 'next/image'
import Link from 'next/link'
import { FiArrowRight } from 'react-icons/fi'
import { useLanguage } from '@/contexts/LanguageContext'

export default function HeroSection() {
  const { t } = useLanguage()

  return (
    <section className="relative pt-20 pb-20 px-4 sm:px-6 lg:px-8 min-h-screen flex items-center">
      {/* Hero Banner Background */}
      <div className="absolute inset-0 z-0">
        <Image 
          src="/images/hereBanner.png" 
          alt="" 
          fill
          className="object-cover"
          priority
        />
        {/* Legibility overlay: replaces heavy text shadows with a soft vignette */}
        <div className="absolute inset-0 bg-gradient-to-b from-slate-950/50 via-slate-950/30 to-slate-950/70" />
      </div>

      <div className="w-full min-w-0 max-w-7xl mx-auto text-center relative z-10">
        <motion.div
          initial={{ opacity: 0, scale: 0.9 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ duration: 0.5 }}
          className="mb-8 flex justify-center"
        >
          <Image 
            src="/images/atrivex-full-logo.svg" 
            alt="Atrivex Technology" 
            width={500} 
            height={375}
            className="w-full max-w-[18rem] sm:max-w-sm"
            priority
          />
        </motion.div>

        <motion.div
          initial={{ opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.5, delay: 0.1 }}
          className="mb-6 flex flex-col items-center gap-4"
        >
          <Link
            href="#doctorlync"
            className="group inline-flex max-w-full items-center gap-2 rounded-full bg-white/10 py-1 pl-1 pr-4 text-sm text-white ring-1 ring-inset ring-white/25 backdrop-blur-md transition hover:bg-white/15"
          >
            <span className="flex-shrink-0 rounded-full bg-teal-400 px-2.5 py-0.5 text-xs font-semibold text-slate-900">
              {t.launch.badge}
            </span>
            <span className="truncate font-medium">{t.launch.announce}</span>
            <FiArrowRight className="flex-shrink-0 transition-transform group-hover:translate-x-0.5" />
          </Link>
          <span className="inline-block px-4 py-1.5 bg-primary-600/80 text-white text-sm font-semibold rounded-full tracking-wide uppercase">
            {t.hero.tagline}
          </span>
        </motion.div>

        <motion.h1
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.6, delay: 0.2 }}
          className="text-4xl sm:text-5xl md:text-7xl font-bold tracking-tight mb-6 text-white break-words"
          style={{ textShadow: '0 2px 24px rgba(0,0,0,0.45)' }}
        >
          {t.hero.heading}{' '}
          <span
            className="bg-gradient-to-r from-cyan-300 to-white bg-clip-text text-transparent"
            style={{ textShadow: 'none', WebkitTextStroke: '0px' }}
          >
            {t.hero.headingHighlight}
          </span>
        </motion.h1>

        <motion.p
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.6, delay: 0.4 }}
          className="text-lg sm:text-xl text-blue-50 font-medium leading-relaxed mb-10 max-w-3xl mx-auto"
          style={{ textShadow: '0 1px 12px rgba(0,0,0,0.5)' }}
        >
          {t.hero.description}
        </motion.p>

        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.6, delay: 0.6 }}
          className="flex flex-col sm:flex-row gap-4 justify-center"
        >
          <Link
            href="/contact"
            className="px-8 py-3 bg-primary-600 text-white rounded-xl shadow-lg shadow-primary-900/30 hover:bg-primary-700 transition font-semibold"
          >
            {t.hero.cta}
          </Link>
          <Link
            href="/services"
            className="px-8 py-3 border border-white/60 text-white rounded-xl backdrop-blur-sm hover:bg-white/10 transition font-semibold"
          >
            {t.hero.ctaSecondary}
          </Link>
        </motion.div>
      </div>
    </section>
  )
}
