import { Metadata } from 'next'
import Link from 'next/link'

export const metadata: Metadata = {
  title: 'CropYard Privacy Policy — Atrivex Technology',
  description: 'How the CropYard app collects, uses, stores and protects data of mandi owners, staff and farmers.',
}

const h2 = 'text-xl font-semibold text-gray-900 dark:text-white'

export default function CropYardPrivacyPage() {
  return (
    <div className="pt-24 pb-20 px-4 sm:px-6 lg:px-8">
      <div className="max-w-3xl mx-auto">
        <h1 className="text-4xl font-bold mb-2">CropYard Privacy Policy</h1>
        <p className="text-gray-500 dark:text-gray-400 mb-10 text-sm">Last updated: November 2026</p>

        <div className="prose prose-gray dark:prose-invert max-w-none text-gray-600 dark:text-gray-400 space-y-8">
          <section>
            <h2 className={h2}>1. Who we are</h2>
            <p>
              CropYard is a mobile app by Atrivex Technology Private Limited, Bengaluru, India (CIN U62091KA2026PTC217478,
              &quot;Atrivex&quot;, &quot;we&quot;). It helps agricultural traders (mandis) keep farmer accounts, advances,
              crop settlements, cheques and court-hearing reminders, and shows market rates.
            </p>
            <p>
              A mandi decides what it records about its farmers and is responsible for having their consent. Atrivex processes
              those records on the mandi&apos;s behalf. For your own sign-in account, Atrivex is responsible.
            </p>
          </section>

          <section>
            <h2 className={h2}>2. What we collect</h2>
            <ul className="list-disc list-inside space-y-2">
              <li><strong>Account:</strong> your mobile number (for OTP sign-in), name, chosen language and device notification token.</li>
              <li><strong>Mandi details:</strong> business name, village, district, state, GSTIN (optional), staff names and mobile numbers.</li>
              <li><strong>Farmer records entered by a mandi:</strong> name, mobile number, village, guarantor, the last 4 digits and a photo of a masked ID card, advances, repayments, crop deliveries and bills, interest, cheques/promissory notes and court-case details.</li>
              <li><strong>Location:</strong> approximate location, only when you tap &quot;Use my location&quot; (market rates) or &quot;Fill from my location&quot; (mandi setup), to find your district and fill in the village, district and state. Your phone&apos;s own map service turns it into place names; the location itself is <strong>not stored and not sent to us</strong>. Only the place names you choose to save become part of your mandi details.</li>
              <li><strong>Market rates:</strong> the app fetches public mandi prices directly from the Government of India&apos;s open data portal (data.gov.in). The request contains only the state name, no personal data.</li>
              <li><strong>Crash reports:</strong> technical data when the app crashes, not linked to your identity.</li>
            </ul>
            <p>We do not collect full Aadhaar numbers, contacts, SMS messages or advertising identifiers, and we do not track you across other apps.</p>
          </section>

          <section>
            <h2 className={h2}>3. How we use it</h2>
            <ul className="list-disc list-inside space-y-2">
              <li>To provide the app: sign-in, the mandi&apos;s ledger, bills, reminders and market rates.</li>
              <li>To let a farmer see their own account and confirm or question entries.</li>
              <li>To send reminders (court hearings, cheque dates, plan expiry) and rates sent by a farmer&apos;s mandi.</li>
              <li>To issue GST invoices for plans and to meet legal obligations.</li>
            </ul>
            <p>We do not sell personal data and do not use it for advertising.</p>
          </section>

          <section>
            <h2 className={h2}>4. Where it is stored and who can see it</h2>
            <p>
              Data is stored on Google Firebase / Google Cloud in the Mumbai (asia-south1) region, India, encrypted in transit and at rest.
              Inside a mandi, staff see only what the owner permits (for example, ID cards and court cases are hidden unless allowed).
              A farmer sees only their own account. Our service providers (Google) process data only to run the service.
              We share data with authorities only when Indian law requires it.
            </p>
          </section>

          <section>
            <h2 className={h2}>5. How long we keep it</h2>
            <ul className="list-disc list-inside space-y-2">
              <li>Account data is deleted when you delete your account in the app.</li>
              <li>If a mandi owner deletes their account, the mandi&apos;s records are deleted after 30 days.</li>
              <li>Invoices for paid plans are kept for the period required by Indian tax law.</li>
            </ul>
          </section>

          <section>
            <h2 className={h2}>6. Your rights</h2>
            <p>
              Under India&apos;s Digital Personal Data Protection Act, 2023 you can ask to access, correct or erase your personal data, and
              withdraw consent. Farmers can ask their mandi, or write to us. To delete your account, see{' '}
              <Link href="/cropyard/delete-account" className="text-primary-600 dark:text-primary-400 hover:underline">Delete your CropYard account</Link>.
            </p>
          </section>

          <section>
            <h2 className={h2}>7. Children</h2>
            <p>CropYard is meant for adults running or dealing with agricultural trade. It is not directed at children under 18.</p>
          </section>

          <section>
            <h2 className={h2}>8. Contact and grievances</h2>
            <p>
              Atrivex Technology Private Limited, Site No. 7, Bhuvaneshwari Layout B, Nagnathpura, Electronics City, Bengaluru 560100,
              Karnataka, India. Email{' '}
              <a href="mailto:info@atrivextech.com" className="text-primary-600 dark:text-primary-400 hover:underline">info@atrivextech.com</a>.
              We reply to privacy requests within 30 days.
            </p>
          </section>

          <section>
            <h2 className={h2}>9. Changes</h2>
            <p>We will post changes on this page and update the date above. Significant changes will also be shown in the app.</p>
          </section>
        </div>
      </div>
    </div>
  )
}
