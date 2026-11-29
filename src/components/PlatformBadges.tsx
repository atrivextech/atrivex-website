'use client'

import { FaAndroid, FaApple } from 'react-icons/fa'
import { FiGlobe } from 'react-icons/fi'
import type { Platform, PlatformName } from '@/lib/products'
import { useLanguage } from '@/contexts/LanguageContext'

const icons: Record<PlatformName, typeof FiGlobe> = {
  Web: FiGlobe,
  Android: FaAndroid,
  iOS: FaApple,
}

/** One chip per platform; platforms not public yet read "Coming soon" and are muted. */
export default function PlatformBadges({ platforms, className = '' }: { platforms?: Platform[]; className?: string }) {
  const { t } = useLanguage()
  if (!platforms?.length) return null

  return (
    <ul className={`flex flex-wrap gap-2 ${className}`} aria-label="Platforms">
      {platforms.map(({ name, status }) => {
        const Icon = icons[name]
        const live = status === 'live'
        return (
          <li
            key={name}
            className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-medium ring-1 ring-inset ${
              live
                ? 'bg-emerald-50 text-emerald-700 ring-emerald-200 dark:bg-emerald-900/20 dark:text-emerald-300 dark:ring-emerald-800'
                : 'bg-gray-50 text-gray-500 ring-gray-200 dark:bg-gray-800/60 dark:text-gray-400 dark:ring-gray-700'
            }`}
          >
            <Icon size={12} aria-hidden />
            {name}
            {!live && <span className="text-[10px] font-semibold uppercase tracking-wide opacity-80">· {t.products.statusComingSoon}</span>}
          </li>
        )
      })}
    </ul>
  )
}
