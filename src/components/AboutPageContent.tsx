'use client'

import Link from 'next/link'
import { FiMapPin, FiCalendar, FiUsers, FiGlobe } from 'react-icons/fi'
import { useLanguage } from '@/contexts/LanguageContext'

const PUBLISHED_APP_LINKS = [
  { label: 'AtriEstates on Google Play', href: 'https://play.google.com/store/apps/details?id=com.atrivex.atriestates' },
  { label: 'AtriWork on Google Play', href: 'https://play.google.com/store/apps/details?id=com.atrivex.atriwork' },
]

const DOCTORLYNC_LINKS = [
  { label: 'doctorlync.com', href: 'https://doctorlync.com' },
  { label: 'DoctorLync on Google Play', href: 'https://play.google.com/store/apps/details?id=com.atrivex.doctorlync' },
]

const APP_STORE_LINKS = [
  { label: 'DoctorLync on the App Store', href: 'https://apps.apple.com/app/doctorlync/id6835937809' },
  { label: 'AtriEstates on the App Store', href: 'https://apps.apple.com/app/atriestates/id6839239502' },
]

export default function AboutPageContent() {
  const { t } = useLanguage()

  const milestones: Array<{ year: string; event: string; links?: { label: string; href: string }[] }> = [
    { year: '2024', event: t.about.milestone1 },
    { year: '2025', event: t.about.milestone2 },
    { year: '2026', event: t.about.milestone3 },
    { year: '2026', event: t.about.milestone4, links: PUBLISHED_APP_LINKS },
    { year: '2026', event: t.about.milestone5, links: DOCTORLYNC_LINKS },
    { year: '2026', event: t.about.milestone6 },
    { year: '2026', event: t.about.milestone7, links: APP_STORE_LINKS },
  ]

  return (
    <div className="pt-24 pb-20 px-4 sm:px-6 lg:px-8">
      <div className="max-w-5xl mx-auto">
        {/* Hero */}
        <div className="text-center mb-16">
          <h1 className="text-5xl font-bold mb-6">{t.about.heading}</h1>
          <p className="text-xl text-gray-600 dark:text-gray-400 max-w-3xl mx-auto leading-relaxed">
            {t.about.description}
          </p>
        </div>

        {/* Our Story */}
        <section className="mb-16">
          <h2 className="text-3xl font-semibold mb-6">{t.about.ourStory}</h2>
          <div className="prose prose-lg dark:prose-invert max-w-none text-gray-600 dark:text-gray-400 space-y-4">
            <p>{t.about.storyP1}</p>
            <p>{t.about.storyP2}</p>
            <p>{t.about.storyP3}</p>
          </div>
        </section>

        {/* Quick Facts */}
        <section className="grid grid-cols-2 md:grid-cols-4 gap-6 mb-16">
          <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800 text-center">
            <FiCalendar className="mx-auto mb-2 text-primary-600" size={24} />
            <div className="text-2xl font-bold">2026</div>
            <div className="text-sm text-gray-500">{t.about.founded}</div>
          </div>
          <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800 text-center">
            <FiMapPin className="mx-auto mb-2 text-primary-600" size={24} />
            <div className="text-2xl font-bold">Bengaluru</div>
            <div className="text-sm text-gray-500">{t.about.headquarters}</div>
          </div>
          <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800 text-center">
            <FiUsers className="mx-auto mb-2 text-primary-600" size={24} />
            <div className="text-2xl font-bold">7+</div>
            <div className="text-sm text-gray-500">{t.about.productsLabel}</div>
          </div>
          <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800 text-center">
            <FiGlobe className="mx-auto mb-2 text-primary-600" size={24} />
            <div className="text-2xl font-bold">India & EU</div>
            <div className="text-sm text-gray-500">{t.about.markets}</div>
          </div>
        </section>

        {/* Timeline */}
        <section className="mb-16">
          <h2 className="text-3xl font-semibold mb-8">{t.about.ourJourney}</h2>
          <div className="space-y-6">
            {milestones.map((m, i) => (
              <div key={i} className="flex gap-6 items-start">
                <div className="flex-shrink-0 w-16 text-right">
                  <span className="text-lg font-bold text-primary-600 dark:text-primary-400">{m.year}</span>
                </div>
                <div className="relative">
                  <div className="w-3 h-3 bg-primary-600 rounded-full mt-1.5" />
                  {i < milestones.length - 1 && (
                    <div className="absolute top-4 left-1 w-0.5 h-8 bg-gray-200 dark:bg-gray-700" />
                  )}
                </div>
                <div className="pt-0.5">
                  <p className="text-gray-600 dark:text-gray-400">{m.event}</p>
                  {m.links ? (
                    <div className="mt-2 flex flex-wrap gap-x-4 gap-y-2">
                      {m.links.map((link) => (
                        <Link
                          key={link.href}
                          href={link.href}
                          target="_blank"
                          rel="noopener noreferrer"
                          className="inline-flex text-sm font-medium text-primary-600 dark:text-primary-400 hover:underline"
                        >
                          {link.label} &rarr;
                        </Link>
                      ))}
                    </div>
                  ) : null}
                </div>
              </div>
            ))}
          </div>
        </section>

        {/* Team */}
        <section className="mb-16">
          <h2 className="text-3xl font-semibold mb-8">{t.about.theTeam}</h2>
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
            {/* Founding team card */}
            <div className="bg-white dark:bg-gray-900 rounded-xl p-8 shadow-sm border border-gray-100 dark:border-gray-800 md:col-span-2">
              <div className="flex items-center gap-3 mb-4">
                <div className="flex -space-x-3">
                  <div className="w-12 h-12 bg-gradient-to-br from-primary-600 to-primary-400 rounded-full flex items-center justify-center text-white text-sm font-bold border-2 border-white dark:border-gray-900">
                    <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}><path strokeLinecap="round" strokeLinejoin="round" d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z" /></svg>
                  </div>
                  <div className="w-12 h-12 bg-gradient-to-br from-accent-500 to-accent-400 rounded-full flex items-center justify-center text-white text-sm font-bold border-2 border-white dark:border-gray-900">
                    <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}><path strokeLinecap="round" strokeLinejoin="round" d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z" /></svg>
                  </div>
                  <div className="w-12 h-12 bg-gradient-to-br from-blue-600 to-blue-400 rounded-full flex items-center justify-center text-white text-sm font-bold border-2 border-white dark:border-gray-900">
                    <svg className="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}><path strokeLinecap="round" strokeLinejoin="round" d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z" /></svg>
                  </div>
                </div>
              </div>
              <h3 className="text-xl font-semibold">{t.about.teamTitle}</h3>
              <p className="text-sm text-primary-600 dark:text-primary-400 font-medium mb-3">{t.about.teamRole}</p>
              <p className="text-gray-600 dark:text-gray-400 text-sm leading-relaxed">{t.about.teamBio}</p>
            </div>
            {/* Hiring card */}
            <div className="bg-gradient-to-br from-primary-50 to-blue-50 dark:from-gray-800 dark:to-gray-900 rounded-xl p-8 border border-primary-100 dark:border-gray-700 flex flex-col items-center justify-center text-center">
              <div className="text-3xl mb-3">+</div>
              <h3 className="text-lg font-semibold mb-2">{t.about.joinTeam}</h3>
              <p className="text-gray-600 dark:text-gray-400 text-sm mb-4">
                {t.about.joinTeamDesc}
              </p>
              <Link
                href="/contact"
                className="text-primary-600 dark:text-primary-400 font-medium text-sm hover:underline"
              >
                {t.about.getInTouch} &rarr;
              </Link>
            </div>
          </div>
        </section>

        {/* Values */}
        <section className="mb-16">
          <h2 className="text-3xl font-semibold mb-6">{t.about.whatWeBelieve}</h2>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800">
              <h3 className="font-semibold text-lg mb-2">{t.about.value1Title}</h3>
              <p className="text-gray-600 dark:text-gray-400 text-sm">{t.about.value1Desc}</p>
            </div>
            <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800">
              <h3 className="font-semibold text-lg mb-2">{t.about.value2Title}</h3>
              <p className="text-gray-600 dark:text-gray-400 text-sm">{t.about.value2Desc}</p>
            </div>
            <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800">
              <h3 className="font-semibold text-lg mb-2">{t.about.value3Title}</h3>
              <p className="text-gray-600 dark:text-gray-400 text-sm">{t.about.value3Desc}</p>
            </div>
            <div className="bg-white dark:bg-gray-900 rounded-xl p-6 shadow-sm border border-gray-100 dark:border-gray-800">
              <h3 className="font-semibold text-lg mb-2">{t.about.value4Title}</h3>
              <p className="text-gray-600 dark:text-gray-400 text-sm">{t.about.value4Desc}</p>
            </div>
          </div>
        </section>

        {/* Location */}
        <section>
          <h2 className="text-3xl font-semibold mb-6">{t.about.whereWeAre}</h2>
          <div className="bg-white dark:bg-gray-900 rounded-xl p-8 shadow-sm border border-gray-100 dark:border-gray-800">
            <div className="flex items-start gap-4 mb-4">
              <FiMapPin className="text-primary-600 mt-1 flex-shrink-0" size={20} />
              <div>
                <p className="font-semibold">AtriVex Technology Pvt. Ltd.</p>
                <p className="text-gray-600 dark:text-gray-400">
                  #07, Bhuvaneshwari Layout B Cross, Nagnathpura Hosa Road,<br />
                  Bengaluru 560100, Karnataka, India
                </p>
              </div>
            </div>
            <p className="text-gray-600 dark:text-gray-400 leading-relaxed">
              {t.about.locationDesc}
            </p>
          </div>
        </section>
      </div>
    </div>
  )
}
